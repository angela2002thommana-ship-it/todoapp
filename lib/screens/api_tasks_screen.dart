import 'package:flutter/material.dart';

import 'dart:math' as math;

import '../models/todo.dart';
import '../services/api_service.dart';

enum ApiTaskFilter {
  all,
  pending,
  completed,
  important,
  pinned,
  high,
  medium,
  low,
}

enum ApiTaskSort { newest, alphabetical, priority }

class ApiTasksScreen extends StatefulWidget {
  const ApiTasksScreen({super.key});

  @override
  State<ApiTasksScreen> createState() => _ApiTasksScreenState();
}

class _ApiTasksScreenState extends State<ApiTasksScreen> {
  final ApiService apiService = ApiService();

  List<Todo> todos = [];

  bool isLoading = true;
  bool isCreating = false;
  bool isUpdating = false;
  bool isDeleting = false;

  String? errorMessage;

  ApiTaskFilter selectedFilter = ApiTaskFilter.all;
  ApiTaskSort selectedSort = ApiTaskSort.newest;

  bool get isBusy => isCreating || isUpdating || isDeleting;

  List<Todo> get filteredTodos {
    final result = todos.where((todo) {
      switch (selectedFilter) {
        case ApiTaskFilter.all:
          return true;
        case ApiTaskFilter.pending:
          return !todo.done;
        case ApiTaskFilter.completed:
          return todo.done;
        case ApiTaskFilter.important:
          return todo.important;
        case ApiTaskFilter.pinned:
          return todo.pinned;
        case ApiTaskFilter.high:
          return todo.priority == Priority.high;
        case ApiTaskFilter.medium:
          return todo.priority == Priority.medium;
        case ApiTaskFilter.low:
          return todo.priority == Priority.low;
      }
    }).toList();

    switch (selectedSort) {
      case ApiTaskSort.newest:
        result.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        break;
      case ApiTaskSort.alphabetical:
        result.sort(
          (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
        );
        break;
      case ApiTaskSort.priority:
        result.sort((a, b) => b.priority.index.compareTo(a.priority.index));
        break;
    }

    return result;
  }

  String filterLabel(ApiTaskFilter filter) {
    switch (filter) {
      case ApiTaskFilter.all:
        return 'All';
      case ApiTaskFilter.pending:
        return 'Pending';
      case ApiTaskFilter.completed:
        return 'Completed';
      case ApiTaskFilter.important:
        return 'Important';
      case ApiTaskFilter.pinned:
        return 'Pinned';
      case ApiTaskFilter.high:
        return 'High';
      case ApiTaskFilter.medium:
        return 'Medium';
      case ApiTaskFilter.low:
        return 'Low';
    }
  }

  String sortLabel(ApiTaskSort sort) {
    switch (sort) {
      case ApiTaskSort.newest:
        return 'Newest';
      case ApiTaskSort.alphabetical:
        return 'Alphabetical';
      case ApiTaskSort.priority:
        return 'Priority';
    }
  }

  @override
  void initState() {
    super.initState();
    fetchTodos();
  }

  Future<bool> fetchTodos({bool showLoader = true}) async {
    if (!mounted) return false;

    setState(() {
      if (showLoader) isLoading = true;
      errorMessage = null;
    });

    try {
      final result = await apiService.fetchTodos();

      if (!mounted) return false;

      setState(() {
        todos = result;
        isLoading = false;
        errorMessage = null;
      });

      return true;
    } catch (error) {
      if (!mounted) return false;

      setState(() {
        errorMessage = error.toString();
        isLoading = false;
      });

      return false;
    }
  }

  void showMessage(String message, {bool error = false, bool warning = false}) {
    final scheme = Theme.of(context).colorScheme;

    final backgroundColor = error
        ? scheme.error
        : warning
        ? scheme.tertiary
        : scheme.surfaceContainerHighest;

    final foregroundColor = error
        ? scheme.onError
        : warning
        ? scheme.onTertiary
        : scheme.onSurface;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: TextStyle(color: foregroundColor, fontWeight: FontWeight.w600),
        ),
        backgroundColor: backgroundColor,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> createTodo() async {
    if (isBusy) return;

    final newTodo = await showDialog<Todo>(
      context: context,
      builder: (_) => const _TodoEditorDialog(),
    );

    if (!mounted || newTodo == null) return;

    setState(() => isCreating = true);

    try {
      await apiService.createTodo(newTodo);

      if (!mounted) return;

      final refreshed = await fetchTodos(showLoader: false);

      if (!mounted) return;

      if (!refreshed) {
        showMessage(
          'Task created, but refreshing failed: $errorMessage',
          warning: true,
        );
        return;
      }

      showMessage('Task created successfully!');
    } catch (error) {
      if (!mounted) return;
      showMessage('Failed to create task: $error', error: true);
    } finally {
      if (mounted) setState(() => isCreating = false);
    }
  }

  Future<void> editTodo(Todo todo) async {
    if (isBusy) return;

    final updatedTodo = await showDialog<Todo>(
      context: context,
      builder: (_) => _TodoEditorDialog(todo: todo),
    );

    if (!mounted || updatedTodo == null) return;

    setState(() => isUpdating = true);

    try {
      await apiService.updateTodo(updatedTodo);

      if (!mounted) return;

      final refreshed = await fetchTodos(showLoader: false);

      if (!mounted) return;

      if (!refreshed) {
        showMessage(
          'Task updated, but refreshing failed: $errorMessage',
          warning: true,
        );
        return;
      }

      showMessage('Task updated successfully!');
    } catch (error) {
      if (!mounted) return;
      showMessage('Failed to update task: $error', error: true);
    } finally {
      if (mounted) setState(() => isUpdating = false);
    }
  }

  Future<void> deleteTodo(Todo todo) async {
    if (isBusy) return;

    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final scheme = Theme.of(dialogContext).colorScheme;

        return AlertDialog(
          backgroundColor: scheme.surfaceContainerHighest,
          surfaceTintColor: Colors.transparent,
          title: Text(
            'Delete Task?',
            style: TextStyle(
              color: scheme.onSurface,
              fontWeight: FontWeight.w800,
            ),
          ),
          content: Text(
            'Are you sure you want to delete "${todo.title}"?\n\n'
            'This action cannot be undone.',
            style: TextStyle(color: scheme.onSurfaceVariant),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(
                'Cancel',
                style: TextStyle(color: scheme.onSurfaceVariant),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: scheme.error,
                foregroundColor: scheme.onError,
              ),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (!mounted || shouldDelete != true) return;

    setState(() => isDeleting = true);

    try {
      await apiService.deleteTodo(todo.id);

      if (!mounted) return;

      final refreshed = await fetchTodos(showLoader: false);

      if (!mounted) return;

      if (!refreshed) {
        showMessage(
          'Task deleted, but refreshing failed: $errorMessage',
          warning: true,
        );
        return;
      }

      showMessage('Task deleted successfully!');
    } catch (error) {
      if (!mounted) return;
      showMessage('Failed to delete task: $error', error: true);
    } finally {
      if (mounted) setState(() => isDeleting = false);
    }
  }

  Future<void> toggleTodoStatus(Todo todo, bool newValue) async {
    if (isBusy) return;

    final now = DateTime.now();

    int updatedTrackedSeconds = todo.trackedSeconds;
    DateTime? updatedTimerStartedAt = todo.timerStartedAt;

    DateTime? updatedCompletionDate;

    if (newValue) {
      updatedCompletionDate = now;

      if (updatedTimerStartedAt != null) {
        final elapsed = now.difference(updatedTimerStartedAt).inSeconds;

        if (elapsed > 0) updatedTrackedSeconds += elapsed;

        updatedTimerStartedAt = null;
      }
    } else {
      updatedCompletionDate = null;
    }

    final updatedTodo = todo.copyWith(
      done: newValue,
      actualCompletionDate: updatedCompletionDate,
      trackedSeconds: updatedTrackedSeconds,
      timerStartedAt: updatedTimerStartedAt,
    );

    setState(() => isUpdating = true);

    try {
      await apiService.updateTodo(updatedTodo);

      if (!mounted) return;

      final refreshed = await fetchTodos(showLoader: false);

      if (!mounted) return;

      if (!refreshed) {
        showMessage(
          'Status updated, but refreshing failed: $errorMessage',
          warning: true,
        );
        return;
      }

      showMessage(
        newValue
            ? 'Task completed successfully!'
            : 'Task moved back to pending!',
      );
    } catch (error) {
      if (!mounted) return;
      showMessage('Failed to update task status: $error', error: true);
    } finally {
      if (mounted) setState(() => isUpdating = false);
    }
  }

  Future<void> toggleTodoFlag(Todo todo, {required bool isImportant}) async {
    if (isBusy) return;

    final newValue = isImportant ? !todo.important : !todo.pinned;

    final updatedTodo = isImportant
        ? todo.copyWith(important: newValue)
        : todo.copyWith(pinned: newValue);

    setState(() => isUpdating = true);

    try {
      await apiService.updateTodo(updatedTodo);

      if (!mounted) return;

      final refreshed = await fetchTodos(showLoader: false);

      if (!mounted) return;

      if (!refreshed) {
        showMessage(
          '${isImportant ? 'Importance' : 'Pin'} updated, '
          'but refreshing failed: $errorMessage',
          warning: true,
        );
        return;
      }

      showMessage(
        isImportant
            ? (newValue
                  ? 'Task marked as important!'
                  : 'Task removed from important!')
            : (newValue ? 'Task pinned!' : 'Task unpinned!'),
      );
    } catch (error) {
      if (!mounted) return;
      showMessage(
        'Failed to update ${isImportant ? 'importance' : 'pin'}: $error',
        error: true,
      );
    } finally {
      if (mounted) setState(() => isUpdating = false);
    }
  }

  PreferredSizeWidget _buildHeader() {
    final scheme = Theme.of(context).colorScheme;

    final gradient = LinearGradient(
      colors: [scheme.primary, scheme.secondary, scheme.tertiary],
    );

    return AppBar(
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      titleSpacing: 20,
      title: ShaderMask(
        shaderCallback: (bounds) => gradient.createShader(bounds),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'API TASKS',
              style: TextStyle(
                color: scheme.onSurface,
                fontWeight: FontWeight.w900,
                fontSize: 20,
                letterSpacing: 1.2,
              ),
            ),
            Text(
              'Manage your cloud tasks',
              style: TextStyle(
                color: scheme.onSurfaceVariant,
                fontSize: 11,
                fontWeight: FontWeight.w500,
                letterSpacing: 0.3,
              ),
            ),
          ],
        ),
      ),
      actions: [
        if (isBusy)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Center(
              child: SizedBox(
                width: 19,
                height: 19,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: scheme.primary,
                ),
              ),
            ),
          ),
        IconButton(
          onPressed: isLoading || isBusy ? null : () => fetchTodos(),
          icon: Icon(Icons.refresh_rounded, color: scheme.primary),
          tooltip: 'Refresh tasks',
        ),
        const SizedBox(width: 8),
      ],
    );
  }

  Widget _buildOverview(int completedCount, int pendingCount) {
    final scheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'YOUR OVERVIEW',
              style: TextStyle(
                color: scheme.primary,
                fontSize: 12,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.5,
              ),
            ),
            const Spacer(),
            Icon(Icons.cloud_done_rounded, color: scheme.primary, size: 16),
            const SizedBox(width: 5),
            Text(
              'Cloud Connected',
              style: TextStyle(
                color: scheme.onSurfaceVariant,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        _ApiWelcomeCard(
          total: todos.length,
          completed: completedCount,
          pending: pendingCount,
        ),

        const SizedBox(height: 16),

        Row(
          children: [
            Expanded(
              child: _ApiStatCard(
                label: 'TOTAL TASKS',
                count: todos.length,
                icon: Icons.checklist_rounded,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _ApiStatCard(
                label: 'COMPLETED',
                count: completedCount,
                icon: Icons.check_circle_rounded,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _ApiStatCard(
                label: 'PENDING',
                count: pendingCount,
                icon: Icons.pending_actions_rounded,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildTaskControls(List<Todo> visibleTodos) {
    final scheme = Theme.of(context).colorScheme;

    final gradient = LinearGradient(
      colors: [scheme.primary, scheme.secondary, scheme.tertiary],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'MY TASKS',
              style: TextStyle(
                color: scheme.onSurface,
                fontSize: 18,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.8,
              ),
            ),
            const SizedBox(width: 9),

            Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
              decoration: BoxDecoration(
                gradient: gradient,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '${visibleTodos.length}',
                style: TextStyle(
                  color: scheme.onPrimary,
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),

            const Spacer(),

            PopupMenuButton<ApiTaskSort>(
              tooltip: 'Sort tasks',
              initialValue: selectedSort,
              color: scheme.surfaceContainerHighest,
              onSelected: (value) {
                setState(() => selectedSort = value);
              },
              itemBuilder: (context) => ApiTaskSort.values.map((sort) {
                final isSelected = sort == selectedSort;

                return PopupMenuItem<ApiTaskSort>(
                  value: sort,
                  child: Row(
                    children: [
                      Icon(
                        isSelected
                            ? Icons.radio_button_checked
                            : Icons.radio_button_off,
                        size: 17,
                        color: isSelected
                            ? scheme.primary
                            : scheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 9),
                      Text(
                        sortLabel(sort),
                        style: TextStyle(
                          color: isSelected ? scheme.primary : scheme.onSurface,
                          fontWeight: isSelected
                              ? FontWeight.w800
                              : FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: scheme.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: scheme.primary.withValues(alpha: 0.55),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.sort_rounded, size: 17, color: scheme.primary),
                    const SizedBox(width: 5),
                    Text(
                      sortLabel(selectedSort),
                      style: TextStyle(
                        color: scheme.onSurface,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(width: 3),
                    Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 17,
                      color: scheme.onSurfaceVariant,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 14),

        SizedBox(
          height: 39,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: ApiTaskFilter.values.length,
            separatorBuilder: (context, index) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final filter = ApiTaskFilter.values[index];
              final isSelected = selectedFilter == filter;

              return ChoiceChip(
                label: Text(filterLabel(filter)),
                selected: isSelected,
                onSelected: (_) {
                  setState(() => selectedFilter = filter);
                },
                showCheckmark: false,
                backgroundColor: scheme.surface,
                selectedColor: scheme.primary,
                side: BorderSide(
                  color: isSelected ? scheme.secondary : scheme.outlineVariant,
                  width: 1,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                labelStyle: TextStyle(
                  color: isSelected
                      ? scheme.onPrimary
                      : scheme.onSurfaceVariant,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildErrorBanner() {
    if (errorMessage == null) return const SizedBox.shrink();

    final scheme = Theme.of(context).colorScheme;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.errorContainer,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: scheme.error.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          Icon(
            Icons.warning_amber_rounded,
            color: scheme.onErrorContainer,
            size: 19,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'The task action succeeded, but the list could not refresh.',
              style: TextStyle(fontSize: 11, color: scheme.onErrorContainer),
            ),
          ),
          TextButton(
            onPressed: () => fetchTodos(),
            child: Text(
              'Retry',
              style: TextStyle(
                color: scheme.primary,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    final completedCount = todos.where((todo) => todo.done).length;
    final pendingCount = todos.length - completedCount;

    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: _buildHeader(),
      body: isLoading
          ? Center(child: CircularProgressIndicator(color: scheme.primary))
          : RefreshIndicator(
              onRefresh: () => fetchTodos(),
              color: scheme.primary,
              backgroundColor: scheme.surfaceContainerHighest,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
                children: [
                  _buildOverview(completedCount, pendingCount),
                  const SizedBox(height: 24),
                  _buildErrorBanner(),
                  _buildTaskControls(filteredTodos),
                  const SizedBox(height: 16),
                  if (filteredTodos.isEmpty)
                    _ApiEmptyState(
                      icon: todos.isEmpty
                          ? Icons.cloud_off_rounded
                          : Icons.search_off_rounded,
                      title: todos.isEmpty
                          ? 'No API Tasks Yet'
                          : 'No Matching Tasks',
                      message: todos.isEmpty
                          ? 'Create your first cloud task to get started.'
                          : 'Try changing your selected filter.',
                      actionLabel: todos.isEmpty
                          ? 'Create Task'
                          : 'Show All Tasks',
                      onAction: todos.isEmpty
                          ? createTodo
                          : () {
                              setState(() {
                                selectedFilter = ApiTaskFilter.all;
                              });
                            },
                    )
                  else
                    ...filteredTodos.map(
                      (todo) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _ApiTaskCard(
                          todo: todo,
                          isBusy: isBusy,
                          onStatusChanged: (value) =>
                              toggleTodoStatus(todo, value),
                          onPin: () => toggleTodoFlag(todo, isImportant: false),
                          onImportant: () =>
                              toggleTodoFlag(todo, isImportant: true),
                          onEdit: () => editTodo(todo),
                          onDelete: () => deleteTodo(todo),
                        ),
                      ),
                    ),
                ],
              ),
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: isBusy ? null : createTodo,
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Task'),
      ),
    );
  }
}

class _ApiWelcomeCard extends StatelessWidget {
  final int total;
  final int completed;
  final int pending;

  const _ApiWelcomeCard({
    required this.total,
    required this.completed,
    required this.pending,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    final double progress = total == 0
        ? 0.0
        : (completed / total).clamp(0.0, 1.0).toDouble();

    final gradient = LinearGradient(
      colors: [scheme.primary, scheme.secondary, scheme.tertiary],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(1.5),
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: scheme.primary.withValues(alpha: 0.15),
            blurRadius: 16,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: scheme.surface,
          borderRadius: BorderRadius.circular(20.5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ShaderMask(
              shaderCallback: (bounds) => gradient.createShader(bounds),
              child: const Text(
                'STAY ON TOP OF YOUR DAY',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  letterSpacing: 1.5,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            const SizedBox(height: 8),
            ShaderMask(
              shaderCallback: (bounds) => gradient.createShader(bounds),
              child: const Text(
                'Your tasks, in one place.',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 21,
                  height: 1.15,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                SizedBox(
                  width: 145,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        height: 88,
                        width: 145,
                        child: CustomPaint(
                          painter: _ApiSpeedometerPainter(
                            progress: progress,
                            primary: scheme.primary,
                            secondary: scheme.secondary,
                            tertiary: scheme.tertiary,
                            trackColor: scheme.surfaceContainerHighest,
                            tickColor: scheme.surface,
                          ),
                          child: Align(
                            alignment: Alignment.bottomCenter,
                            child: ShaderMask(
                              blendMode: BlendMode.srcIn,
                              shaderCallback: (bounds) =>
                                  gradient.createShader(bounds),
                              child: Text(
                                '${(progress * 100).round()}%',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      Text(
                        'OVERALL PROGRESS',
                        style: TextStyle(
                          color: scheme.primary,
                          fontSize: 8,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _WelcomeMetric(
                        label: 'Completed',
                        value: completed,
                        icon: Icons.check_circle_outline_rounded,
                      ),
                      const SizedBox(height: 12),
                      _WelcomeMetric(
                        label: 'Remaining',
                        value: pending,
                        icon: Icons.pending_actions_rounded,
                      ),
                      const SizedBox(height: 12),
                      _WelcomeMetric(
                        label: 'Total tasks',
                        value: total,
                        icon: Icons.layers_rounded,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _WelcomeMetric extends StatelessWidget {
  final String label;
  final int value;
  final IconData icon;

  const _WelcomeMetric({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Row(
      children: [
        Icon(icon, color: scheme.primary, size: 17),
        const SizedBox(width: 7),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: scheme.onSurfaceVariant,
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Text(
          '$value',
          style: TextStyle(
            color: scheme.secondary,
            fontSize: 15,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    );
  }
}

class _ApiSpeedometerPainter extends CustomPainter {
  final double progress;
  final Color primary;
  final Color secondary;
  final Color tertiary;
  final Color trackColor;
  final Color tickColor;

  const _ApiSpeedometerPainter({
    required this.progress,
    required this.primary,
    required this.secondary,
    required this.tertiary,
    required this.trackColor,
    required this.tickColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final value = progress.clamp(0.0, 1.0).toDouble();

    const startAngle = math.pi;
    const sweepAngle = math.pi;

    final diameter = size.width - 20;
    final rect = Rect.fromLTWH(
      (size.width - diameter) / 2,
      2,
      diameter,
      diameter,
    );

    final center = rect.center;
    final radius = diameter / 2;

    final trackPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 9
      ..strokeCap = StrokeCap.round
      ..color = trackColor;

    canvas.drawArc(rect, startAngle, sweepAngle, false, trackPaint);

    if (value > 0) {
      final progressPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 9
        ..strokeCap = StrokeCap.round
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [primary, secondary, tertiary],
        ).createShader(rect);

      canvas.drawArc(
        rect,
        startAngle,
        sweepAngle * value,
        false,
        progressPaint,
      );
    }

    for (int i = 0; i <= 30; i++) {
      final tickProgress = i / 30;

      if (tickProgress > value) continue;

      final angle = startAngle + sweepAngle * tickProgress;
      final isMajor = i % 5 == 0;

      final innerRadius = radius - (isMajor ? 13 : 9);
      final outerRadius = radius - 2;

      final innerPoint = Offset(
        center.dx + math.cos(angle) * innerRadius,
        center.dy + math.sin(angle) * innerRadius,
      );

      final outerPoint = Offset(
        center.dx + math.cos(angle) * outerRadius,
        center.dy + math.sin(angle) * outerRadius,
      );

      final tickPaint = Paint()
        ..color = tickColor
        ..strokeWidth = isMajor ? 2.2 : 1.3
        ..strokeCap = StrokeCap.round;

      canvas.drawLine(innerPoint, outerPoint, tickPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _ApiSpeedometerPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.primary != primary ||
        oldDelegate.secondary != secondary ||
        oldDelegate.tertiary != tertiary ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.tickColor != tickColor;
  }
}

class _ApiStatCard extends StatelessWidget {
  final String label;
  final int count;
  final IconData icon;

  const _ApiStatCard({
    required this.label,
    required this.count,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    final gradient = LinearGradient(
      colors: [scheme.primary, scheme.secondary, scheme.tertiary],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 9),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: scheme.primary.withValues(alpha: 0.35)),
        boxShadow: [
          BoxShadow(
            color: scheme.primary.withValues(alpha: 0.06),
            blurRadius: 12,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ShaderMask(
            shaderCallback: (bounds) => gradient.createShader(bounds),
            child: Icon(icon, color: Colors.white, size: 21),
          ),
          const SizedBox(height: 10),
          ShaderMask(
            shaderCallback: (bounds) => gradient.createShader(bounds),
            child: Text(
              '$count',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 23,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: scheme.onSurfaceVariant,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _ApiTaskCard extends StatelessWidget {
  final Todo todo;
  final bool isBusy;
  final ValueChanged<bool> onStatusChanged;
  final VoidCallback onPin;
  final VoidCallback onImportant;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _ApiTaskCard({
    required this.todo,
    required this.isBusy,
    required this.onStatusChanged,
    required this.onPin,
    required this.onImportant,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    final gradient = LinearGradient(
      colors: [scheme.primary, scheme.secondary, scheme.tertiary],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    );

    final priorityColor = switch (todo.priority) {
      Priority.high => scheme.error,
      Priority.medium => scheme.tertiary,
      Priority.low => scheme.secondary,
      Priority.none => scheme.onSurfaceVariant,
    };

    final cardGradient = todo.done
        ? LinearGradient(
            colors: [scheme.surfaceContainerHighest, scheme.surface],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          )
        : gradient;

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 180),
      opacity: todo.done ? 0.72 : 1,
      child: Container(
        padding: const EdgeInsets.all(1.2),
        decoration: BoxDecoration(
          gradient: cardGradient,
          borderRadius: BorderRadius.circular(17),
          boxShadow: [
            BoxShadow(
              color: scheme.primary.withValues(alpha: 0.08),
              blurRadius: 9,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Container(
          padding: const EdgeInsets.fromLTRB(7, 6, 5, 6),
          decoration: BoxDecoration(
            color: scheme.surface,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 31,
                    height: 34,
                    child: Checkbox(
                      value: todo.done,
                      onChanged: isBusy
                          ? null
                          : (value) {
                              if (value != null) {
                                onStatusChanged(value);
                              }
                            },
                      activeColor: scheme.primary,
                      checkColor: scheme.onPrimary,
                      side: BorderSide(
                        color: scheme.primary.withValues(alpha: 0.8),
                      ),
                      visualDensity: VisualDensity.compact,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 5),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Text(
                                  todo.title,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: todo.done
                                        ? scheme.onSurfaceVariant
                                        : scheme.onSurface,
                                    fontSize: 13,
                                    height: 1.2,
                                    fontWeight: FontWeight.w800,
                                    decoration: todo.done
                                        ? TextDecoration.lineThrough
                                        : TextDecoration.none,
                                    decorationColor: scheme.primary,
                                  ),
                                ),
                              ),
                              if (todo.important) ...[
                                const SizedBox(width: 4),
                                Icon(
                                  Icons.star_rounded,
                                  size: 16,
                                  color: scheme.tertiary,
                                ),
                              ],
                              if (todo.pinned) ...[
                                const SizedBox(width: 3),
                                Icon(
                                  Icons.push_pin_rounded,
                                  size: 15,
                                  color: scheme.secondary,
                                ),
                              ],
                            ],
                          ),
                          if (todo.description.trim().isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              todo.description,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: scheme.onSurfaceVariant,
                                fontSize: 10,
                                height: 1.25,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  PopupMenuButton<String>(
                    enabled: !isBusy,
                    tooltip: 'Task actions',
                    color: scheme.surfaceContainerHighest,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 32,
                      minHeight: 32,
                    ),
                    iconSize: 20,
                    icon: Icon(Icons.more_horiz_rounded, color: scheme.primary),
                    onSelected: (value) {
                      switch (value) {
                        case 'pin':
                          onPin();
                          break;
                        case 'important':
                          onImportant();
                          break;
                        case 'edit':
                          onEdit();
                          break;
                        case 'delete':
                          onDelete();
                          break;
                      }
                    },
                    itemBuilder: (context) => [
                      PopupMenuItem(
                        value: 'pin',
                        child: _ApiMenuItem(
                          icon: todo.pinned
                              ? Icons.push_pin_outlined
                              : Icons.push_pin_rounded,
                          label: todo.pinned ? 'Unpin task' : 'Pin task',
                          color: scheme.primary,
                        ),
                      ),
                      PopupMenuItem(
                        value: 'important',
                        child: _ApiMenuItem(
                          icon: todo.important
                              ? Icons.star_outline_rounded
                              : Icons.star_rounded,
                          label: todo.important
                              ? 'Remove importance'
                              : 'Mark important',
                          color: scheme.tertiary,
                        ),
                      ),
                      const PopupMenuDivider(),
                      PopupMenuItem(
                        value: 'edit',
                        child: _ApiMenuItem(
                          icon: Icons.edit_outlined,
                          label: 'Edit task',
                          color: scheme.onSurface,
                        ),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: _ApiMenuItem(
                          icon: Icons.delete_outline_rounded,
                          label: 'Delete task',
                          color: scheme.error,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.only(left: 35, top: 5),
                child: Wrap(
                  spacing: 5,
                  runSpacing: 5,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _ApiTag(
                      label:
                          todo.category.name[0].toUpperCase() +
                          todo.category.name.substring(1),
                      color: scheme.primary,
                    ),
                    _ApiTag(
                      label: todo.priority.name == 'none'
                          ? 'No priority'
                          : '${todo.priority.name[0].toUpperCase()}'
                                '${todo.priority.name.substring(1)} priority',
                      color: priorityColor,
                    ),
                    if (todo.done)
                      _ApiTag(label: 'Completed', color: scheme.secondary),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ApiTag extends StatelessWidget {
  final String label;
  final Color color;

  const _ApiTag({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _ApiMenuItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color? color;

  const _ApiMenuItem({required this.icon, required this.label, this.color});

  @override
  Widget build(BuildContext context) {
    final itemColor = color ?? Theme.of(context).colorScheme.primary;

    return Row(
      children: [
        Icon(icon, size: 18, color: itemColor),
        const SizedBox(width: 10),
        Text(label, style: TextStyle(color: itemColor, fontSize: 13)),
      ],
    );
  }
}

class _ApiEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  const _ApiEmptyState({
    required this.icon,
    required this.title,
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    final gradient = LinearGradient(
      colors: [scheme.primary, scheme.secondary, scheme.tertiary],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    );

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 82,
              height: 82,
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHighest,
                shape: BoxShape.circle,
                border: Border.all(
                  color: scheme.primary.withValues(alpha: 0.6),
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: scheme.primary.withValues(alpha: 0.12),
                    blurRadius: 20,
                  ),
                ],
              ),
              child: ShaderMask(
                shaderCallback: gradient.createShader,
                child: Icon(icon, size: 37, color: Colors.white),
              ),
            ),
            const SizedBox(height: 19),
            ShaderMask(
              shaderCallback: gradient.createShader,
              child: Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: scheme.onSurfaceVariant,
                fontSize: 12,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 19),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: gradient,
                borderRadius: BorderRadius.circular(12),
              ),
              child: ElevatedButton(
                onPressed: onAction,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  foregroundColor: scheme.onPrimary,
                  shadowColor: Colors.transparent,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  actionLabel,
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TodoEditorDialog extends StatefulWidget {
  final Todo? todo;

  const _TodoEditorDialog({this.todo});

  @override
  State<_TodoEditorDialog> createState() => _TodoEditorDialogState();
}

class _TodoEditorDialogState extends State<_TodoEditorDialog> {
  final formKey = GlobalKey<FormState>();

  late final TextEditingController titleController;
  late final TextEditingController descriptionController;

  late Priority selectedPriority;
  late Category selectedCategory;
  late bool isImportant;
  late bool isPinned;

  bool get isEditing => widget.todo != null;

  @override
  void initState() {
    super.initState();

    titleController = TextEditingController(text: widget.todo?.title ?? '');

    descriptionController = TextEditingController(
      text: widget.todo?.description ?? '',
    );

    selectedPriority = widget.todo?.priority ?? Priority.none;
    selectedCategory = widget.todo?.category ?? Category.other;
    isImportant = widget.todo?.important ?? false;
    isPinned = widget.todo?.pinned ?? false;
  }

  @override
  void dispose() {
    titleController.dispose();
    descriptionController.dispose();
    super.dispose();
  }

  String enumLabel(String value) {
    return value[0].toUpperCase() + value.substring(1);
  }

  InputDecoration dialogInputDecoration({required String label, String? hint}) {
    final scheme = Theme.of(context).colorScheme;

    return InputDecoration(
      labelText: label,
      hintText: hint,
      labelStyle: TextStyle(color: scheme.primary),
      hintStyle: TextStyle(color: scheme.onSurfaceVariant),
      filled: true,
      fillColor: scheme.surface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: scheme.outlineVariant),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: scheme.outlineVariant),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: scheme.primary, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: scheme.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: scheme.error, width: 1.5),
      ),
    );
  }

  void saveTodo() {
    if (!formKey.currentState!.validate()) return;

    final title = titleController.text.trim();
    final description = descriptionController.text.trim();

    final result = widget.todo == null
        ? Todo(
            id: DateTime.now().microsecondsSinceEpoch.toString(),
            title: title,
            description: description,
            priority: selectedPriority,
            category: selectedCategory,
            important: isImportant,
            pinned: isPinned,
          )
        : widget.todo!.copyWith(
            title: title,
            description: description,
            priority: selectedPriority,
            category: selectedCategory,
            important: isImportant,
            pinned: isPinned,
          );

    Navigator.pop(context, result);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    final gradient = LinearGradient(
      colors: [scheme.primary, scheme.secondary, scheme.tertiary],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    );

    return AlertDialog(
      backgroundColor: scheme.surfaceContainerHighest,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(
          color: scheme.primary.withValues(alpha: 0.6),
          width: 1.2,
        ),
      ),
      title: ShaderMask(
        shaderCallback: gradient.createShader,
        child: Text(
          isEditing ? 'EDIT API TASK' : 'CREATE API TASK',
          style: TextStyle(
            color: scheme.onSurface,
            fontWeight: FontWeight.w900,
            fontSize: 18,
            letterSpacing: 0.8,
          ),
        ),
      ),
      content: Form(
        key: formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: titleController,
                style: TextStyle(color: scheme.onSurface),
                cursorColor: scheme.primary,
                decoration: dialogInputDecoration(
                  label: 'Task title',
                  hint: 'Enter task title',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter a task title';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: descriptionController,
                style: TextStyle(color: scheme.onSurface),
                cursorColor: scheme.primary,
                decoration: dialogInputDecoration(
                  label: 'Description',
                  hint: 'Enter task description',
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<Priority>(
                initialValue: selectedPriority,
                dropdownColor: scheme.surfaceContainerHighest,
                style: TextStyle(color: scheme.onSurface),
                decoration: dialogInputDecoration(label: 'Priority'),
                items: Priority.values.map((priority) {
                  return DropdownMenuItem<Priority>(
                    value: priority,
                    child: Text(enumLabel(priority.name)),
                  );
                }).toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() => selectedPriority = value);
                  }
                },
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<Category>(
                initialValue: selectedCategory,
                dropdownColor: scheme.surfaceContainerHighest,
                style: TextStyle(color: scheme.onSurface),
                decoration: dialogInputDecoration(label: 'Category'),
                items: Category.values.map((category) {
                  return DropdownMenuItem<Category>(
                    value: category,
                    child: Text(enumLabel(category.name)),
                  );
                }).toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() => selectedCategory = value);
                  }
                },
              ),
              const SizedBox(height: 10),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  'Important',
                  style: TextStyle(
                    color: scheme.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                secondary: Icon(Icons.star_rounded, color: scheme.tertiary),
                value: isImportant,
                activeThumbColor: scheme.primary,
                onChanged: (value) {
                  setState(() => isImportant = value);
                },
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  'Pinned',
                  style: TextStyle(
                    color: scheme.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                secondary: Icon(
                  Icons.push_pin_rounded,
                  color: scheme.secondary,
                ),
                value: isPinned,
                activeThumbColor: scheme.primary,
                onChanged: (value) {
                  setState(() => isPinned = value);
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(
            'Cancel',
            style: TextStyle(color: scheme.onSurfaceVariant),
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: gradient,
            borderRadius: BorderRadius.circular(10),
          ),
          child: ElevatedButton(
            onPressed: saveTodo,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.transparent,
              foregroundColor: scheme.onPrimary,
              shadowColor: Colors.transparent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: Text(
              isEditing ? 'Save Changes' : 'Create',
              style: const TextStyle(fontWeight: FontWeight.w900),
            ),
          ),
        ),
      ],
    );
  }
}
