import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/todo.dart';
import '../services/notification_service.dart';
import '../utils/todo_utils.dart';

class InsightsPage extends StatelessWidget {
  final List<Todo> todos;

  const InsightsPage({super.key, required this.todos});

  static const Color orange = Color(0xFFC96828);
  static const Color deepOrange = Color(0xFFA94E1D);
  static const Color lightOrange = Color(0xFFE6A15A);
  static const Color mutedOrange = Color(0xFFB9A28E);
  static const Color background = Color(0xFF120B08);
  static const Color surface = Color(0xFF21140F);
  static const Color surfaceLight = Color(0xFF2C1A12);
  static const Color textColor = Color(0xFFF5E6D3);

  int completedOn(DateTime date) {
    return todos.where((todo) {
      final d = todo.actualCompletionDate;

      return todo.done &&
          d != null &&
          d.year == date.year &&
          d.month == date.month &&
          d.day == date.day;
    }).length;
  }

  int priorityCount(Priority priority) {
    return todos.where((todo) => todo.priority == priority).length;
  }

  int categoryCount(Category category) {
    return todos.where((todo) => todo.category == category).length;
  }

  int get completed => todos.where((todo) => todo.done).length;

  int get pending => todos.where((todo) => !todo.done).length;

  int get overdue {
    return todos.where((todo) {
      return !todo.done &&
          todo.completionDate != null &&
          daysLeft(todo.completionDate!) < 0;
    }).length;
  }

  int get today {
    return todos.where((todo) {
      return !todo.done &&
          todo.completionDate != null &&
          daysLeft(todo.completionDate!) == 0;
    }).length;
  }

  int get completedToday => completedOn(DateTime.now());

  int get totalTrackedSeconds {
    return todos.fold<int>(0, (total, todo) => total + todo.elapsedWorkSeconds);
  }

  int get streak {
    var date = DateTime.now();
    date = DateTime(date.year, date.month, date.day);

    if (completedOn(date) == 0) {
      date = date.subtract(const Duration(days: 1));
    }

    var count = 0;

    while (completedOn(date) > 0) {
      count++;
      date = date.subtract(const Duration(days: 1));
    }

    return count;
  }

  String get achievementMessage {
    if (todos.isEmpty) {
      return 'Your journey starts with one small task. '
          'Add a task and take your first step!';
    }

    if (completedToday == 0 && totalTrackedSeconds == 0) {
      return 'Every achievement starts somewhere. '
          'Choose a task and begin building your momentum.';
    }

    if (completedToday == 0) {
      return 'You have invested time in your tasks. '
          'Keep going — consistent effort matters!';
    }

    if (completedToday == 1) {
      return 'One task completed today! Celebrate that progress '
          'and keep moving forward.';
    }

    return '$completedToday tasks completed today! '
        'Your consistency is turning effort into achievement.';
  }

  int statColumns(double width) {
    if (width < 420) return 2;
    if (width < 700) return 3;
    return 5;
  }

  int detailColumns(double width) {
    if (width < 600) return 1;
    if (width < 950) return 2;
    if (width < 1350) return 3;
    return 4;
  }

  double horizontalPadding(double width) {
    if (width < 500) return 9;
    if (width < 900) return 13;
    return 18;
  }

  double gridGap(double width) {
    if (width < 500) return 8;
    if (width < 900) return 11;
    return 14;
  }

  double formatDuration(int seconds) {
    return seconds < 0 ? 0 : seconds.toDouble();
  }

