import 'dart:math' as math;
import 'dart:convert';
import 'dart:typed_data';

import '../ai_assistant/screens/assistant_screen.dart';

import 'package:shared_preferences/shared_preferences.dart';

import 'profile_screen.dart';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/todo_provider.dart';
import '../models/todo.dart';
import '../utils/todo_utils.dart';
import '../widgets/common_widgets.dart';
import '../widgets/task_card.dart';
import '../widgets/task_form.dart';
import '../widgets/animated_card.dart';
import '../widgets/hover_lift.dart';
import '../services/auth_service.dart';
import 'calender_page.dart';
import 'insights_page.dart';
import 'api_tasks_screen.dart';

class TodoScreen extends StatefulWidget {
  const TodoScreen({super.key});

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
  late final TodoProvider _todoProvider;
  late final VoidCallback _todoListener;
  static const String _photoKey = 'profile_photo_base64';

  Uint8List? _profilePhotoBytes;

  Future<void> _loadProfilePhoto() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final encodedPhoto = preferences.getString(_photoKey);

      if (!mounted) return;

      setState(() {
        _profilePhotoBytes = encodedPhoto != null && encodedPhoto.isNotEmpty
            ? base64Decode(encodedPhoto)
            : null;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _profilePhotoBytes = null;
      });
    }
  }

  int? _lastCompletedCount;
  bool _completionCountInitialized = false;
  OverlayEntry? _celebrationEntry;
  List<Color> get taskColors => const [
    Color(0xFFFF6A00),
    Color(0xFFFF8C00),
    Color(0xFFFFA726),
    Color(0xFFFFB74D),
    Color(0xFFFF5722),
  ];
  void _showCompletionCelebration() {
    if (!mounted || _celebrationEntry != null) return;

    late final OverlayEntry entry;

    entry = OverlayEntry(
      builder: (context) {
        return _CompletionCelebration(
          onFinished: () {
            if (_celebrationEntry == entry) {
              entry.remove();
              entry.dispose();
              _celebrationEntry = null;
            }
          },
        );
      },
    );

    _celebrationEntry = entry;
    Overlay.of(context).insert(entry);
  }

  Widget _gradientIcon(IconData icon, {double size = 22}) {
    return ShaderMask(
      blendMode: BlendMode.srcIn,
      shaderCallback: (bounds) {
        return const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFFF4500),
            Color(0xFFFF6A00),
            Color(0xFFFFA726),
            Color(0xFFFFB347),
          ],
        ).createShader(bounds);
      },
      child: Icon(icon, size: size, color: Colors.white),
    );
  }

  @override
  void initState() {
    super.initState();
    _loadProfilePhoto();

    search.addListener(() {
      setState(() {
        query = search.text.toLowerCase();
      });
    });

    _todoProvider = context.read<TodoProvider>();

    _todoListener = () {
      if (!mounted || _todoProvider.isLoading) return;

      final currentCount = _todoProvider.completed;

      if (!_completionCountInitialized) {
        _lastCompletedCount = currentCount;
        _completionCountInitialized = true;
        return;
      }

      if (currentCount > (_lastCompletedCount ?? currentCount)) {
        _showCompletionCelebration();
      }

      _lastCompletedCount = currentCount;
    };

    _todoProvider.addListener(_todoListener);
  }

  @override
  void dispose() {
    _todoProvider.removeListener(_todoListener);

    _celebrationEntry?.remove();
    _celebrationEntry?.dispose();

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

  void openAssistant() {
    final todoProvider = context.read<TodoProvider>();

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider.value(
          value: todoProvider,
          child: const AssistantScreen(),
        ),
      ),
    );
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

  double contentGap(double width) {
    if (width < 500) return 8;
    if (width < 900) return 10;
    return 12;
  }

  int taskColumns(double width) {
    if (width < 600) return 1;
    if (width < 900) return 2;
    if (width < 1200) return 3;
    if (width < 1400) return 4;
    return 5;
  }

  double taskCardHeight(double width) {
    if (width < 600) return 270;
    if (width < 900) return 275;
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
        backgroundColor: Color(0xFF120B08),
        body: Center(
          child: CircularProgressIndicator(color: Color(0xFFFF8C00)),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFF120B08),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.all(width < 500 ? 10 : 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _header(width),
              const SizedBox(height: 12),
              _welcomeBanner(width),
              const SizedBox(height: 12),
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

      floatingActionButton: HoverLift(
        lift: 5,
        scale: 1.05,
        glowBlur: 22,
        glowSpread: 1,
        child: Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              colors: [Color(0xFFFFB347), Color(0xFFFF8C00), Color(0xFFE66A00)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFFF8C00).withValues(alpha: 0.40),
                blurRadius: 20,
                spreadRadius: 1,
                offset: const Offset(0, 5),
              ),
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.45),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: FloatingActionButton(
            onPressed: () => openTask(),
            elevation: 0,
            highlightElevation: 0,
            backgroundColor: Colors.transparent,
            foregroundColor: Colors.black,
            shape: const CircleBorder(),
            child: const Icon(Icons.add_rounded, size: 32, weight: 700),
          ),
        ),
      ),
    );
  }

  String get _greeting {
    final hour = DateTime.now().hour;

    if (hour >= 5 && hour < 12) {
      return 'Good Morning';
    } else if (hour >= 12 && hour < 17) {
      return 'Good Afternoon';
    } else if (hour >= 17 && hour < 21) {
      return 'Good Evening';
    } else {
      return 'Good Night';
    }
  }

  String get _userName {
    final user = AuthService.instance.currentUser;

    final displayName = user?.displayName?.trim();

    if (displayName != null && displayName.isNotEmpty) {
      return displayName;
    }

    final email = user?.email;

    if (email != null && email.contains('@')) {
      final name = email.split('@').first.replaceAll(RegExp(r'[._-]+'), ' ');

      return name
          .split(' ')
          .where((part) => part.isNotEmpty)
          .map((part) => '${part[0].toUpperCase()}${part.substring(1)}')
          .join(' ');
    }

    return 'there';
  }

  Widget _welcomeBanner(double width) {
    final isMobile = width < 500;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: isMobile ? 16 : 22,
        vertical: isMobile ? 15 : 19,
      ),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF382216), Color(0xFF21140F), Color(0xFF170D09)],
        ),
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: const Color(0xFFE6A15A).withValues(alpha: 0.38),
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFC96828).withValues(alpha: 0.12),
            blurRadius: 18,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _greeting,
                  style: TextStyle(
                    color: const Color(0xFFE6A15A),
                    fontSize: isMobile ? 12 : 14,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.1,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'Welcome, $_userName!',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: const Color(0xFFF5E6D3),
                    fontSize: isMobile ? 21 : 27,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'Every small step brings you closer to your goals.',
                  maxLines: 2,
                  style: TextStyle(
                    color: const Color(0xFFB9A28E),
                    fontSize: isMobile ? 10 : 12,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Container(
            width: isMobile ? 47 : 58,
            height: isMobile ? 47 : 58,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFE6A15A), Color(0xFFC96828)],
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFC96828).withValues(alpha: 0.3),
                  blurRadius: 15,
                ),
              ],
            ),
            child: Icon(
              DateTime.now().hour >= 5 && DateTime.now().hour < 12
                  ? Icons.wb_sunny_rounded
                  : DateTime.now().hour >= 12 && DateTime.now().hour < 17
                  ? Icons.wb_sunny_outlined
                  : DateTime.now().hour >= 17 && DateTime.now().hour < 21
                  ? Icons.wb_twilight_rounded
                  : Icons.nightlight_round,
              color: const Color(0xFF21140F),
              size: isMobile ? 25 : 31,
            ),
          ),
        ],
      ),
    );
  }

  Widget _accountAvatar() {
    return Container(
      width: 34,
      height: 34,
      padding: const EdgeInsets.all(2),
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [Color(0xFFFF4500), Color(0xFFFF6A00), Color(0xFFFFB347)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: ClipOval(
        child: _profilePhotoBytes != null
            ? Image.memory(
                _profilePhotoBytes!,
                width: 30,
                height: 30,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) =>
                    _gradientIcon(Icons.account_circle_outlined, size: 25),
              )
            : Container(
                color: const Color(0xFF15100C),
                alignment: Alignment.center,
                child: _gradientIcon(Icons.account_circle_outlined, size: 25),
              ),
      ),
    );
  }

  Widget _header(double width) {
    final isMobile = width < 500;
    final navigationActions = Row(
      mainAxisAlignment: isMobile
          ? MainAxisAlignment.spaceEvenly
          : MainAxisAlignment.start,
      mainAxisSize: isMobile ? MainAxisSize.max : MainAxisSize.min,
      children: [
        _headerAction(
          Icons.tune_rounded,
          'Filter',
          showFilters,
          showLabel: isMobile,
        ),
        _headerAction(
          Icons.calendar_month_rounded,
          'Calendar',
          openCalendar,
          showLabel: isMobile,
        ),
        _headerAction(
          Icons.insights_rounded,
          'Insights',
          openInsights,
          showLabel: isMobile,
        ),
        _headerAction(
          Icons.smart_toy_rounded,
          'AI Assistant',
          openAssistant,
          showLabel: isMobile,
        ),
      ],
    );

    final accountButton = HoverLift(
      lift: 4,
      scale: 1.08,
      glowBlur: 12,
      child: PopupMenuButton<String>(
        tooltip: 'Account',
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
        color: const Color(0xFF15100C),
        icon: _accountAvatar(),
        onSelected: (value) {
          if (value == 'profile') {
            openProfile();
          } else if (value == 'api_tasks') {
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
            value: 'profile',
            child: Row(
              children: [
                Icon(Icons.person_outline_rounded, color: Color(0xFFFFB347)),
                SizedBox(width: 10),
                Text('My Profile', style: TextStyle(color: Color(0xFFFFB347))),
              ],
            ),
          ),
          const PopupMenuItem<String>(
            value: 'api_tasks',
            child: Row(
              children: [
                Icon(Icons.cloud_download_outlined, color: Color(0xFFFFA726)),
                SizedBox(width: 10),
                Text('API Tasks', style: TextStyle(color: Color(0xFFFFB347))),
              ],
            ),
          ),
          const PopupMenuItem<String>(
            value: 'sign_out',
            child: Row(
              children: [
                Icon(Icons.logout, color: Color(0xFFFF5722)),
                SizedBox(width: 10),
                Text('Sign Out', style: TextStyle(color: Color(0xFFFF5722))),
              ],
            ),
          ),
        ],
      ),
    );

    final logo = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: isMobile ? 34 : 40,
          height: isMobile ? 34 : 40,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFFF4500), Color(0xFFFFA726)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(11),
            boxShadow: const [
              BoxShadow(color: Color(0x55FF6A00), blurRadius: 10),
            ],
          ),
          child: Icon(
            Icons.check_rounded,
            color: Colors.black,
            size: isMobile ? 25 : 30,
            weight: 3.5,
          ),
        ),
        const SizedBox(width: 10),
        Flexible(
          child: ShaderMask(
            blendMode: BlendMode.srcIn,
            shaderCallback: (bounds) => const LinearGradient(
              colors: [
                Color(0xFFFF4500),
                Color(0xFFFF6A00),
                Color(0xFFFFA726),
                Color(0xFFFFB347),
              ],
            ).createShader(bounds),
            child: Text(
              'My Todo List',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: Colors.white,
                fontSize: isMobile ? 17 : 22,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.3,
              ),
            ),
          ),
        ),
      ],
    );

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: isMobile ? 12 : 18,
        vertical: isMobile ? 10 : 9,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFF080808),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF713000), width: 0.8),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1AFF6A00),
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: isMobile
          ? Column(
              children: [
                Row(
                  children: [
                    Expanded(child: logo),
                    accountButton,
                  ],
                ),
                const SizedBox(height: 8),
                navigationActions,
              ],
            )
          : Row(
              children: [
                Expanded(child: logo),
                const SizedBox(width: 12),
                navigationActions,
                const SizedBox(width: 8),
                accountButton,
              ],
            ),
    );
  }

  Widget _headerAction(
    IconData icon,
    String tooltip,
    VoidCallback onPressed, {
    bool showLabel = false,
  }) {
    return HoverLift(
      lift: 4,
      scale: 1.08,
      glowBlur: 12,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            onPressed: onPressed,
            tooltip: tooltip,
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
            icon: _gradientIcon(icon, size: 21),
          ),
          if (showLabel)
            Text(
              tooltip,
              style: const TextStyle(
                color: Color(0xFFFFB347),
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
        ],
      ),
    );
  }

  Widget _statTile(String label, String value, IconData icon) {
    const foreground = Color(0xFF241006);

    return HoverLift(
      lift: 5,
      scale: 1.025,
      glowBlur: 14,
      glowSpread: 1,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFFFF4D00),
              Color(0xFFFF7900),
              Color(0xFFFF9A26),
              Color(0xFFFFC078),
            ],
          ),
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: const Color(0xFFFFD8A8), width: 0.8),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Stack(
            children: [
              Positioned(
                top: -25,
                right: -18,
                child: Container(
                  width: 45,
                  height: 45,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.13),
                  ),
                ),
              ),
              Positioned.fill(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 1,
                    vertical: 2,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(icon, size: 14, color: foreground),
                      const SizedBox(height: 1),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          value,
                          maxLines: 1,
                          style: const TextStyle(
                            color: foreground,
                            fontSize: 14,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          label,
                          maxLines: 1,
                          style: const TextStyle(
                            color: foreground,
                            fontSize: 8,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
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

    final statColumns = width < 500
        ? 5
        : width < 900
        ? 3
        : 5;

    return GridView(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: statColumns,
        crossAxisSpacing: width < 500 ? 8 : 10,
        mainAxisSpacing: 8,
        mainAxisExtent: width < 500 ? 68 : 72,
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
    final isMobile = width < 500;

    const orangeGradient = LinearGradient(
      colors: [Color(0xFFFF4500), Color(0xFFFF6A00), Color(0xFFFFB347)],
    );

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF090909),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: const Color(0xFF713000), width: 1),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1AFF6A00),
            blurRadius: 12,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: TextField(
        controller: search,
        style: TextStyle(
          color: const Color(0xFFFFD29A),
          fontSize: isMobile ? 13 : 14,
          fontWeight: FontWeight.w500,
        ),
        cursorColor: const Color(0xFFFF8C00),
        decoration: InputDecoration(
          hintText: 'Search your tasks...',
          hintStyle: TextStyle(
            color: Colors.white38,
            fontSize: isMobile ? 12 : 13,
          ),
          prefixIcon: Padding(
            padding: const EdgeInsets.all(12),
            child: ShaderMask(
              blendMode: BlendMode.srcIn,
              shaderCallback: (bounds) => orangeGradient.createShader(bounds),
              child: const Icon(
                Icons.search_rounded,
                color: Colors.white,
                size: 23,
              ),
            ),
          ),
          suffixIcon: search.text.isNotEmpty
              ? IconButton(
                  tooltip: 'Clear Search',
                  onPressed: () {
                    search.clear();
                  },
                  icon: const Icon(
                    Icons.close_rounded,
                    color: Color(0xFFFFA726),
                    size: 19,
                  ),
                )
              : null,
          border: InputBorder.none,
          contentPadding: EdgeInsets.symmetric(vertical: isMobile ? 13 : 16),
        ),
      ),
    );
  }

  Widget _progress(double width) {
    final percentage = progress.clamp(0.0, 1.0).toDouble();
    final isMobile = width < 500;

    const orangeGradient = LinearGradient(
      colors: [Color(0xFFFF4500), Color(0xFFFF6A00), Color(0xFFFFB347)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    );

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        vertical: isMobile ? 14 : 18,
        horizontal: isMobile ? 12 : 18,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFF090909),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFF713000), width: 1),
        boxShadow: const [
          BoxShadow(
            color: Color(0x22FF6A00),
            blurRadius: 16,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  gradient: orangeGradient,
                  borderRadius: BorderRadius.circular(9),
                  boxShadow: const [
                    BoxShadow(color: Color(0x44FF6A00), blurRadius: 9),
                  ],
                ),
                child: const Icon(
                  Icons.bolt_rounded,
                  color: Colors.black,
                  size: 21,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ShaderMask(
                  blendMode: BlendMode.srcIn,
                  shaderCallback: (bounds) =>
                      orangeGradient.createShader(bounds),
                  child: Text(
                    'DAILY PROGRESS',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.5,
                      fontSize: isMobile ? 11 : 13,
                    ),
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF211208),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFF713000)),
                ),
                child: const Text(
                  'TODAY',
                  style: TextStyle(
                    color: Color(0xFFFFB347),
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: isMobile ? 100 : 115,
            width: isMobile ? 200 : 220,
            child: CustomPaint(
              painter: _SpeedometerPainter(progress: percentage),
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.only(top: 30),
                  child: ShaderMask(
                    blendMode: BlendMode.srcIn,
                    shaderCallback: (bounds) =>
                        orangeGradient.createShader(bounds),
                    child: Text(
                      '${(percentage * 100).round()}%',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: isMobile ? 27 : 31,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'TASKS COMPLETED',
            style: TextStyle(
              color: Color(0xFFFFB347),
              fontSize: 10,
              fontWeight: FontWeight.w600,
              letterSpacing: 2,
            ),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: percentage,
              minHeight: 5,
              backgroundColor: const Color(0xFF292019),
              valueColor: const AlwaysStoppedAnimation<Color>(
                Color(0xFFFF8C00),
              ),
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
          child: Container(
            height: height * 0.85,
            decoration: const BoxDecoration(
              color: Color(0xFF120B08),
              borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
            ),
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

  Future<void> openProfile() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ProfileScreen()),
    );

    if (!mounted) return;

    await _loadProfilePhoto();
  }
}

class _CompletionCelebration extends StatefulWidget {
  final VoidCallback onFinished;

  const _CompletionCelebration({required this.onFinished});

  @override
  State<_CompletionCelebration> createState() => _CompletionCelebrationState();
}

class _CompletionCelebrationState extends State<_CompletionCelebration>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );

    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        widget.onFinished();
      }
    });

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Material(
        color: Colors.transparent,
        child: Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(painter: _ConfettiPainter(_controller)),
            ),
            Center(
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, child) {
                  final progress = _controller.value;
                  final scale = Curves.elasticOut.transform(
                    (progress * 2.5).clamp(0.0, 1.0).toDouble(),
                  );
                  return Opacity(
                    opacity: (1 - progress * 0.45).clamp(0.0, 1.0).toDouble(),
                    child: Transform.scale(scale: scale, child: child),
                  );
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 25,
                    vertical: 20,
                  ),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [
                        Color(0xFF382216),
                        Color(0xFF21140F),
                        Color(0xFF170D09),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: const Color(0xFFE6A15A),
                      width: 1.3,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFC96828).withValues(alpha: 0.35),
                        blurRadius: 30,
                        spreadRadius: 3,
                      ),
                    ],
                  ),
                  child: const Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.celebration_rounded,
                        color: Color(0xFFE6A15A),
                        size: 43,
                      ),
                      SizedBox(height: 10),
                      Text(
                        'Task Completed!',
                        style: TextStyle(
                          color: Color(0xFFF5E6D3),
                          fontSize: 19,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      SizedBox(height: 5),
                      Text(
                        'Another goal achieved.',
                        style: TextStyle(
                          color: Color(0xFFB9A28E),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ConfettiPainter extends CustomPainter {
  final Animation<double> animation;

  _ConfettiPainter(this.animation) : super(repaint: animation);

  static const List<Color> _colors = [
    Color(0xFFC96828),
    Color(0xFFE6A15A),
    Color(0xFFF5E6D3),
    Color(0xFFFFB347),
    Color(0xFFB87333),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final random = math.Random(18);
    final progress = animation.value;

    for (int i = 0; i < 85; i++) {
      final startX = random.nextDouble() * size.width;
      final speed = 0.65 + random.nextDouble() * 0.7;
      final phase = random.nextDouble() * math.pi * 2;
      final particleSize = 3.0 + random.nextDouble() * 5;

      final x = startX + math.sin(progress * 7 + phase) * 35;

      final y = -30 + progress * (size.height + 60) * speed;

      final opacity = (1 - progress * 0.65).clamp(0.0, 1.0).toDouble();
      final paint = Paint()
        ..color = _colors[i % _colors.length].withValues(alpha: opacity);

      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(progress * 8 + phase);

      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset.zero,
            width: particleSize,
            height: particleSize * 1.8,
          ),
          const Radius.circular(2),
        ),
        paint,
      );

      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter oldDelegate) => false;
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

    canvas.drawArc(rect, startAngle, sweepAngle, false, trackPaint);

    if (currentProgress > 0) {
      canvas.drawArc(
        rect,
        startAngle,
        sweepAngle * currentProgress,
        false,
        progressPaint,
      );
    }

    final center = rect.center;
    final radiusX = rect.width / 2;
    final radiusY = rect.height / 2;

    for (int i = 0; i <= 40; i++) {
      final tickProgress = i / 40;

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
    required this.important,
    required this.pinned,
    required this.description,
    required this.completionDate,
    required this.onEdit,
    required this.onDelete,
  });

  static const Color _surface = Color(0xFF21140F);
  static const Color _amber = Color(0xFFE6A15A);
  static const Color _orange = Color(0xFFC96828);
  static const Color _text = Color(0xFFF5E6D3);
  static const Color _muted = Color(0xFFB9A28E);

  static const LinearGradient _accentGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFA94E1D), Color(0xFFC96828), Color(0xFFE6A15A)],
  );

  Widget infoCard(String title, String value) {
    final icon = switch (title) {
      'Status' => Icons.check_circle_outline_rounded,
      'Priority' => Icons.flag_outlined,
      'Category' => Icons.category_outlined,
      'Repeat' => Icons.repeat_rounded,
      'Important' => Icons.star_outline_rounded,
      'Pinned' => Icons.push_pin_outlined,
      'Completion Date' => Icons.calendar_month_outlined,
      _ => Icons.info_outline_rounded,
    };

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF2C1A12), Color(0xFF1B100B)],
        ),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: _orange.withValues(alpha: 0.28)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.22),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: _amber, size: 21),
          const SizedBox(height: 9),
          Text(
            title.toUpperCase(),
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: _muted,
              fontSize: 9,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.1,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: _text,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget sectionTitle(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: _amber, size: 17),
        const SizedBox(width: 9),
        Text(
          title,
          style: const TextStyle(
            color: _text,
            fontSize: 11,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Container(height: 1, color: _orange.withValues(alpha: 0.25)),
        ),
      ],
    );
  }

  Widget actionButton({
    required String label,
    required IconData icon,
    required VoidCallback onPressed,
    required List<Color> colors,
  }) {
    return Expanded(
      child: HoverLift(
        lift: 3,
        scale: 1.015,
        glowBlur: 14,
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: colors,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(13),
            boxShadow: [
              BoxShadow(
                color: colors.first.withValues(alpha: 0.22),
                blurRadius: 13,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ElevatedButton.icon(
            onPressed: onPressed,
            icon: Icon(icon, size: 18),
            label: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.transparent,
              foregroundColor: Colors.black,
              shadowColor: Colors.transparent,
              elevation: 0,
              padding: const EdgeInsets.symmetric(vertical: 15),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(13),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final height = MediaQuery.of(context).size.height;

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
      child: Container(
        height: height * 0.88,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF21140F), Color(0xFF120B08), Color(0xFF0D0806)],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 850),
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  horizontal: width < 500 ? 16 : 28,
                  vertical: 12,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 42,
                        height: 4,
                        decoration: BoxDecoration(
                          color: _amber.withValues(alpha: 0.4),
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'TASK DETAILS',
                            style: TextStyle(
                              color: _amber,
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 2,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(context),
                          tooltip: 'Close',
                          icon: const Icon(
                            Icons.close_rounded,
                            color: _muted,
                            size: 20,
                          ),
                          style: IconButton.styleFrom(
                            backgroundColor: _surface,
                            side: BorderSide(
                              color: _orange.withValues(alpha: 0.25),
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 10),

                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Color(0xFF382216),
                            Color(0xFF21140F),
                            Color(0xFF170D09),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(19),
                        border: Border.all(
                          color: _amber.withValues(alpha: 0.35),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: _orange.withValues(alpha: 0.10),
                            blurRadius: 22,
                            offset: const Offset(0, 7),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 34,
                            height: 3,
                            decoration: BoxDecoration(
                              gradient: _accentGradient,
                              borderRadius: BorderRadius.circular(5),
                            ),
                          ),
                          const SizedBox(height: 15),
                          Text(
                            todo.title,
                            style: TextStyle(
                              fontSize: width < 500 ? 23 : 30,
                              fontWeight: FontWeight.w900,
                              color: _text,
                              height: 1.2,
                              letterSpacing: -0.4,
                            ),
                          ),
                          const SizedBox(height: 15),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: todo.done
                                  ? Colors.green.withValues(alpha: 0.13)
                                  : _orange.withValues(alpha: 0.13),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: todo.done
                                    ? Colors.green.withValues(alpha: 0.45)
                                    : _amber.withValues(alpha: 0.4),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  todo.done
                                      ? Icons.check_circle_rounded
                                      : Icons.timelapse_rounded,
                                  size: 13,
                                  color: todo.done
                                      ? Colors.greenAccent
                                      : _amber,
                                ),
                                const SizedBox(width: 7),
                                Text(
                                  status.toUpperCase(),
                                  style: TextStyle(
                                    color: todo.done
                                        ? Colors.greenAccent
                                        : _amber,
                                    fontSize: 9,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 1,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 25),

                    sectionTitle('OVERVIEW', Icons.dashboard_outlined),
                    const SizedBox(height: 13),

                    GridView.count(
                      crossAxisCount: columns,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                      childAspectRatio: width < 500 ? 1.45 : 1.75,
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

                    if (description.isNotEmpty) ...[
                      const SizedBox(height: 25),
                      sectionTitle('DESCRIPTION', Icons.notes_rounded),
                      const SizedBox(height: 13),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(17),
                        decoration: BoxDecoration(
                          color: _surface,
                          borderRadius: BorderRadius.circular(15),
                          border: Border.all(
                            color: _orange.withValues(alpha: 0.25),
                          ),
                        ),
                        child: Text(
                          description,
                          style: const TextStyle(
                            color: _text,
                            fontSize: 13,
                            height: 1.7,
                          ),
                        ),
                      ),
                    ],

                    if (completionDate != null) ...[
                      const SizedBox(height: 23),
                      sectionTitle(
                        'COMPLETION INFORMATION',
                        Icons.event_available_outlined,
                      ),
                      const SizedBox(height: 13),
                      infoCard('Completion Date', completionDate!),
                    ],

                    const SizedBox(height: 28),

                    sectionTitle('ACTIONS', Icons.bolt_rounded),
                    const SizedBox(height: 15),

                    Row(
                      children: [
                        actionButton(
                          label: 'Edit Task',
                          icon: Icons.edit_rounded,
                          onPressed: onEdit,
                          colors: const [Color(0xFFE6A15A), Color(0xFFC96828)],
                        ),
                        const SizedBox(width: 12),
                        actionButton(
                          label: 'Delete Task',
                          icon: Icons.delete_outline_rounded,
                          onPressed: onDelete,
                          colors: const [Color(0xFFD97757), Color(0xFF9E3826)],
                        ),
                      ],
                    ),

                    const SizedBox(height: 22),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
