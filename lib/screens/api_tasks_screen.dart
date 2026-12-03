import 'package:flutter/material.dart';

import 'dart:math' as math;

import '../models/todo.dart';
import '../services/api_service.dart';

const Color _background = Color(0xFF050505);
const Color _surface = Color(0xFF101010);
const Color _surfaceLight = Color(0xFF191919);
const Color _deepOrange = Color(0xFFFF4500);
const Color _orange = Color(0xFFFF6A00);
const Color _lightOrange = Color(0xFFFFB347);
const Color _mutedText = Color(0xFF99918B);
const Color _white = Color(0xFFF5F1ED);

const LinearGradient _orangeGradient = LinearGradient(
  colors: [_deepOrange, _orange, _lightOrange],
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
);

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
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: error
            ? const Color(0xFFB3261E)
            : warning
            ? const Color(0xFF9A5700)
            : const Color(0xFF25201C),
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
        return AlertDialog(
          backgroundColor: _surface,
          title: const Text(
            'Delete Task?',
            style: TextStyle(color: _white, fontWeight: FontWeight.w800),
          ),
          content: Text(
            'Are you sure you want to delete "${todo.title}"?\n\n'
            'This action cannot be undone.',
            style: const TextStyle(color: _mutedText),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel', style: TextStyle(color: _mutedText)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: _deepOrange,
                foregroundColor: Colors.white,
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
    return AppBar(
      backgroundColor: _background,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      titleSpacing: 20,
      title: ShaderMask(
        shaderCallback: (bounds) => _orangeGradient.createShader(bounds),
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'API TASKS',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                fontSize: 20,
                letterSpacing: 1.2,
              ),
            ),
            Text(
              'Manage your cloud tasks',
              style: TextStyle(
                color: Colors.white,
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
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 12),
            child: Center(
              child: SizedBox(
                width: 19,
                height: 19,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: _orange,
                ),
              ),
            ),
          ),
        IconButton(
          onPressed: isLoading || isBusy ? null : () => fetchTodos(),
          icon: const Icon(Icons.refresh_rounded, color: _lightOrange),
          tooltip: 'Refresh tasks',
        ),
        const SizedBox(width: 8),
      ],
    );
  }

  Widget _buildOverview(int completedCount, int pendingCount) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _ApiWelcomeCard(
          total: todos.length,
          completed: completedCount,
          pending: pendingCount,
        ),
        const SizedBox(height: 22),
        Row(
          children: [
            const Text(
              'YOUR OVERVIEW',
              style: TextStyle(
                color: _lightOrange,
                fontSize: 12,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.2,
              ),
            ),
            const Spacer(),
            const Icon(Icons.cloud_done_rounded, size: 16, color: _orange),
            const SizedBox(width: 5),
            const Text(
              'Cloud connected',
              style: TextStyle(
                color: _lightOrange,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _ApiStatCard(
                label: 'Total',
                count: todos.length,
                icon: Icons.layers_rounded,
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: _ApiStatCard(
                label: 'Pending',
                count: pendingCount,
                icon: Icons.schedule_rounded,
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: _ApiStatCard(
                label: 'Completed',
                count: completedCount,
                icon: Icons.task_alt_rounded,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildTaskControls(List<Todo> visibleTodos) {
    return Column(
      children: [
        Row(
          children: [
            const Text(
              'MY TASKS',
              style: TextStyle(
                color: _white,
                fontSize: 18,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.8,
              ),
            ),
            const SizedBox(width: 9),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                gradient: _orangeGradient,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '${visibleTodos.length}',
                style: const TextStyle(
                  color: Colors.black,
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            const Spacer(),
            PopupMenuButton<ApiTaskSort>(
              tooltip: 'Sort tasks',
              initialValue: selectedSort,
              color: _surfaceLight,
              onSelected: (value) => setState(() => selectedSort = value),
              itemBuilder: (context) => ApiTaskSort.values.map((sort) {
                return PopupMenuItem<ApiTaskSort>(
                  value: sort,
                  child: Row(
                    children: [
                      Icon(
                        sort == selectedSort
                            ? Icons.radio_button_checked
                            : Icons.radio_button_off,
                        size: 17,
                        color: _orange,
                      ),
                      const SizedBox(width: 9),
                      Text(
                        sortLabel(sort),
                        style: const TextStyle(color: _white),
                      ),
                    ],
                  ),
                );
              }).toList(),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: _surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _orange.withValues(alpha: 0.55)),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.sort_rounded,
                      size: 17,
                      color: _lightOrange,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      sortLabel(selectedSort),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: _lightOrange,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: 40,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: ApiTaskFilter.values.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final filter = ApiTaskFilter.values[index];
              final selected = selectedFilter == filter;

              return ChoiceChip(
                label: Text(filterLabel(filter)),
                selected: selected,
                showCheckmark: false,
                onSelected: (_) {
                  setState(() => selectedFilter = filter);
                },
                labelStyle: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: selected ? Colors.black : _mutedText,
                ),
                selectedColor: _orange,
                backgroundColor: _surface,
                side: BorderSide(
                  color: selected ? _lightOrange : const Color(0xFF39302A),
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(22),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 5),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildErrorBanner() {
    if (errorMessage == null) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF28170D),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _deepOrange.withValues(alpha: 0.45)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.warning_amber_rounded,
            color: _lightOrange,
            size: 19,
          ),
          const SizedBox(width: 8),
          const Expanded(
            child: Text(
              'The task action succeeded, but the list could not refresh.',
              style: TextStyle(fontSize: 11, color: _lightOrange),
            ),
          ),
          TextButton(
            onPressed: () => fetchTodos(),
            child: const Text('Retry', style: TextStyle(color: _orange)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final visibleTodos = filteredTodos;
    final completedCount = todos.where((todo) => todo.done).length;
    final pendingCount = todos.length - completedCount;

    return Scaffold(
      backgroundColor: _background,
      appBar: _buildHeader(),
      body: isLoading
          ? const Center(child: CircularProgressIndicator(color: _orange))
          : errorMessage != null && todos.isEmpty
          ? _ApiEmptyState(
              icon: Icons.cloud_off_rounded,
              title: 'Could not load tasks',
              message: errorMessage!,
              actionLabel: 'Try again',
              onAction: () => fetchTodos(),
            )
          : todos.isEmpty
          ? _ApiEmptyState(
              icon: Icons.checklist_rounded,
              title: 'Your task space is empty',
              message:
                  'Create your first API task and start organizing your day.',
              actionLabel: 'Create a task',
              onAction: createTodo,
            )
          : RefreshIndicator(
              color: _orange,
              backgroundColor: _surface,
              onRefresh: () => fetchTodos(),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final width = constraints.maxWidth;

                  final crossAxisCount = width < 500
                      ? 2
                      : width < 800
                      ? 3
                      : width < 1200
                      ? 4
                      : 5;

                  return CustomScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    slivers: [
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                        sliver: SliverList(
                          delegate: SliverChildListDelegate([
                            _buildOverview(completedCount, pendingCount),
                            const SizedBox(height: 25),
                            _buildTaskControls(visibleTodos),
                            const SizedBox(height: 14),
                            _buildErrorBanner(),
                          ]),
                        ),
                      ),
                      if (visibleTodos.isEmpty)
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.only(top: 35),
                            child: _ApiEmptyState(
                              icon: Icons.filter_alt_off_rounded,
                              title: 'No matching tasks',
                              message: 'Try another filter to see your tasks.',
                              actionLabel: 'Show all',
                              onAction: () {
                                setState(() {
                                  selectedFilter = ApiTaskFilter.all;
                                });
                              },
                            ),
                          ),
                        )
                      else
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 110),
                          sliver: SliverGrid(
                            delegate: SliverChildBuilderDelegate((
                              context,
                              index,
                            ) {
                              final todo = visibleTodos[index];

                              return _ApiTaskCard(
                                todo: todo,
                                isBusy: isBusy,
                                onStatusChanged: (value) {
                                  toggleTodoStatus(todo, value);
                                },
                                onPin: () {
                                  toggleTodoFlag(todo, isImportant: false);
                                },
                                onImportant: () {
                                  toggleTodoFlag(todo, isImportant: true);
                                },
                                onEdit: () => editTodo(todo),
                                onDelete: () => deleteTodo(todo),
                              );
                            }, childCount: visibleTodos.length),
                            gridDelegate:
                                SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: crossAxisCount,
                                  crossAxisSpacing: 12,
                                  mainAxisSpacing: 12,
                                  mainAxisExtent: width < 500
                                      ? 205
                                      : width < 800
                                      ? 215
                                      : 225,
                                ),
                          ),
                        ),
                    ],
                  );
                },
              ),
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
    final double progress = total == 0
        ? 0.0
        : (completed / total).clamp(0.0, 1.0).toDouble();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(1.5),
      decoration: BoxDecoration(
        gradient: _orangeGradient,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: _orange.withValues(alpha: 0.15),
            blurRadius: 16,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: _surface,
          borderRadius: BorderRadius.circular(20.5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ShaderMask(
              shaderCallback: (bounds) => _orangeGradient.createShader(bounds),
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
              shaderCallback: (bounds) => _orangeGradient.createShader(bounds),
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
                          painter: _ApiSpeedometerPainter(progress: progress),
                          child: Align(
                            alignment: Alignment.bottomCenter,
                            child: ShaderMask(
                              blendMode: BlendMode.srcIn,
                              shaderCallback: (bounds) =>
                                  _orangeGradient.createShader(bounds),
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
                      const Text(
                        'OVERALL PROGRESS',
                        style: TextStyle(
                          color: _lightOrange,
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
    return Row(
      children: [
        Icon(icon, color: _orange, size: 17),
        const SizedBox(width: 7),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              color: _mutedText,
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Text(
          '$value',
          style: const TextStyle(
            color: _lightOrange,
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

  const _ApiSpeedometerPainter({required this.progress});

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
      ..color = const Color(0xFF38251A);

    canvas.drawArc(rect, startAngle, sweepAngle, false, trackPaint);

    if (value > 0) {
      final progressPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 9
        ..strokeCap = StrokeCap.round
        ..shader = const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [_deepOrange, _orange, _lightOrange],
        ).createShader(rect);

      canvas.drawArc(
        rect,
        startAngle,
        sweepAngle * value,
        false,
        progressPaint,
      );
    }

    // Black reading marks on the completed orange section.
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
        ..color = const Color(0xFF080503)
        ..strokeWidth = isMajor ? 2.2 : 1.3
        ..strokeCap = StrokeCap.round;

      canvas.drawLine(innerPoint, outerPoint, tickPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _ApiSpeedometerPainter oldDelegate) {
    return oldDelegate.progress != progress;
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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 9),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: _orange.withValues(alpha: 0.35)),
        boxShadow: [
          BoxShadow(color: _orange.withValues(alpha: 0.06), blurRadius: 12),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ShaderMask(
            shaderCallback: (bounds) => _orangeGradient.createShader(bounds),
            child: Icon(icon, color: Colors.white, size: 21),
          ),
          const SizedBox(height: 10),
          ShaderMask(
            shaderCallback: (bounds) => _orangeGradient.createShader(bounds),
            child: Text(
              '$count',
              style: const TextStyle(
                color: Color.fromARGB(255, 194, 127, 4),
                fontSize: 23,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: _mutedText,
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

  Color get priorityColor {
    switch (todo.priority) {
      case Priority.high:
        return const Color(0xFFFF5722);
      case Priority.medium:
        return const Color(0xFFFFB347);
      case Priority.low:
        return const Color(0xFFFF8C42);
      case Priority.none:
        return _mutedText;
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 180),
      opacity: todo.done ? 0.65 : 1,
      child: Container(
        padding: const EdgeInsets.all(1.2),
        decoration: BoxDecoration(
          gradient: todo.done
              ? const LinearGradient(
                  colors: [Color(0xFF493025), Color(0xFF28201B)],
                )
              : _orangeGradient,
          borderRadius: BorderRadius.circular(17),
          boxShadow: [
            BoxShadow(
              color: _orange.withValues(alpha: 0.06),
              blurRadius: 9,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Container(
          padding: const EdgeInsets.fromLTRB(7, 6, 5, 6),
          decoration: BoxDecoration(
            color: _surface,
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
                      activeColor: _orange,
                      checkColor: Colors.black,
                      side: const BorderSide(color: _lightOrange),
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
                                    color: const Color.fromARGB(
                                      255,
                                      239,
                                      141,
                                      42,
                                    ),
                                    fontSize: 13,
                                    height: 1.2,
                                    fontWeight: FontWeight.w800,
                                    decoration: todo.done
                                        ? TextDecoration.lineThrough
                                        : TextDecoration.none,
                                    decorationColor: _orange,
                                  ),
                                ),
                              ),
                              if (todo.important) ...[
                                const SizedBox(width: 4),
                                const Icon(
                                  Icons.star_rounded,
                                  size: 16,
                                  color: _lightOrange,
                                ),
                              ],
                              if (todo.pinned) ...[
                                const SizedBox(width: 3),
                                const Icon(
                                  Icons.push_pin_rounded,
                                  size: 15,
                                  color: _orange,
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
                              style: const TextStyle(
                                color: _mutedText,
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
                    color: _surfaceLight,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 32,
                      minHeight: 32,
                    ),
                    iconSize: 20,
                    icon: const Icon(
                      Icons.more_horiz_rounded,
                      color: _lightOrange,
                    ),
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
                        ),
                      ),
                      const PopupMenuDivider(),
                      const PopupMenuItem(
                        value: 'edit',
                        child: _ApiMenuItem(
                          icon: Icons.edit_outlined,
                          label: 'Edit task',
                        ),
                      ),
                      const PopupMenuItem(
                        value: 'delete',
                        child: _ApiMenuItem(
                          icon: Icons.delete_outline_rounded,
                          label: 'Delete task',
                          color: _deepOrange,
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
                      color: _lightOrange,
                    ),
                    _ApiTag(
                      label: todo.priority.name == 'none'
                          ? 'No priority'
                          : '${todo.priority.name[0].toUpperCase()}'
                                '${todo.priority.name.substring(1)} priority',
                      color: priorityColor,
                    ),
                    if (todo.done)
                      const _ApiTag(
                        label: 'Completed',
                        color: Color(0xFFFFB347),
                      ),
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
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 9,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _ApiMenuItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _ApiMenuItem({
    required this.icon,
    required this.label,
    this.color = _lightOrange,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 10),
        Text(label, style: TextStyle(color: color, fontSize: 13)),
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
                color: _surface,
                shape: BoxShape.circle,
                border: Border.all(
                  color: _orange.withValues(alpha: 0.6),
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: _orange.withValues(alpha: 0.12),
                    blurRadius: 20,
                  ),
                ],
              ),
              child: ShaderMask(
                shaderCallback: (bounds) =>
                    _orangeGradient.createShader(bounds),
                child: Icon(icon, size: 37, color: Colors.white),
              ),
            ),
            const SizedBox(height: 19),
            ShaderMask(
              shaderCallback: (bounds) => _orangeGradient.createShader(bounds),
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
              style: const TextStyle(
                color: _mutedText,
                fontSize: 12,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 19),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: _orangeGradient,
                borderRadius: BorderRadius.circular(12),
              ),
              child: ElevatedButton(
                onPressed: onAction,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  foregroundColor: Colors.black,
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
    return InputDecoration(
      labelText: label,
      hintText: hint,
      labelStyle: const TextStyle(color: _lightOrange),
      hintStyle: const TextStyle(color: _mutedText),
      filled: true,
      fillColor: _background,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFF493025)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFF493025)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _orange, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.redAccent),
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
    return AlertDialog(
      backgroundColor: _surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: _orange.withValues(alpha: 0.6), width: 1.2),
      ),
      title: ShaderMask(
        shaderCallback: (bounds) => _orangeGradient.createShader(bounds),
        child: Text(
          isEditing ? 'EDIT API TASK' : 'CREATE API TASK',
          style: const TextStyle(
            color: Colors.white,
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
                style: const TextStyle(color: _white),
                cursorColor: _orange,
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
                style: const TextStyle(color: _white),
                cursorColor: _orange,
                decoration: dialogInputDecoration(
                  label: 'Description',
                  hint: 'Enter task description',
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<Priority>(
                initialValue: selectedPriority,
                dropdownColor: _surfaceLight,
                style: const TextStyle(color: _white),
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
                dropdownColor: _surfaceLight,
                style: const TextStyle(color: _white),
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
                title: const Text(
                  'Important',
                  style: TextStyle(color: _white, fontWeight: FontWeight.w600),
                ),
                secondary: const Icon(Icons.star_rounded, color: _lightOrange),
                value: isImportant,
                activeThumbColor: _orange,
                onChanged: (value) {
                  setState(() => isImportant = value);
                },
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Pinned',
                  style: TextStyle(color: _white, fontWeight: FontWeight.w600),
                ),
                secondary: const Icon(
                  Icons.push_pin_rounded,
                  color: _lightOrange,
                ),
                value: isPinned,
                activeThumbColor: _orange,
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
          child: const Text('Cancel', style: TextStyle(color: _mutedText)),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: _orangeGradient,
            borderRadius: BorderRadius.circular(10),
          ),
          child: ElevatedButton(
            onPressed: saveTodo,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.transparent,
              foregroundColor: Colors.black,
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
