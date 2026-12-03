import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/todo_provider.dart';
import '../models/todo.dart';
import '../utils/todo_utils.dart';
import '../widgets/common_widgets.dart';
import '../widgets/task_card.dart';
import '../widgets/task_form.dart';
import '../widgets/video_background.dart';
import '../widgets/animated_card.dart';
import '../services/auth_service.dart';
import 'calender_page.dart';
import 'insights_page.dart';
import 'api_tasks_screen.dart';

class TodoScreen extends StatefulWidget {
  final bool enableVideo;

  const TodoScreen({super.key, this.enableVideo = false});

  @override
  State<TodoScreen> createState() => _TodoScreenState();
}

class _TodoScreenState extends State<TodoScreen> {
  List<Todo> get todos => context.read<TodoProvider>().todos;

  final TextEditingController search = TextEditingController();

  String query = '';
  Filter filter = Filter.all;
  SortType sortType = SortType.smart;
  Category? categoryFilter;

  List<Color> get taskColors => const [
    Color(0xFFFF6A00),
    Color(0xFFFF8C00),
    Color(0xFFFFA726),
    Color(0xFFFFB74D),
    Color(0xFFFF5722),
  ];

  @override
  void initState() {
    super.initState();

    search.addListener(() {
      setState(() {
        query = search.text.toLowerCase();
      });
    });
  }

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  List<Todo> get filtered {
    final list = todos.where((todo) {
      final title = todo.title.toLowerCase();
      final description = todo.description.toLowerCase();

      final matches = title.contains(query) || description.contains(query);

      if (!matches) return false;

      if (categoryFilter != null && todo.category != categoryFilter) {
        return false;
      }

      return switch (filter) {
        Filter.all => true,
        Filter.important => todo.important,
        Filter.pinned => todo.pinned,
        Filter.pending => !todo.done,
        Filter.completed => todo.done,
        Filter.overdue =>
          !todo.done &&
              todo.completionDate != null &&
              daysLeft(todo.completionDate!) < 0,
        Filter.today =>
          !todo.done &&
              todo.completionDate != null &&
              daysLeft(todo.completionDate!) == 0,
        Filter.high => todo.priority == Priority.high,
        Filter.medium => todo.priority == Priority.medium,
        Filter.low => todo.priority == Priority.low,
      };
    }).toList();

    list.sort((a, b) {
      if (sortType == SortType.smart) {
        if (a.done != b.done) {
          return a.done ? 1 : -1;
        }

        if (a.pinned != b.pinned) {
          return a.pinned ? -1 : 1;
        }

        if (a.important != b.important) {
          return a.important ? -1 : 1;
        }

        if (a.completionDate != null && b.completionDate != null) {
          final result = daysLeft(a.completionDate!)
              .compareTo(daysLeft(b.completionDate!));

          if (result != 0) return result;
        }

        if (a.completionDate != null) return -1;
        if (b.completionDate != null) return 1;

        return priorityValue(b.priority).compareTo(priorityValue(a.priority));
      }

      if (sortType == SortType.dueDate) {
        if (a.completionDate == null) return 1;
        if (b.completionDate == null) return -1;

        return daysLeft(a.completionDate!)
            .compareTo(daysLeft(b.completionDate!));
      }

      if (sortType == SortType.priority) {
        return priorityValue(b.priority).compareTo(priorityValue(a.priority));
      }

      if (sortType == SortType.alphabetical) {
        return a.title.toLowerCase().compareTo(b.title.toLowerCase());
      }

      return b.createdAt.compareTo(a.createdAt);
    });

    return list;
  }

  int get completed => context.read<TodoProvider>().completed;

  int get pending => context.read<TodoProvider>().pending;

  int get overdue => context.read<TodoProvider>().overdue;

  int get pinned => context.read<TodoProvider>().pinned;

  double get progress => context.read<TodoProvider>().progress;

