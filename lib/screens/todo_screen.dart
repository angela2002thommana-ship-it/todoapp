import 'dart:math' as math;
import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' show ImageFilter;

import 'settings_screen.dart';
import '../ai_assistant/screens/assistant_screen.dart';

import 'package:shared_preferences/shared_preferences.dart';

import 'profile_screen.dart';

import 'package:flutter/material.dart';
import 'package:animated_reorderable/animated_reorderable.dart';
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
import '../theme/app_theme_controller.dart';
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
  bool _isReordering = false;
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
  List<Color> get taskColors {
    final scheme = Theme.of(context).colorScheme;

    return [
      scheme.primary,
      scheme.secondary,
      scheme.tertiary,
      scheme.primaryContainer,
      scheme.secondaryContainer,
    ];
  }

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
    final scheme = Theme.of(context).colorScheme;
    final iconColor = AppThemeController.instance.componentColor('icon');

    return ShaderMask(
      blendMode: BlendMode.srcIn,
      shaderCallback: (bounds) {
        return LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: iconColor == null
              ? [scheme.primary, scheme.secondary, scheme.tertiary]
              : [iconColor, iconColor, iconColor],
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
      if (sortType == SortType.manual) {
        return a.sortOrder.compareTo(b.sortOrder);
      }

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

  Todo? get _nearestUpcomingTodo {
    final upcoming = todos.where((todo) {
      final dueDate = todo.completionDate;
      return !todo.done && dueDate != null && daysLeft(dueDate) >= 0;
    }).toList();

    if (upcoming.isEmpty) return null;

    upcoming.sort((a, b) {
      final dateComparison = a.completionDate!.compareTo(b.completionDate!);
      if (dateComparison != 0) return dateComparison;
      return a.createdAt.compareTo(b.createdAt);
    });

    return upcoming.first;
  }

  String _sortName(SortType value) {
    return switch (value) {
      SortType.smart => 'Smart',
      SortType.dueDate => 'Due Date',
      SortType.priority => 'Priority',
      SortType.alphabetical => 'A–Z',
      SortType.newest => 'Newest',
      SortType.manual => 'Manual',
    };
  }

  void _toggleReorderMode() {
    if (_isReordering) {
      setState(() => _isReordering = false);
      return;
    }

    // Reordering must operate on the complete task collection.
    // Clear active filters/search and switch to the persisted manual order.
    search.clear();
    setState(() {
      _isReordering = true;
      sortType = SortType.manual;
      filter = Filter.all;
      categoryFilter = null;
      query = '';
    });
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
      builder: (context, child) {
        return Theme(data: Theme.of(context), child: child!);
      },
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
        final scheme = Theme.of(dialogContext).colorScheme;

        return AlertDialog(
          backgroundColor: scheme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: scheme.primary),
          ),
          title: Text(
            'Sign Out?',
            style: TextStyle(
              color: scheme.primary,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Text(
            'Are you sure you want to sign out of your account?',
            style: TextStyle(color: scheme.onSurface),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, true),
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

  int taskColumns(double width) => 2;

  double taskCardHeight(double width) {
    if (width < 600) return 270;
    if (width < 900) return 275;
    if (width < 1200) return 280;
    return 290;
  }

  Color _foregroundFor(Color background) {
    return background.computeLuminance() > 0.48
        ? const Color(0xFF17120D)
        : Colors.white;
  }

  @override
  Widget build(BuildContext context) {
    final themeController = AppThemeController.instance;

    return AnimatedBuilder(
      animation: themeController,
      builder: (context, _) {
        final baseTheme = Theme.of(context);
        final baseScheme = baseTheme.colorScheme;

        final backgroundColor =
            themeController.componentColor('background') ?? baseScheme.surface;
        final cardColor =
            themeController.componentColor('card') ??
            baseScheme.surfaceContainerHighest;
        final textColor =
            themeController.componentColor('text') ?? baseScheme.onSurface;
        final buttonColor =
            themeController.componentColor('button') ?? baseScheme.primary;
        final iconColor =
            themeController.componentColor('icon') ?? baseScheme.primary;
        final fabColor =
            themeController.componentColor('fab') ?? baseScheme.primary;
        final progressColor =
            themeController.componentColor('progress') ?? baseScheme.primary;

        final buttonForeground = _foregroundFor(buttonColor);
        final fabForeground = _foregroundFor(fabColor);

        final customisedScheme = baseScheme.copyWith(
          surface: backgroundColor,
          onSurface: textColor,
          primary: iconColor,
          secondary: iconColor,
          tertiary: iconColor,
          primaryContainer: cardColor,
          secondaryContainer: cardColor,
          surfaceContainerHighest: cardColor,
          onPrimary: _foregroundFor(iconColor),
          onSecondary: _foregroundFor(iconColor),
          onPrimaryContainer: _foregroundFor(cardColor),
          onSecondaryContainer: _foregroundFor(cardColor),
          onSurfaceVariant: textColor.withValues(alpha: 0.78),
        );

        final customisedTheme = baseTheme.copyWith(
          colorScheme: customisedScheme,
          textTheme: baseTheme.textTheme.apply(
            bodyColor: textColor,
            displayColor: textColor,
          ),
          iconTheme: baseTheme.iconTheme.copyWith(color: iconColor),
          progressIndicatorTheme: ProgressIndicatorThemeData(
            color: progressColor,
            linearTrackColor: cardColor,
            circularTrackColor: cardColor,
          ),
          elevatedButtonTheme: ElevatedButtonThemeData(
            style: ElevatedButton.styleFrom(
              backgroundColor: buttonColor,
              foregroundColor: buttonForeground,
            ),
          ),
          filledButtonTheme: FilledButtonThemeData(
            style: FilledButton.styleFrom(
              backgroundColor: buttonColor,
              foregroundColor: buttonForeground,
            ),
          ),
          textButtonTheme: TextButtonThemeData(
            style: TextButton.styleFrom(foregroundColor: buttonColor),
          ),
          outlinedButtonTheme: OutlinedButtonThemeData(
            style: OutlinedButton.styleFrom(
              foregroundColor: buttonColor,
              side: BorderSide(color: buttonColor),
            ),
          ),
        );

        return Theme(
          data: customisedTheme,
          child: Builder(
            builder: (context) {
              final provider = context.watch<TodoProvider>();
              final width = MediaQuery.of(context).size.width;
              final columns = taskColumns(width);
              final gap = contentGap(width);

              if (provider.isLoading) {
                return Scaffold(
                  backgroundColor: backgroundColor,
                  body: Center(
                    child: CircularProgressIndicator(color: progressColor),
                  ),
                );
              }

              return Scaffold(
                backgroundColor: backgroundColor,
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
                        if (!_isReordering) ...[
                          _searchRow(width),
                          const SizedBox(height: 10),
                        ],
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
                      gradient: LinearGradient(
                        colors: [
                          fabColor,
                          Color.lerp(fabColor, Colors.black, 0.12)!,
                          fabColor,
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: fabColor.withValues(alpha: 0.35),
                          blurRadius: 20,
                          spreadRadius: 1,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: FloatingActionButton(
                      onPressed: () => openTask(),
                      elevation: 0,
                      highlightElevation: 0,
                      backgroundColor: Colors.transparent,
                      foregroundColor: fabForeground,
                      shape: const CircleBorder(),
                      child: const Icon(
                        Icons.add_rounded,
                        size: 32,
                        weight: 700,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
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

  double _contrastRatio(Color foreground, Color background) {
    final foregroundLuminance = foreground.computeLuminance();
    final backgroundLuminance = background.computeLuminance();

    final lighter = math.max(foregroundLuminance, backgroundLuminance);

    final darker = math.min(foregroundLuminance, backgroundLuminance);

    return (lighter + 0.05) / (darker + 0.05);
  }

  Color _bestContrastColor(List<Color> backgrounds) {
    const darkText = Color(0xFF17120D);
    const lightText = Color(0xFFFFFFFF);

    final darkContrast = backgrounds
        .map((color) => _contrastRatio(darkText, color))
        .reduce(math.min);

    final lightContrast = backgrounds
        .map((color) => _contrastRatio(lightText, color))
        .reduce(math.min);

    return darkContrast >= lightContrast ? darkText : lightText;
  }

  Widget _welcomeBanner(double width) {
    final isMobile = width < 500;
    final scheme = Theme.of(context).colorScheme;

    final bannerColors = [
      scheme.primaryContainer,
      scheme.surfaceContainerHighest,
      scheme.surface,
    ];

    // Select readable text based on the actual banner background.
    final bannerTextColor =
        AppThemeController.instance.componentColor('text') ??
        _bestContrastColor(bannerColors);

    // Independently calculate the icon's foreground contrast.
    final iconColors = [scheme.primary, scheme.secondary];

    final iconForeground = _bestContrastColor(iconColors);

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: isMobile ? 16 : 22,
        vertical: isMobile ? 15 : 19,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: bannerColors,
        ),
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: scheme.primary.withValues(alpha: 0.38)),
        boxShadow: [
          BoxShadow(
            color: scheme.primary.withValues(alpha: 0.12),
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
                    color: bannerTextColor,
                    fontSize: isMobile ? 12 : 14,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.1,
                  ),
                ),

                const SizedBox(height: 5),

                Text(
                  'Welcome, $_userName!',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: bannerTextColor,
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
                    color: bannerTextColor.withValues(alpha: 0.78),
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
              gradient: LinearGradient(
                colors: iconColors,
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              boxShadow: [
                BoxShadow(
                  color: scheme.primary.withValues(alpha: 0.25),
                  blurRadius: 15,
                  offset: const Offset(0, 4),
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
              color: iconForeground,
              size: isMobile ? 25 : 31,
            ),
          ),
        ],
      ),
    );
  }

  Widget _accountAvatar() {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      width: 34,
      height: 34,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [scheme.primary, scheme.secondary, scheme.tertiary],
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
                color: scheme.surfaceContainerHighest,
                alignment: Alignment.center,
                child: _gradientIcon(Icons.account_circle_outlined, size: 25),
              ),
      ),
    );
  }

  Widget _header(double width) {
    final isMobile = width < 500;
    final scheme = Theme.of(context).colorScheme;
    final appBarColor =
        AppThemeController.instance.componentColor('appBar') ?? scheme.surface;

    final navigationActions = Row(
      mainAxisAlignment: isMobile
          ? MainAxisAlignment.spaceEvenly
          : MainAxisAlignment.start,
      mainAxisSize: isMobile ? MainAxisSize.max : MainAxisSize.min,
      children: [
        _headerAction(
          _isReordering ? Icons.check_rounded : Icons.swap_vert_rounded,
          _isReordering ? 'Done' : 'Reorder tasks',
          _toggleReorderMode,
          showLabel: isMobile,
        ),
        if (!_isReordering)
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
        color: scheme.surfaceContainerHighest,
        icon: _accountAvatar(),
        onSelected: (value) {
          if (value == 'profile') {
            openProfile();
          } else if (value == 'settings') {
            openSettings();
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
              style: TextStyle(
                color: scheme.onSurface,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const PopupMenuDivider(),
          PopupMenuItem<String>(
            value: 'profile',
            child: Row(
              children: [
                Icon(Icons.person_outline_rounded, color: scheme.primary),
                const SizedBox(width: 10),
                Text('My Profile', style: TextStyle(color: scheme.onSurface)),
              ],
            ),
          ),
          PopupMenuItem<String>(
            value: 'settings',
            child: Row(
              children: [
                Icon(Icons.settings_outlined, color: scheme.primary),
                const SizedBox(width: 10),
                Text('Settings', style: TextStyle(color: scheme.onSurface)),
              ],
            ),
          ),
          PopupMenuItem<String>(
            value: 'api_tasks',
            child: Row(
              children: [
                Icon(Icons.cloud_download_outlined, color: scheme.primary),
                const SizedBox(width: 10),
                Text('API Tasks', style: TextStyle(color: scheme.onSurface)),
              ],
            ),
          ),
          PopupMenuItem<String>(
            value: 'sign_out',
            child: Row(
              children: [
                const Icon(Icons.logout, color: Colors.redAccent),
                const SizedBox(width: 10),
                Text('Sign Out', style: TextStyle(color: Colors.redAccent)),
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
            gradient: LinearGradient(
              colors: [scheme.primary, scheme.secondary],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(11),
            boxShadow: [
              BoxShadow(
                color: scheme.primary.withValues(alpha: 0.30),
                blurRadius: 10,
              ),
            ],
          ),
          child: Icon(
            Icons.check_rounded,
            color: scheme.onPrimary,
            size: isMobile ? 25 : 30,
            weight: 3.5,
          ),
        ),
        const SizedBox(width: 10),
        Flexible(
          child: ShaderMask(
            blendMode: BlendMode.srcIn,
            shaderCallback: (bounds) => LinearGradient(
              colors: [scheme.primary, scheme.secondary, scheme.tertiary],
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
        color: appBarColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: scheme.primary.withValues(alpha: 0.35),
          width: 0.8,
        ),
        boxShadow: [
          BoxShadow(
            color: scheme.primary.withValues(alpha: 0.08),
            blurRadius: 14,
            offset: const Offset(0, 4),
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
    final scheme = Theme.of(context).colorScheme;

    // Use the accent when it is readable; otherwise use the main text color.
    final labelColor = _contrastRatio(scheme.primary, scheme.surface) >= 4.5
        ? scheme.primary
        : scheme.onSurface;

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
              style: TextStyle(
                color: labelColor,
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
        ],
      ),
    );
  }

  Widget _statTile(String label, String value, IconData icon) {
    final scheme = Theme.of(context).colorScheme;

    return HoverLift(
      lift: 5,
      scale: 1.025,
      glowBlur: 14,
      glowSpread: 1,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [scheme.primary, scheme.secondary, scheme.tertiary],
          ),
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: scheme.primaryContainer, width: 0.8),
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
                    color: scheme.onPrimary.withValues(alpha: 0.13),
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
                      Icon(icon, size: 14, color: scheme.onPrimary),
                      const SizedBox(height: 1),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          value,
                          maxLines: 1,
                          style: TextStyle(
                            color: scheme.onPrimary,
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
                          style: TextStyle(
                            color: scheme.onPrimary.withValues(alpha: 0.9),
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
    final scheme = Theme.of(context).colorScheme;

    final searchGradient = LinearGradient(
      colors: [scheme.primary, scheme.secondary, scheme.tertiary],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    );

    return Container(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: scheme.primary.withValues(alpha: 0.35),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: scheme.primary.withValues(alpha: 0.08),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: TextField(
        controller: search,
        style: TextStyle(
          color: scheme.onSurface,
          fontSize: isMobile ? 13 : 14,
          fontWeight: FontWeight.w500,
        ),
        cursorColor: scheme.primary,
        decoration: InputDecoration(
          hintText: 'Search your tasks...',
          hintStyle: TextStyle(
            color: scheme.onSurfaceVariant,
            fontSize: isMobile ? 12 : 13,
          ),
          prefixIcon: Padding(
            padding: const EdgeInsets.all(12),
            child: ShaderMask(
              blendMode: BlendMode.srcIn,
              shaderCallback: (bounds) => searchGradient.createShader(bounds),
              child: Icon(
                Icons.search_rounded,
                color: scheme.primary,
                size: 23,
              ),
            ),
          ),
          suffixIcon: search.text.isNotEmpty
              ? IconButton(
                  tooltip: 'Clear Search',
                  onPressed: () {
                    search.clear();
                    setState(() {});
                  },
                  icon: Icon(
                    Icons.close_rounded,
                    color: scheme.primary,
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
    final scheme = Theme.of(context).colorScheme;
    final progressColor =
        AppThemeController.instance.componentColor('progress') ??
        scheme.primary;

    final themeGradient = LinearGradient(
      colors: [progressColor, progressColor, progressColor],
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
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: scheme.primary.withValues(alpha: 0.35),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: scheme.primary.withValues(alpha: 0.10),
            blurRadius: 16,
            offset: const Offset(0, 4),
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
                  gradient: themeGradient,
                  borderRadius: BorderRadius.circular(9),
                  boxShadow: [
                    BoxShadow(
                      color: scheme.primary.withValues(alpha: 0.25),
                      blurRadius: 9,
                    ),
                  ],
                ),
                child: Icon(
                  Icons.bolt_rounded,
                  color: scheme.onPrimary,
                  size: 21,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ShaderMask(
                  blendMode: BlendMode.srcIn,
                  shaderCallback: (bounds) =>
                      themeGradient.createShader(bounds),
                  child: Text(
                    'PROGRESS',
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
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: isMobile ? 100 : 115,
            width: isMobile ? 200 : 220,
            child: _FluidSpeedometer(
              progress: percentage,
              primary: progressColor,
              secondary: progressColor,
              tertiary: progressColor,
              trackColor: scheme.surfaceContainerHighest,
              tickColor: scheme.onSurfaceVariant,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.only(top: 30),
                  child: ShaderMask(
                    blendMode: BlendMode.srcIn,
                    shaderCallback: (bounds) =>
                        themeGradient.createShader(bounds),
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
          Text(
            'TASKS COMPLETED',
            style: TextStyle(
              color: progressColor,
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
              backgroundColor: scheme.surfaceContainerHighest,
              valueColor: AlwaysStoppedAnimation<Color>(progressColor),
            ),
          ),
        ],
      ),
    );
  }

  Widget _draggedTaskDecoration(
    Widget child,
    int index,
    Animation<double> animation,
  ) {
    final scheme = Theme.of(context).colorScheme;

    final liftAnimation = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
    );

    return AnimatedBuilder(
      animation: liftAnimation,
      builder: (context, _) {
        final value = liftAnimation.value;

        final scale = 1.0 + (0.055 * value);
        final blur = 12.0 * value;

        return Transform.scale(
          scale: scale,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
              child: Container(
                decoration: BoxDecoration(
                  color: scheme.surface.withValues(
                    alpha: 0.10 + (0.10 * value),
                  ),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: scheme.primary.withValues(
                      alpha: 0.35 + (0.50 * value),
                    ),
                    width: 1 + value,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: scheme.primary.withValues(
                        alpha: 0.18 + (0.30 * value),
                      ),
                      blurRadius: 18 + (26 * value),
                      spreadRadius: 1 + (2 * value),
                      offset: Offset(0, 7 + (5 * value)),
                    ),
                    BoxShadow(
                      color: scheme.shadow.withValues(alpha: 0.16),
                      blurRadius: 24,
                      offset: const Offset(0, 12),
                    ),
                  ],
                ),
                child: Opacity(opacity: 1 - (0.07 * value), child: child),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _tasks(double width, int columns, double gap) {
    final tasks = filtered;
    final nearestUpcomingTodo = _nearestUpcomingTodo;
    final scheme = Theme.of(context).colorScheme;
    final provider = context.read<TodoProvider>();

    if (tasks.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(30),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: scheme.primary.withValues(alpha: 0.35)),
        ),
        child: Column(
          children: [
            Icon(Icons.task_alt, size: 45, color: scheme.primary),
            const SizedBox(height: 8),
            Text(
              'No Tasks Found',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: scheme.onSurface,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Try changing your filters or adding a new task.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
            ),
          ],
        ),
      );
    }

    GridView buildTaskGrid() {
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
            showReorderHandle:
                _isReordering &&
                sortType == SortType.manual &&
                filter == Filter.all &&
                categoryFilter == null &&
                query.isEmpty,
            isUpcoming:
                nearestUpcomingTodo != null &&
                todo.id == nearestUpcomingTodo.id,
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

    // Reordering the complete unfiltered collection avoids changing the
    // relative order of hidden tasks when a filtered subset is dragged.
    final canReorder =
        _isReordering &&
        sortType == SortType.manual &&
        filter == Filter.all &&
        categoryFilter == null &&
        query.isEmpty;

    if (!canReorder) return buildTaskGrid();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            color: scheme.primaryContainer.withValues(alpha: 0.55),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: scheme.primary.withValues(alpha: 0.22)),
          ),
          child: Row(
            children: [
              Icon(
                Icons.drag_indicator_rounded,
                size: 19,
                color: scheme.primary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Long-press any task card, lift it and move it into your preferred order.',
                  style: TextStyle(
                    color: scheme.onSurface,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Icon(Icons.swap_vert_rounded, size: 18, color: scheme.primary),
            ],
          ),
        ),
        AnimatedReorderable.grid(
          keyGetter: (index) => ValueKey(tasks[index].id),
          motion: const MotionOptions(
            duration: Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
          ),
          reorder: ReorderOptions(
            decoration: ItemDecoration(decorator: _draggedTaskDecoration),

            onReorder: (moves) {
              final previousTasks = List<Todo>.of(provider.todos)
                ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
              final previousOrder = previousTasks
                  .map((todo) => todo.id)
                  .toList();
              final reorderedTasks = List<Todo>.of(tasks);

              moves.apply(reorderedTasks);

              provider.reorderTodos(
                reorderedTasks.map((todo) => todo.id).toList(),
              );

              ScaffoldMessenger.of(context).hideCurrentSnackBar();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: const Text('Task order updated'),
                  duration: const Duration(seconds: 5),
                  action: SnackBarAction(
                    label: 'UNDO',
                    onPressed: () => provider.reorderTodos(previousOrder),
                  ),
                ),
              );
            },
          ),
          gridView: buildTaskGrid(),
        ),
      ],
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
        final scheme = Theme.of(sheet).colorScheme;

        final columns = width < 500
            ? 2
            : width < 900
            ? 3
            : 4;

        return ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
          child: Container(
            height: height * 0.85,
            decoration: BoxDecoration(
              color: scheme.surface,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(26),
              ),
              border: Border.all(color: scheme.primary.withValues(alpha: 0.30)),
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
                        color: Theme.of(sheet).colorScheme.onSurfaceVariant
                            .withValues(alpha: 0.35),
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    const SizedBox(height: 16),
                    sectionTitle('Filter', context: sheet),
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
                          context: sheet,
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 14),
                    sectionTitle('Sort', context: sheet),
                    GridView.count(
                      crossAxisCount: columns,
                      crossAxisSpacing: 8,
                      mainAxisSpacing: 8,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      children: SortType.values.map((value) {
                        return optionCard(
                          _sortName(value),
                          Icons.sort,
                          sortType == value,
                          () {
                            setState(() {
                              sortType = value;
                            });
                            Navigator.pop(sheet);
                          },
                          context: sheet,
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 14),
                    sectionTitle('Category', context: sheet),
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
                          context: sheet,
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
                            context: sheet,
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

  void openSettings() {
    final todoProvider = context.read<TodoProvider>();

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider.value(
          value: todoProvider,
          child: const SettingsScreen(),
        ),
      ),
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
    final scheme = Theme.of(context).colorScheme;

    final background = scheme.surfaceContainerHighest;
    final primary = scheme.primary;
    final foreground = scheme.onSurface;
    final mutedForeground = scheme.onSurfaceVariant;

    final celebrationColors = [
      scheme.primary,
      scheme.secondary,
      scheme.tertiary,
      scheme.onSurface,
      scheme.onPrimary,
      scheme.onSecondary,
    ];

    return IgnorePointer(
      child: Material(
        color: Colors.transparent,
        child: Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: _ConfettiPainter(
                  _controller,
                  colors: celebrationColors,
                ),
              ),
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
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color.lerp(background, primary, 0.16)!,
                        background,
                        scheme.surface,
                      ],
                    ),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: primary.withValues(alpha: 0.75),
                      width: 1.3,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: primary.withValues(alpha: 0.28),
                        blurRadius: 30,
                        spreadRadius: 3,
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.celebration_rounded, color: primary, size: 43),
                      const SizedBox(height: 10),
                      Text(
                        'Task Completed!',
                        style: TextStyle(
                          color: foreground,
                          fontSize: 19,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        'Another goal achieved.',
                        style: TextStyle(color: mutedForeground, fontSize: 12),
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
  final List<Color> colors;

  _ConfettiPainter(this.animation, {required this.colors})
    : super(repaint: animation);

  @override
  void paint(Canvas canvas, Size size) {
    if (colors.isEmpty) return;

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

      final particlePaint = Paint()
        ..color = colors[i % colors.length].withValues(alpha: opacity);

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
        particlePaint,
      );

      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter oldDelegate) {
    if (oldDelegate.animation != animation) return true;
    if (oldDelegate.colors.length != colors.length) return true;

    for (int i = 0; i < colors.length; i++) {
      if (oldDelegate.colors[i] != colors[i]) return true;
    }

    return false;
  }
}

class _FluidSpeedometer extends StatefulWidget {
  final double progress;
  final Color primary;
  final Color secondary;
  final Color tertiary;
  final Color trackColor;
  final Color tickColor;
  final Widget child;

  const _FluidSpeedometer({
    required this.progress,
    required this.primary,
    required this.secondary,
    required this.tertiary,
    required this.trackColor,
    required this.tickColor,
    required this.child,
  });

  @override
  State<_FluidSpeedometer> createState() => _FluidSpeedometerState();
}

class _FluidSpeedometerState extends State<_FluidSpeedometer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();

    // 1.5 seconds forward + 1.5 seconds reverse = one complete
    // animation cycle every 3 seconds.
    // The controller belongs to this widget, so dashboard rebuilds do not
    // restart the fluid animation.
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        final wave = Curves.easeInOutSine.transform(_controller.value);
        final animatedProgress =
            (widget.progress.clamp(0.0, 1.0).toDouble() * wave);

        return CustomPaint(
          painter: _SpeedometerPainter(
            progress: animatedProgress,
            primary: widget.primary,
            secondary: widget.secondary,
            tertiary: widget.tertiary,
            trackColor: widget.trackColor,
            tickColor: widget.tickColor,
          ),
          child: child,
        );
      },
    );
  }
}

class _SpeedometerPainter extends CustomPainter {
  final double progress;

  final Color primary;
  final Color secondary;
  final Color tertiary;
  final Color trackColor;
  final Color tickColor;

  const _SpeedometerPainter({
    required this.progress,
    required this.primary,
    required this.secondary,
    required this.tertiary,
    required this.trackColor,
    required this.tickColor,
  });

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
      ..color = trackColor;

    final progressPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round
      ..shader = LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: [primary, secondary, tertiary],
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
        ..color = tickColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = isMajorTick ? 2.8 : 1.6
        ..strokeCap = StrokeCap.round;

      canvas.drawLine(innerPoint, outerPoint, tickPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _SpeedometerPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.primary != primary ||
        oldDelegate.secondary != secondary ||
        oldDelegate.tertiary != tertiary ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.tickColor != tickColor;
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

  Widget infoCard(BuildContext context, String title, String value) {
    final scheme = Theme.of(context).colorScheme;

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
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [scheme.surfaceContainerHighest, scheme.surface],
        ),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: scheme.primary.withValues(alpha: 0.28)),
        boxShadow: [
          BoxShadow(
            color: scheme.shadow.withValues(alpha: 0.15),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: scheme.primary, size: 21),
          const SizedBox(height: 9),
          Text(
            title.toUpperCase(),
            textAlign: TextAlign.center,
            style: TextStyle(
              color: scheme.onSurfaceVariant,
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
            style: TextStyle(
              color: scheme.onSurface,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget sectionTitle(BuildContext context, String title, IconData icon) {
    final scheme = Theme.of(context).colorScheme;

    return Row(
      children: [
        Icon(icon, color: scheme.primary, size: 17),
        const SizedBox(width: 9),
        Text(
          title,
          style: TextStyle(
            color: scheme.onSurface,
            fontSize: 11,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Container(
            height: 1,
            color: scheme.primary.withValues(alpha: 0.25),
          ),
        ),
      ],
    );
  }

  Widget actionButton({
    required BuildContext context,
    required String label,
    required IconData icon,
    required VoidCallback onPressed,
    required List<Color> colors,
  }) {
    return Expanded(
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: colors,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: colors.first.withValues(alpha: 0.25),
              blurRadius: 12,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: ElevatedButton.icon(
          onPressed: onPressed,
          icon: Icon(icon, size: 17),
          label: Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            foregroundColor: Colors.white,
            shadowColor: Colors.transparent,
            padding: const EdgeInsets.symmetric(vertical: 15),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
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
    final scheme = Theme.of(context).colorScheme;

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
      child: Container(
        height: height * 0.88,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              scheme.surface,
              scheme.surfaceContainerHighest,
              scheme.surface,
            ],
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
                          color: scheme.primary.withValues(alpha: 0.4),
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'TASK DETAILS',
                            style: TextStyle(
                              color: scheme.primary,
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 2,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(context),
                          tooltip: 'Close',
                          icon: Icon(
                            Icons.close_rounded,
                            color: scheme.onSurfaceVariant,
                            size: 20,
                          ),
                          style: IconButton.styleFrom(
                            backgroundColor: scheme.surfaceContainerHighest,
                            side: BorderSide(
                              color: scheme.primary.withValues(alpha: 0.25),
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
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            scheme.primaryContainer,
                            scheme.surfaceContainerHighest,
                            scheme.surface,
                          ],
                        ),
                        borderRadius: BorderRadius.circular(19),
                        border: Border.all(
                          color: scheme.primary.withValues(alpha: 0.35),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: scheme.primary.withValues(alpha: 0.10),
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
                              gradient: LinearGradient(
                                colors: [scheme.primary, scheme.secondary],
                              ),
                              borderRadius: BorderRadius.circular(5),
                            ),
                          ),
                          const SizedBox(height: 15),
                          Text(
                            todo.title,
                            style: TextStyle(
                              fontSize: width < 500 ? 23 : 30,
                              fontWeight: FontWeight.w900,
                              color: scheme.onSurface,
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
                                  : scheme.primary.withValues(alpha: 0.13),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: todo.done
                                    ? Colors.green.withValues(alpha: 0.45)
                                    : scheme.primary.withValues(alpha: 0.4),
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
                                      ? Colors.green
                                      : scheme.primary,
                                ),
                                const SizedBox(width: 7),
                                Text(
                                  status.toUpperCase(),
                                  style: TextStyle(
                                    color: todo.done
                                        ? Colors.green
                                        : scheme.primary,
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

                    sectionTitle(context, 'OVERVIEW', Icons.dashboard_outlined),
                    const SizedBox(height: 13),

                    GridView.count(
                      crossAxisCount: columns,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                      childAspectRatio: width < 500 ? 1.45 : 1.75,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      children: [
                        infoCard(context, 'Status', status),
                        infoCard(context, 'Priority', priority),
                        infoCard(context, 'Category', category),
                        infoCard(context, 'Repeat', repeat),
                        infoCard(context, 'Important', important),
                        infoCard(context, 'Pinned', pinned),
                      ],
                    ),

                    if (description.isNotEmpty) ...[
                      const SizedBox(height: 25),
                      sectionTitle(context, 'DESCRIPTION', Icons.notes_rounded),
                      const SizedBox(height: 13),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(17),
                        decoration: BoxDecoration(
                          color: scheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(15),
                          border: Border.all(
                            color: scheme.primary.withValues(alpha: 0.25),
                          ),
                        ),
                        child: Text(
                          description,
                          style: TextStyle(
                            color: scheme.onSurface,
                            fontSize: 13,
                            height: 1.7,
                          ),
                        ),
                      ),
                    ],

                    if (completionDate != null) ...[
                      const SizedBox(height: 23),
                      sectionTitle(
                        context,
                        'COMPLETION INFORMATION',
                        Icons.event_available_outlined,
                      ),
                      const SizedBox(height: 13),
                      infoCard(context, 'Completion Date', completionDate!),
                    ],

                    const SizedBox(height: 28),

                    sectionTitle(context, 'ACTIONS', Icons.bolt_rounded),
                    const SizedBox(height: 15),

                    Row(
                      children: [
                        actionButton(
                          context: context,
                          label: 'Edit Task',
                          icon: Icons.edit_rounded,
                          onPressed: onEdit,
                          colors: [scheme.primary, scheme.secondary],
                        ),
                        const SizedBox(width: 12),
                        actionButton(
                          context: context,
                          label: 'Delete Task',
                          icon: Icons.delete_outline_rounded,
                          onPressed: onDelete,
                          colors: const [Color(0xFFD97757), Color(0xFF9E3826)],
                        ),
                      ],
                    ),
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