  String durationText(int seconds) {
    final safeSeconds = formatDuration(seconds).toInt();
    final hours = safeSeconds ~/ 3600;
    final minutes = (safeSeconds % 3600) ~/ 60;

    if (hours > 0) return '${hours}h ${minutes}m';
    if (minutes > 0) return '${minutes}m';

    return '${safeSeconds}s';
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final statCount = statColumns(width);
    final detailCount = detailColumns(width);
    final padding = horizontalPadding(width);
    final gap = gridGap(width);

    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        title: ShaderMask(
          blendMode: BlendMode.srcIn,
          shaderCallback: (bounds) {
            return const LinearGradient(
              colors: [deepOrange, orange, lightOrange],
            ).createShader(bounds);
          },
          child: const Text(
            'Insights',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.8,
            ),
          ),
        ),
        backgroundColor: background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        foregroundColor: lightOrange,
      ),
      body: Stack(
        children: [
          Positioned(
            top: 20,
            right: -100,
            child: _glow(220, const Color(0x22C96828)),
          ),
          Positioned(
            top: 420,
            left: -120,
            child: _glow(240, const Color(0x18E6A15A)),
          ),
          SafeArea(
            child: CustomScrollView(
              key: const PageStorageKey('insights_scroll'),
              primary: false,
              physics: const AlwaysScrollableScrollPhysics(
                parent: ClampingScrollPhysics(),
              ),
              slivers: [
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(padding, 10, padding, 0),
                  sliver: SliverToBoxAdapter(child: _achievementCard()),
                ),
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(padding, gap, padding, 0),
                  sliver: SliverToBoxAdapter(
                    child: DailyNotificationSettingsCard(
                      summaryBody:
                          '$completedToday tasks completed today. '
                          'Focus time: ${durationText(totalTrackedSeconds)}. '
                          '$achievementMessage',
                    ),
                  ),
                ),
                SliverToBoxAdapter(child: SizedBox(height: gap + 8)),
                SliverToBoxAdapter(
                  child: _sectionHeading(
                    'TASK OVERVIEW',
                    Icons.dashboard_customize_rounded,
                  ),
                ),
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(padding, 10, padding, 0),
                  sliver: SliverGrid(
                    delegate: SliverChildListDelegate([
                      _statCard(
                        'Completed',
                        '$completed',
                        Icons.check_circle_rounded,
                      ),
                      _statCard(
                        'Pending',
                        '$pending',
                        Icons.pending_actions_rounded,
                      ),
                      _statCard(
                        'Overdue',
                        '$overdue',
                        Icons.warning_amber_rounded,
                      ),
                      _statCard('Due Today', '$today', Icons.today_rounded),
                      _statCard(
                        'Streak',
                        '$streak days',
                        Icons.local_fire_department_rounded,
                      ),
                    ]),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: statCount,
                      crossAxisSpacing: gap,
                      mainAxisSpacing: gap,
                      mainAxisExtent: width < 500 ? 112 : 125,
                    ),
                  ),
                ),
                SliverToBoxAdapter(child: SizedBox(height: gap + 12)),
                SliverToBoxAdapter(
                  child: _sectionHeading(
                    'PRODUCTIVITY ANALYTICS',
                    Icons.insights_rounded,
                  ),
                ),
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(padding, 10, padding, 30),
                  sliver: SliverGrid(
                    delegate: SliverChildListDelegate([
                      _progressCard(),
                      _priorityCard(),
                      _categoryCard(),
                      _weeklyCard(width),
                    ]),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: detailCount,
                      crossAxisSpacing: gap,
                      mainAxisSpacing: gap,
                      mainAxisExtent: width < 600 ? 235 : 245,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _glow(double size, Color color) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(color: color, blurRadius: 100, spreadRadius: 35),
          ],
        ),
      ),
    );
  }

  Widget _sectionHeading(String title, IconData icon) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 2),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: orange.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(9),
              border: Border.all(color: orange.withValues(alpha: 0.3)),
            ),
            child: Icon(icon, color: lightOrange, size: 17),
          ),
          const SizedBox(width: 10),
          Text(
            title,
            style: const TextStyle(
              color: lightOrange,
              fontSize: 12,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.3,
            ),
          ),
        ],
      ),
    );
  }

  Widget _achievementCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF382216), Color(0xFF24150F), Color(0xFF170F0B)],
        ),
        borderRadius: BorderRadius.circular(23),
        border: Border.all(
          color: lightOrange.withValues(alpha: 0.55),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: orange.withValues(alpha: 0.18),
            blurRadius: 25,
            spreadRadius: 1,
            offset: const Offset(0, 7),
          ),
          const BoxShadow(
            color: Colors.black54,
            blurRadius: 15,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [deepOrange, orange, lightOrange],
                  ),
                  borderRadius: BorderRadius.circular(15),
                  boxShadow: [
                    BoxShadow(
                      color: orange.withValues(alpha: 0.45),
                      blurRadius: 17,
                      spreadRadius: 1,
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.emoji_events_rounded,
                  color: Color(0xFFFFF3E7),
                  size: 26,
                ),
              ),
              const SizedBox(width: 13),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Your Daily Achievements',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                        color: textColor,
                      ),
                    ),
                    SizedBox(height: 5),
                    Text(
                      'Small steps create big progress',
                      style: TextStyle(fontSize: 12, color: mutedOrange),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.auto_awesome_rounded,
                color: lightOrange,
                size: 20,
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _achievementMetric(
                  icon: Icons.task_alt_rounded,
                  label: 'Done today',
                  value: '$completedToday',
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: _achievementMetric(
                  icon: Icons.timer_rounded,
                  label: 'Focus time',
                  value: durationText(totalTrackedSeconds),
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: _achievementMetric(
                  icon: Icons.local_fire_department_rounded,
                  label: 'Streak',
                  value: '$streak days',
                ),
              ),
            ],
          ),
          const SizedBox(height: 15),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  orange.withValues(alpha: 0.13),
                  const Color(0xFF170F0B).withValues(alpha: 0.8),
                ],
              ),
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: orange.withValues(alpha: 0.25)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.local_fire_department_rounded,
                  size: 20,
                  color: lightOrange,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    achievementMessage,
                    style: const TextStyle(
                      fontSize: 13,
                      height: 1.5,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFFF0C18E),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _achievementMetric({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Container(
      constraints: const BoxConstraints(minHeight: 91),
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 11),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF382216), Color(0xFF1A100B)],
        ),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: orange.withValues(alpha: 0.27)),
        boxShadow: [
          BoxShadow(color: orange.withValues(alpha: 0.08), blurRadius: 10),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 20, color: lightOrange),
          const SizedBox(height: 8),
          ShaderMask(
            blendMode: BlendMode.srcIn,
            shaderCallback: (bounds) {
              return const LinearGradient(
                colors: [lightOrange, Color(0xFFFFD7A6)],
              ).createShader(bounds);
            },
            child: Text(
              value,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w900,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 10,
              color: mutedOrange,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _statCard(String title, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF302016), Color(0xFF21140F), Color(0xFF170F0B)],
        ),
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: orange.withValues(alpha: 0.45), width: 0.9),
        boxShadow: [
          BoxShadow(
            color: orange.withValues(alpha: 0.12),
            blurRadius: 13,
            offset: const Offset(0, 5),
          ),
          const BoxShadow(
            color: Colors.black38,
            blurRadius: 8,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: lightOrange, size: 22),
          const SizedBox(height: 7),
          ShaderMask(
            blendMode: BlendMode.srcIn,
            shaderCallback: (bounds) {
              return const LinearGradient(colors: [orange, lightOrange])
                  .createShader(bounds);
            },
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 19,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: mutedOrange,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _progressCard() {
    final percentage = todos.isEmpty
        ? 0.0
        : (completed / todos.length).clamp(0.0, 1.0);

    return _panelCard(
      title: 'Overall Progress',
      icon: Icons.speed_rounded,
      child: Expanded(
        child: Center(
          child: SizedBox(
            width: 180,
            height: 145,
            child: CustomPaint(
              painter: _SpeedometerPainter(progress: percentage),
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.only(top: 38),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ShaderMask(
                        blendMode: BlendMode.srcIn,
                        shaderCallback: (bounds) {
                          return const LinearGradient(
                            colors: [deepOrange, lightOrange],
                          ).createShader(bounds);
                        },
                        child: Text(
                          '${(percentage * 100).round()}%',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 27,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'COMPLETED',
                        style: TextStyle(
                          color: mutedOrange,
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _priorityCard() {
    return _panelCard(
      title: 'Priority Breakdown',
      icon: Icons.flag_rounded,
      child: Expanded(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: Priority.values.map((priority) {
            final count = priorityCount(priority);

            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                children: [
                  Icon(Icons.circle, size: 9, color: priorityColor(priority)),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      priorityName(priority),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: mutedOrange,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    '$count',
                    style: const TextStyle(
                      color: lightOrange,
                      fontWeight: FontWeight.w900,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _categoryCard() {
    return _panelCard(
      title: 'Categories',
      icon: Icons.category_rounded,
      child: Expanded(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: Category.values.map((category) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                children: [
                  const Icon(
                    Icons.folder_rounded,
                    size: 14,
                    color: lightOrange,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      categoryName(category),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: mutedOrange,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    '${categoryCount(category)}',
                    style: const TextStyle(
                      color: lightOrange,
                      fontWeight: FontWeight.w900,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Map<DateTime, int> get weeklyCompletionCounts {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final counts = <DateTime, int>{};

    for (var i = 6; i >= 0; i--) {
      final date = today.subtract(Duration(days: i));
      counts[date] = 0;
    }

    for (final todo in todos) {
      if (!todo.done || todo.actualCompletionDate == null) {
        continue;
      }

      final completedDate = todo.actualCompletionDate!;

      final date = DateTime(
        completedDate.year,
        completedDate.month,
        completedDate.day,
      );

      if (counts.containsKey(date)) {
        counts[date] = counts[date]! + 1;
      }
    }

    return counts;
  }

  Widget _weeklyCard(double width) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final counts = weeklyCompletionCounts;

    final values = List.generate(7, (index) {
      final date = today.subtract(Duration(days: 6 - index));
      return counts[date] ?? 0;
    });

    final maxValue = values.fold<int>(1, (a, b) => a > b ? a : b);

    return _panelCard(
      title: 'Weekly Productivity',
      icon: Icons.bar_chart_rounded,
      child: Expanded(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: List.generate(7, (index) {
            final value = values[index];
            final barHeight = 85.0 * value / maxValue;

            final date = today.subtract(Duration(days: 6 - index));
            final isToday = index == 6;

            return Flexible(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$value',
                    style: TextStyle(
                      color: isToday ? lightOrange : mutedOrange,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Container(
                    width: width < 500 ? 12 : 17,
                    height: math.max(4.0, barHeight),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: isToday
                            ? const [lightOrange, orange, deepOrange]
                            : const [orange, deepOrange],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                      borderRadius: BorderRadius.circular(6),
                      boxShadow: [
                        BoxShadow(
                          color: orange.withValues(alpha: isToday ? 0.4 : 0.17),
                          blurRadius: isToday ? 12 : 7,
                          spreadRadius: isToday ? 1 : 0,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    _dayName(date),
                    style: TextStyle(
                      color: isToday ? lightOrange : mutedOrange,
                      fontSize: 10,
                      fontWeight: isToday ? FontWeight.w900 : FontWeight.w500,
                    ),
                  ),
                ],
              ),
            );
          }),
        ),
      ),
    );
  }

  String _dayName(DateTime date) {
    const names = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    return names[date.weekday - 1];
  }

  Widget _panelCard({
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF302016), Color(0xFF21140F), Color(0xFF170F0B)],
        ),
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: orange.withValues(alpha: 0.4), width: 0.9),
        boxShadow: [
          BoxShadow(
            color: orange.withValues(alpha: 0.11),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
          const BoxShadow(
            color: Colors.black45,
            blurRadius: 10,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: orange.withValues(alpha: 0.13),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(icon, color: lightOrange, size: 17),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: textColor,
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _SpeedometerPainter extends CustomPainter {
  final double progress;

  const _SpeedometerPainter({required this.progress});

  static const Color deepOrange = Color(0xFFA94E1D);
  static const Color orange = Color(0xFFC96828);
  static const Color lightOrange = Color(0xFFE6A15A);
  static const Color trackColor = Color(0xFF49301E);

  @override
  void paint(Canvas canvas, Size size) {
    final value = progress.clamp(0.0, 1.0);

    const startAngle = math.pi;
    const totalSweep = math.pi;

    final diameter = size.width - 24;
    final rect = Rect.fromLTWH(12, 4, diameter, diameter);
    final center = rect.center;
    final radius = diameter / 2;

    final trackPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 15
      ..strokeCap = StrokeCap.round
      ..color = trackColor;

    canvas.drawArc(rect, startAngle, totalSweep, false, trackPaint);

    if (value > 0) {
      final glowPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 23
        ..strokeCap = StrokeCap.round
        ..color = orange.withValues(alpha: 0.13)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);

      canvas.drawArc(rect, startAngle, totalSweep * value, false, glowPaint);

      final progressPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 15
        ..strokeCap = StrokeCap.round
        ..shader = const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [deepOrange, orange, lightOrange, orange, deepOrange],
        ).createShader(rect);

      canvas.drawArc(
        rect,
        startAngle,
        totalSweep * value,
        false,
        progressPaint,
      );
    }

    if (value > 0) {
      const int divisions = 40;

      for (var i = 0; i <= divisions; i++) {
        final fraction = i / divisions;

        if (fraction > value) continue;

        final angle = startAngle + totalSweep * fraction;
        final isMajor = i % 4 == 0;
        final outerRadius = radius - 1;
        final innerRadius = radius - (isMajor ? 13 : 8);

        final outerPoint = Offset(
          center.dx + math.cos(angle) * outerRadius,
          center.dy + math.sin(angle) * outerRadius,
        );

        final innerPoint = Offset(
          center.dx + math.cos(angle) * innerRadius,
          center.dy + math.sin(angle) * innerRadius,
        );

        final tickPaint = Paint()
          ..color = const Color(0xFF120B08)
          ..style = PaintingStyle.stroke
          ..strokeWidth = isMajor ? 2.6 : 1.6
          ..strokeCap = StrokeCap.round;

        canvas.drawLine(outerPoint, innerPoint, tickPaint);
      }
    }

    final markerPaint = Paint()
      ..color = const Color(0xFF120B08)
      ..style = PaintingStyle.fill;

    final leftMarker = Offset(
      center.dx + math.cos(startAngle) * radius,
      center.dy + math.sin(startAngle) * radius,
    );

    final rightMarker = Offset(
      center.dx + math.cos(startAngle + totalSweep) * radius,
      center.dy + math.sin(startAngle + totalSweep) * radius,
    );

    canvas.drawCircle(leftMarker, 3, markerPaint);
    canvas.drawCircle(rightMarker, 3, markerPaint);
  }

  @override
  bool shouldRepaint(covariant _SpeedometerPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}

class DailyNotificationSettingsCard extends StatefulWidget {
  final String summaryBody;

  const DailyNotificationSettingsCard({super.key, required this.summaryBody});

  @override
  State<DailyNotificationSettingsCard> createState() =>
      _DailyNotificationSettingsCardState();
}

class _DailyNotificationSettingsCardState
    extends State<DailyNotificationSettingsCard> {
  static const Color orange = Color(0xFFC96828);
  static const Color deepOrange = Color(0xFFA94E1D);
  static const Color lightOrange = Color(0xFFE6A15A);
  static const Color mutedOrange = Color(0xFFB9A28E);

  static const String _enabledKey = 'daily_summary_enabled';
  static const String _hourKey = 'daily_summary_hour';
  static const String _minuteKey = 'daily_summary_minute';

  bool _enabled = true;
  int _hour = 17;
  int _minute = 45;
  bool _isLoading = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      if (!mounted) return;

      setState(() {
        _enabled = prefs.getBool(_enabledKey) ?? true;
        _hour = prefs.getInt(_hourKey) ?? 17;
        _minute = prefs.getInt(_minuteKey) ?? 45;
        _isLoading = false;
      });

      if (_enabled) {
        await _scheduleNotification();
      }
    } catch (error) {
      if (!mounted) return;

      setState(() => _isLoading = false);

      debugPrint('Could not load notification settings: $error');
    }
  }

  Future<void> _saveSettings() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setBool(_enabledKey, _enabled);
    await prefs.setInt(_hourKey, _hour);
    await prefs.setInt(_minuteKey, _minute);
  }

  Future<void> _scheduleNotification() async {
    await NotificationService.instance.scheduleDailySummary(
      body: widget.summaryBody,
      hour: _hour,
      minute: _minute,
    );
  }

  String _formatTime(BuildContext context) {
    return TimeOfDay(hour: _hour, minute: _minute).format(context);
  }

  Future<void> _chooseTime() async {
    final selectedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: _hour, minute: _minute),
      helpText: 'Choose your daily summary time',
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.dark(
              primary: orange,
              onPrimary: Color(0xFFF5E6D3),
              secondary: lightOrange,
              onSecondary: Color(0xFF120B08),
              surface: Color(0xFF21140F),
              onSurface: Color(0xFFF5E6D3),
            ),
            dialogTheme: const DialogThemeData(
              backgroundColor: Color(0xFF21140F),
            ),
          ),
          child: child!,
        );
      },
    );

    if (selectedTime == null || !mounted) return;

    final previousHour = _hour;
    final previousMinute = _minute;

    setState(() {
      _hour = selectedTime.hour;
      _minute = selectedTime.minute;
      _isSaving = true;
    });

    try {
      await _saveSettings();

      if (_enabled) {
        await _scheduleNotification();
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFF21140F),
          content: Text(
            _enabled
                ? 'Daily summary set for ${_formatTime(context)}.'
                : 'Preferred time saved. Notifications are off.',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _hour = previousHour;
        _minute = previousMinute;
      });

      try {
        await _saveSettings();

        if (_enabled) {
          await _scheduleNotification();
        }
      } catch (rollbackError) {
        debugPrint('Could not restore notification time: $rollbackError');
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: Color(0xFF21140F),
          content: Text(
            'Could not update the notification. '
            'Please check notification permissions.',
          ),
        ),
      );

      debugPrint('Could not schedule daily summary: $error');
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _toggleNotifications(bool value) async {
    final previousValue = _enabled;

    setState(() {
      _enabled = value;
      _isSaving = true;
    });

    try {
      await _saveSettings();

      if (value) {
        await _scheduleNotification();
      } else {
        await NotificationService.instance.cancelDailySummary();
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFF21140F),
          content: Text(
            value
                ? 'Daily achievement notifications enabled.'
                : 'Daily achievement notifications disabled.',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _enabled = previousValue;
      });

      try {
        await _saveSettings();

        if (previousValue) {
          await _scheduleNotification();
        } else {
          await NotificationService.instance.cancelDailySummary();
        }
      } catch (rollbackError) {
        debugPrint('Could not restore notification settings: $rollbackError');
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: Color(0xFF21140F),
          content: Text(
            'Could not update notification settings. '
            'Please check notification permissions.',
          ),
        ),
      );

      debugPrint('Could not update notification setting: $error');
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF302016), Color(0xFF21140F), Color(0xFF170F0B)],
        ),
        borderRadius: BorderRadius.circular(21),
        border: Border.all(color: orange.withValues(alpha: 0.42), width: 0.9),
        boxShadow: [
          BoxShadow(
            color: orange.withValues(alpha: 0.12),
            blurRadius: 17,
            offset: const Offset(0, 6),
          ),
          const BoxShadow(
            color: Colors.black45,
            blurRadius: 10,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: _isLoading
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(12),
                child: CircularProgressIndicator(
                  color: orange,
                  strokeWidth: 2.5,
                ),
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [deepOrange, orange, lightOrange],
                        ),
                        borderRadius: BorderRadius.circular(13),
                        boxShadow: [
                          BoxShadow(
                            color: orange.withValues(alpha: 0.35),
                            blurRadius: 13,
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.notifications_active_rounded,
                        color: Color(0xFFFFF3E7),
                        size: 21,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Daily Notification Settings',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFFF5E6D3),
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'A reminder to celebrate your progress',
                            style: TextStyle(fontSize: 11, color: mutedOrange),
                          ),
                        ],
                      ),
                    ),
                    Switch.adaptive(
                      value: _enabled,
                      activeThumbColor: const Color(0xFFFFF3E7),
                      activeTrackColor: orange,
                      inactiveThumbColor: Colors.white70,
                      inactiveTrackColor: Colors.white24,
                      onChanged: _isSaving ? null : _toggleNotifications,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        orange.withValues(alpha: 0.12),
                        const Color(0xFF170F0B),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(color: orange.withValues(alpha: 0.25)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: orange.withValues(alpha: 0.13),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.schedule_rounded,
                          color: lightOrange,
                          size: 21,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Your preferred time',
                              style: TextStyle(
                                color: mutedOrange,
                                fontWeight: FontWeight.w600,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 3),
                            ShaderMask(
                              blendMode: BlendMode.srcIn,
                              shaderCallback: (bounds) {
                                return const LinearGradient(
                                  colors: [orange, lightOrange],
                                ).createShader(bounds);
                              },
                              child: Text(
                                _formatTime(context),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 21,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      OutlinedButton(
                        onPressed: _isSaving ? null : _chooseTime,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: lightOrange,
                          side: BorderSide(
                            color: orange.withValues(alpha: 0.8),
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(11),
                          ),
                        ),
                        child: const Text(
                          'Change',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 11),
                const Text(
                  'Default: 5:45 PM. Choose a time that fits your routine.',
                  style: TextStyle(
                    color: mutedOrange,
                    fontSize: 11,
                    height: 1.4,
                  ),
                ),
                if (_isSaving) ...[
                  const SizedBox(height: 12),
                  const LinearProgressIndicator(
                    minHeight: 3,
                    backgroundColor: Color(0xFF382010),
                    valueColor: AlwaysStoppedAnimation<Color>(orange),
                  ),
                ],
              ],
            ),
    );
  }
}