  Future<DateTime?> pickDate(DateTime? date) {
    return showDatePicker(
      context: context,
      initialDate: date ?? DateTime.now(),
      firstDate: DateTime(2026),
      lastDate: DateTime(2100),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.dark(
            primary: Color(0xFFFF8C00),
            onPrimary: Colors.black,
            surface: Color(0xFF000000),
            onSurface: Color(0xFFFFB347),
          ),
        ),
        child: child!,
      ),
    );
  }

  void toggle(Todo todo) {
    context.read<TodoProvider>().toggleTodo(todo);
  }

  void togglePin(Todo todo) {
    context.read<TodoProvider>().togglePin(todo);
  }

  void toggleImportant(Todo todo) {
    context.read<TodoProvider>().toggleImportant(todo);
  }

  void deleteTodo(Todo todo) {
    final provider = context.read<TodoProvider>();
    final index = provider.deleteTodo(todo);

    if (index == -1) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Task deleted'),
        action: SnackBarAction(
          label: 'UNDO',
          onPressed: () {
            provider.restoreTodo(todo, index);
          },
        ),
      ),
    );
  }

  Future<void> _confirmSignOut() async {
    final shouldSignOut = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.black,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: Color(0xFFFF8C00)),
          ),
          title: const Text(
            'Sign Out?',
            style: TextStyle(
              color: Color(0xFFFFB347),
              fontWeight: FontWeight.bold,
            ),
          ),
          content: const Text(
            'Are you sure you want to sign out of your account?',
            style: TextStyle(color: Color(0xFFFFA726)),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text(
                'Cancel',
                style: TextStyle(color: Color(0xFFFFB347)),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFF8C00),
                foregroundColor: Colors.black,
              ),
              child: const Text('Sign Out'),
            ),
          ],
        );
      },
    );

    if (shouldSignOut != true || !mounted) return;

    try {
      await AuthService.instance.signOut();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to sign out. Please try again.')),
      );
    }
  }

  void openTask([Todo? todo]) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) {
        return TaskForm(
          todo: todo,
          taskColors: taskColors,
          pickDate: pickDate,
          dateText: dateText,
          daysLeft: daysLeft,
          enableVideo: false,
          onSave: (data, editing) {
            final provider = context.read<TodoProvider>();

            if (editing) {
              provider.updateTodo(data);
            } else {
              provider.addTodo(data);
            }
          },
        );
      },
    );
  }

  Future<void> openApiTasks() async {
    final todoProvider = context.read<TodoProvider>();

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider.value(
          value: todoProvider,
          child: const ApiTasksScreen(),
        ),
      ),
    );

    if (!mounted) return;

    await todoProvider.loadTodos();
  }

  void openCalendar() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) {
          return CalendarPage(
            todos: todos,
            taskColors: taskColors,
            onChanged: () {
              context.read<TodoProvider>().refresh();
            },
          );
        },
      ),
    );
  }

  void openInsights() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => InsightsPage(todos: todos)),
    );
  }

  int taskColumns(double width) {
    if (width < 500) return 2;
    if (width < 800) return 3;
    if (width < 1200) return 4;
    return 5;
  }

  double contentGap(double width) {
    if (width < 500) return 8;
    if (width < 900) return 10;
    return 12;
  }

  double taskCardHeight(double width) {
    if (width < 500) return 260;
    if (width < 800) return 270;
    if (width < 1200) return 280;
    return 290;
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TodoProvider>();
    final width = MediaQuery.of(context).size.width;
    final columns = taskColumns(width);
    final gap = contentGap(width);

    if (provider.isLoading) {
      return const Scaffold(
        backgroundColor: Color(0xFF000000),
        body: Center(
          child: CircularProgressIndicator(color: Color(0xFFFF8C00)),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFF000000),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.all(width < 500 ? 10 : 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _header(width),
              const SizedBox(height: 4),
              _stats(width),
              const SizedBox(height: 12),
              _searchRow(width),
              const SizedBox(height: 10),
              _progress(width),
              const SizedBox(height: 12),
              _tasks(width, columns, gap),
              const SizedBox(height: 80),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => openTask(),
        backgroundColor: const Color(0xFFFF8C00),
        foregroundColor: Colors.black,
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _header(double width) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: width < 500 ? 12 : 18,
        vertical: width < 500 ? 6 : 10,
      ),
      decoration: BoxDecoration(
        color: Colors.black,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFFF8C00), width: 1.5),
        boxShadow: const [
          BoxShadow(color: Color(0x33FF6A00), blurRadius: 16, spreadRadius: 1),
        ],
      ),
      child: Column(
        children: [
          SizedBox(
            width: double.infinity,
            child: ShaderMask(
              blendMode: BlendMode.srcIn,
              shaderCallback: (bounds) => const LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [
                  Color(0xFFFF4500),
                  Color(0xFFFF6A00),
                  Color(0xFFFFA726),
                  Color(0xFFFFB347),
                ],
              ).createShader(bounds),
              child: Text(
                'My Todo List',
                textAlign: TextAlign.center,
                maxLines: 1,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: width < 500 ? 24 : 28,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.2,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _headerAction(Icons.tune, 'Filter', showFilters),
              _headerAction(Icons.calendar_month, 'Calendar', openCalendar),
              _headerAction(Icons.insights, 'Insights', openInsights),
              PopupMenuButton<String>(
                tooltip: 'Account',
                color: const Color(0xFF15100C),
                icon: const Icon(
                  Icons.account_circle,
                  color: Color(0xFFFF8C00),
                  size: 26,
                ),
                onSelected: (value) {
                  if (value == 'api_tasks') {
                    openApiTasks();
                  } else if (value == 'sign_out') {
                    _confirmSignOut();
                  }
                },
                itemBuilder: (context) => [
                  PopupMenuItem<String>(
                    enabled: false,
                    child: Text(
                      AuthService.instance.currentUser?.email ?? 'Your Account',
                      style: const TextStyle(
                        color: Color(0xFFFFB347),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const PopupMenuDivider(),
                  const PopupMenuItem<String>(
                    value: 'api_tasks',
                    child: Row(
                      children: [
                        Icon(
                          Icons.cloud_download_outlined,
                          color: Color(0xFFFFA726),
                        ),
                        SizedBox(width: 10),
                        Text(
                          'API Tasks',
                          style: TextStyle(color: Color(0xFFFFB347)),
                        ),
                      ],
                    ),
                  ),
                  const PopupMenuItem<String>(
                    value: 'sign_out',
                    child: Row(
                      children: [
                        Icon(Icons.logout, color: Color(0xFFFF5722)),
                        SizedBox(width: 10),
                        Text(
                          'Sign Out',
                          style: TextStyle(color: Color(0xFFFF5722)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _headerAction(IconData icon, String tooltip, VoidCallback onPressed) {
    return IconButton(
      onPressed: onPressed,
      tooltip: tooltip,
      icon: Icon(icon),
      color: const Color(0xFFFF8C00),
      iconSize: 25,
    );
  }

  Widget _statTile(String label, String value, IconData icon) {
    const gradient = LinearGradient(
      colors: [Color(0xFFFF4500), Color(0xFFFF8C00), Color(0xFFFFB347)],
    );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.black,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFFF8C00), width: 1.1),
        boxShadow: const [BoxShadow(color: Color(0x22FF6A00), blurRadius: 10)],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          ShaderMask(
            blendMode: BlendMode.srcIn,
            shaderCallback: (bounds) {
              return gradient.createShader(bounds);
            },
            child: Icon(icon, size: 21, color: Colors.white),
          ),
          const SizedBox(height: 5),
          ShaderMask(
            blendMode: BlendMode.srcIn,
            shaderCallback: (bounds) {
              return gradient.createShader(bounds);
            },
            child: Text(
              value,
              maxLines: 1,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Color(0xFFFFA726), fontSize: 10),
          ),
        ],
      ),
    );
  }

  Widget _stats(double width) {
    final items = [
      ('Total', '${todos.length}', Icons.list_alt),
      ('Done', '$completed', Icons.check_circle_outline),
      ('Pending', '$pending', Icons.pending_actions),
      ('Overdue', '$overdue', Icons.warning_amber_rounded),
      ('Pinned', '$pinned', Icons.push_pin_outlined),
    ];

    return GridView(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 5,
        crossAxisSpacing: width < 500 ? 5 : 8,
        mainAxisSpacing: width < 500 ? 5 : 8,
        mainAxisExtent: width < 500 ? 88 : 90,
      ),
      children: [
        for (var i = 0; i < items.length; i++)
          AnimatedCard(
            delay: i * 70,
            duration: const Duration(milliseconds: 650),
            beginScale: 0.8,
            slideOffset: 24,
            child: _statTile(items[i].$1, items[i].$2, items[i].$3),
          ),
      ],
    );
  }

  Widget _searchRow(double width) {
    const orangeGradient = LinearGradient(
      colors: [Color(0xFFFF4500), Color(0xFFFFB347)],
    );

    return Container(
      decoration: BoxDecoration(
        color: Colors.black,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFFF8C00), width: 1.2),
      ),
      child: TextField(
        controller: search,
        style: const TextStyle(color: Color(0xFFFFB347)),
        cursorColor: const Color(0xFFFF8C00),
        decoration: InputDecoration(
          hintText: 'Search Tasks',
          hintStyle: const TextStyle(color: Color(0xFFFFA726)),
          prefixIcon: ShaderMask(
            blendMode: BlendMode.srcIn,
            shaderCallback: (bounds) {
              return orangeGradient.createShader(bounds);
            },
            child: const Icon(Icons.search, color: Colors.white, size: 27),
          ),
          suffixIcon: search.text.isNotEmpty
              ? IconButton(
                  tooltip: 'Clear Search',
                  icon: const Icon(Icons.close, color: Color(0xFFFF8C00)),
                  onPressed: search.clear,
                )
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 15),
        ),
      ),
    );
  }

  Widget _progress(double width) {
    final percentage = progress.clamp(0.0, 1.0).toDouble();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.black,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFFF8C00), width: 1.2),
        boxShadow: const [BoxShadow(color: Color(0x22FF6A00), blurRadius: 14)],
      ),
      child: Column(
        children: [
          ShaderMask(
            blendMode: BlendMode.srcIn,
            shaderCallback: (bounds) {
              return const LinearGradient(
                colors: [Color(0xFFFF4500), Color(0xFFFFB347)],
              ).createShader(bounds);
            },
            child: const Text(
              'YOUR DAILY PROGRESS',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                letterSpacing: 2,
                fontSize: 12,
              ),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 95,
            width: 190,
            child: CustomPaint(
              painter: _SpeedometerPainter(progress: percentage),
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.only(top: 28),
                  child: ShaderMask(
                    blendMode: BlendMode.srcIn,
                    shaderCallback: (bounds) => const LinearGradient(
                      colors: [Color(0xFFFF4500), Color(0xFFFFB347)],
                    ).createShader(bounds),
                    child: Text(
                      '${(percentage * 100).round()}%',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 25,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const Text(
            'TASKS COMPLETED',
            style: TextStyle(
              color: Color(0xFFFFA726),
              fontSize: 10,
              letterSpacing: 1.8,
            ),
          ),
        ],
      ),
    );
  }

  Widget _tasks(double width, int columns, double gap) {
    final tasks = filtered;

    if (tasks.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(30),
        decoration: BoxDecoration(
          color: Colors.black,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFFF8C00)),
        ),
        child: const Column(
          children: [
            Icon(Icons.task_alt, size: 45, color: Color(0xFFFF8C00)),
            SizedBox(height: 8),
            Text(
              'No Tasks Found',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Color(0xFFFFA726),
              ),
            ),
          ],
        ),
      );
    }

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: columns,
        crossAxisSpacing: gap,
        mainAxisSpacing: gap,
        mainAxisExtent: taskCardHeight(width),
      ),
      itemCount: tasks.length,
      itemBuilder: (context, index) {
        final todo = tasks[index];

        return TaskCard(
          todo: todo,
          color: taskColors[todo.colorIndex.abs() % taskColors.length],
          onToggle: () => toggle(todo),
          onEdit: () => openTask(todo),
          onDelete: () => deleteTodo(todo),
          onDetails: () => showDetails(todo),
          onTogglePin: () => togglePin(todo),
          onToggleImportant: () => toggleImportant(todo),
        );
      },
    );
  }

  void showFilters() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheet) {
        final width = MediaQuery.of(sheet).size.width;
        final height = MediaQuery.of(sheet).size.height;

        final columns = width < 500
            ? 2
            : width < 900
            ? 3
            : 4;

        return ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
          child: SizedBox(
            height: height * 0.85,
            child: VideoBackground(
              overlayColor: Colors.transparent,
              enableVideo: false,
              child: SafeArea(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 42,
                        height: 5,
                        decoration: BoxDecoration(
                          color: Colors.transparent,
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      const SizedBox(height: 16),
                      sectionTitle('Filter'),
                      GridView.count(
                        crossAxisCount: columns,
                        crossAxisSpacing: 8,
                        mainAxisSpacing: 8,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        children: Filter.values.map((value) {
                          return optionCard(
                            filterName(value),
                            filterIcon(value),
                            filter == value,
                            () {
                              setState(() {
                                filter = value;
                              });
                              Navigator.pop(sheet);
                            },
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 14),
                      sectionTitle('Sort'),
                      GridView.count(
                        crossAxisCount: columns,
                        crossAxisSpacing: 8,
                        mainAxisSpacing: 8,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        children: SortType.values.map((value) {
                          return optionCard(
                            sortName(value),
                            Icons.sort,
                            sortType == value,
                            () {
                              setState(() {
                                sortType = value;
                              });
                              Navigator.pop(sheet);
                            },
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 14),
                      sectionTitle('Category'),
                      GridView.count(
                        crossAxisCount: columns,
                        crossAxisSpacing: 8,
                        mainAxisSpacing: 8,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        children: [
                          optionCard(
                            'All',
                            Icons.apps,
                            categoryFilter == null,
                            () {
                              setState(() {
                                categoryFilter = null;
                              });
                              Navigator.pop(sheet);
                            },
                          ),
                          ...Category.values.map((value) {
                            return optionCard(
                              categoryName(value),
                              Icons.category,
                              categoryFilter == value,
                              () {
                                setState(() {
                                  categoryFilter = value;
                                });
                                Navigator.pop(sheet);
                              },
                            );
                          }),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  void showDetails(Todo todo) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheet) {
        final width = MediaQuery.of(sheet).size.width;

        final columns = width < 500
            ? 2
            : width < 900
            ? 3
            : 4;

        return TaskDetailsSheet(
          todo: todo,
          columns: columns,
          enableVideo: false,
          status: todo.done ? 'Completed' : 'Pending',
          priority: priorityName(todo.priority),
          category: categoryName(todo.category),
          repeat: repeatName(todo.repeat),
          important: todo.important ? 'Yes' : 'No',
          pinned: todo.pinned ? 'Yes' : 'No',
          description: todo.description,
          completionDate: todo.completionDate == null
              ? null
              : dateText(todo.completionDate!),
          onEdit: () {
            Navigator.pop(sheet);
            openTask(todo);
          },
          onDelete: () {
            Navigator.pop(sheet);
            deleteTodo(todo);
          },
        );
      },
    );
  }
}

class _SpeedometerPainter extends CustomPainter {
  final double progress;

  const _SpeedometerPainter({required this.progress});

  static const Color _deepOrange = Color(0xFFFF4500);
  static const Color _orange = Color(0xFFFF6A00);
  static const Color _lightOrange = Color(0xFFFFB347);
  static const Color _trackColor = Color(0xFF302019);
  static const Color _tickColor = Color(0xFF050505);

  @override
  void paint(Canvas canvas, Size size) {
    const startAngle = math.pi;
    const sweepAngle = math.pi;

    final rect = Rect.fromLTWH(10, 4, size.width - 20, (size.height - 12) * 2);

    final currentProgress = progress.clamp(0.0, 1.0).toDouble();

    final trackPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round
      ..color = _trackColor;

    final progressPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round
      ..shader = const LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: [_deepOrange, _orange, _lightOrange],
      ).createShader(rect);

    // Draw the complete dark background track.
    canvas.drawArc(rect, startAngle, sweepAngle, false, trackPaint);

    // Draw the orange gradient according to the actual progress.
    if (currentProgress > 0) {
      canvas.drawArc(
        rect,
        startAngle,
        sweepAngle * currentProgress,
        false,
        progressPaint,
      );
    }

    // Draw 40 black graduation marks over the orange progress arc.
    // Every fifth mark is longer and thicker.
    final center = rect.center;
    final radiusX = rect.width / 2;
    final radiusY = rect.height / 2;

    for (int i = 0; i <= 40; i++) {
      final tickProgress = i / 40;

      // Only show markings on the orange completed section.
      if (tickProgress > currentProgress) continue;

      final angle = startAngle + sweepAngle * tickProgress;

      final isMajorTick = i % 5 == 0;

      final innerFactor = isMajorTick ? 0.91 : 0.94;
      final outerFactor = isMajorTick ? 1.09 : 1.06;

      final innerPoint = Offset(
        center.dx + math.cos(angle) * radiusX * innerFactor,
        center.dy + math.sin(angle) * radiusY * innerFactor,
      );

      final outerPoint = Offset(
        center.dx + math.cos(angle) * radiusX * outerFactor,
        center.dy + math.sin(angle) * radiusY * outerFactor,
      );

      final tickPaint = Paint()
        ..color = _tickColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = isMajorTick ? 2.8 : 1.6
        ..strokeCap = StrokeCap.round;

      canvas.drawLine(innerPoint, outerPoint, tickPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _SpeedometerPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}

class TaskDetailsSheet extends StatelessWidget {
  final Todo todo;
  final int columns;
  final bool enableVideo;
  final String status;
  final String priority;
  final String category;
  final String repeat;
  final String important;
  final String pinned;
  final String description;
  final String? completionDate;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const TaskDetailsSheet({
    super.key,
    required this.todo,
    required this.columns,
    required this.status,
    required this.priority,
    required this.category,
    required this.repeat,
    this.enableVideo = true,
    required this.important,
    required this.pinned,
    required this.description,
    required this.completionDate,
    required this.onEdit,
    required this.onDelete,
  });

  Widget infoCard(String title, String value) {
    const gradients = [
      [Color(0xFFFF4500), Color(0xFFFFB347)],
      [Color(0xFFFF6A00), Color(0xFFFFA726)],
      [Color(0xFFFF5722), Color(0xFFFFB74D)],
      [Color(0xFFFF8C00), Color(0xFFFFCC80)],
      [Color(0xFFE65100), Color(0xFFFFA726)],
      [Color(0xFFFF7043), Color(0xFFFFB74D)],
    ];

    final index = switch (title) {
      'Status' => 0,
      'Priority' => 1,
      'Category' => 2,
      'Repeat' => 3,
      'Important' => 4,
      'Pinned' => 5,
      'Completion Date' => 0,
      _ => 0,
    };

    final delay = switch (title) {
      'Status' => 0,
      'Priority' => 70,
      'Category' => 140,
      'Repeat' => 210,
      'Important' => 280,
      'Pinned' => 350,
      'Completion Date' => 420,
      _ => 0,
    };

    return AnimatedCard(
      delay: delay,
      duration: const Duration(milliseconds: 500),
      beginScale: 0.85,
      slideOffset: 12,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.black,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: gradients[index][0], width: 1.2),
          boxShadow: const [
            BoxShadow(
              color: Colors.transparent,
              blurRadius: 8,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Color(0xFFFFA726),
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              value,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Color(0xFFFFB347),
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.of(context).size.height;

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
      child: SizedBox(
        height: height * 0.85,
        child: VideoBackground(
          overlayColor: Colors.transparent,
          enableVideo: false,
          child: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 42,
                    height: 5,
                    decoration: BoxDecoration(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    todo.title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 40,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFFFFA726),
                    ),
                  ),
                  const SizedBox(height: 18),
                  GridView.count(
                    crossAxisCount: columns,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                    childAspectRatio: 1.6,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    children: [
                      infoCard('Status', status),
                      infoCard('Priority', priority),
                      infoCard('Category', category),
                      infoCard('Repeat', repeat),
                      infoCard('Important', important),
                      infoCard('Pinned', pinned),
                    ],
                  ),
                  if (description.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFF120B06),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFFFF8C00)),
                        ),
                        child: Text(
                          description,
                          style: const TextStyle(
                            color: Color(0xFFFFB347),
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                  if (completionDate != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: infoCard('Completion Date', completionDate!),
                    ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: onEdit,
                          icon: const Icon(Icons.edit),
                          label: const Text('Edit Task'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFFF8C00),
                            foregroundColor: Colors.black,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: onDelete,
                          icon: const Icon(Icons.delete_outline),
                          label: const Text('Delete Task'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFFF5722),
                            foregroundColor: Colors.black,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
