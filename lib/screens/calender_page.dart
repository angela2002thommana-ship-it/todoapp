import 'package:flutter/material.dart';

import '../models/todo.dart';
import '../utils/todo_utils.dart';

class CalendarPage extends StatefulWidget {
  final List<Todo> todos;
  final List<Color> taskColors;
  final VoidCallback onChanged;

  const CalendarPage({
    super.key,
    required this.todos,
    required this.taskColors,
    required this.onChanged,
  });

  @override
  State<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends State<CalendarPage> {
  DateTime selected = DateUtils.dateOnly(DateTime.now());

  static const Color _background = Color(0xFF120B08);
  static const Color _surfaceLight = Color(0xFF2C1A12);
  static const Color _orange = Color(0xFFC96828);
  static const Color _deepOrange = Color(0xFFA94E1D);
  static const Color _lightOrange = Color(0xFFE6A15A);
  static const Color _text = Color(0xFFF5E6D3);
  static const Color _muted = Color(0xFFB9A28E);
  static const Color _black = Color(0xFF120B08);
  static const Color _completedColor = Color(0xFFE6A15A);
  static const Color _pendingColor = Color(0xFFC96828);

  static const LinearGradient _orangeGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [_deepOrange, _orange, _lightOrange],
  );

  static const List<String> _months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  static const List<String> _weekdays = [
    'MON',
    'TUE',
    'WED',
    'THU',
    'FRI',
    'SAT',
    'SUN',
  ];

  DateTime get today => DateUtils.dateOnly(DateTime.now());

  List<Todo> get selectedTasks => _tasksForDate(selected);

  List<Todo> _tasksForDate(DateTime date) {
    return widget.todos.where((todo) {
      final taskDate = todo.completionDate;

      return taskDate != null &&
          taskDate.year == date.year &&
          taskDate.month == date.month &&
          taskDate.day == date.day;
    }).toList();
  }

  int workload() {
    return selectedTasks.fold(0, (sum, todo) => sum + todo.estimatedMinutes);
  }

  int columns(double width) {
    if (width < 500) return 2;
    if (width < 900) return 3;
    if (width < 1300) return 4;
    return 5;
  }

  double cardHeight(double width) {
    if (width < 500) return 145;
    if (width < 900) return 160;
    if (width < 1300) return 170;
    return 180;
  }

  int get _daysInMonth {
    return DateTime(selected.year, selected.month + 1, 0).day;
  }

  int get _firstWeekdayOffset {
    return DateTime(selected.year, selected.month, 1).weekday - 1;
  }

  int get _calendarRows {
    return ((_firstWeekdayOffset + _daysInMonth) / 7).ceil();
  }

  void _changeMonth(int difference) {
    final newMonth = DateTime(selected.year, selected.month + difference, 1);

    final lastDay = DateTime(newMonth.year, newMonth.month + 1, 0).day;

    setState(() {
      selected = DateTime(
        newMonth.year,
        newMonth.month,
        selected.day.clamp(1, lastDay),
      );
    });
  }

  void _goToToday() {
    setState(() {
      selected = today;
    });
  }

  bool _isSameDate(DateTime first, DateTime second) {
    return first.year == second.year &&
        first.month == second.month &&
        first.day == second.day;
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final tasks = selectedTasks;
    final taskColumns = columns(width);
    final completed = tasks.where((task) => task.done).length;

    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        title: ShaderMask(
          blendMode: BlendMode.srcIn,
          shaderCallback: (bounds) {
            return _orangeGradient.createShader(bounds);
          },
          child: const Text(
            'Calendar',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.5,
            ),
          ),
        ),
        backgroundColor: _background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        foregroundColor: _lightOrange,
      ),
      body: SafeArea(
        child: CustomScrollView(
          key: const PageStorageKey('calendar_scroll'),
          primary: false,
          physics: const AlwaysScrollableScrollPhysics(
            parent: ClampingScrollPhysics(),
          ),
          slivers: [
            SliverToBoxAdapter(child: _calendar(width)),
            SliverToBoxAdapter(
              child: _sectionHeading(
                'DAILY OVERVIEW',
                Icons.analytics_outlined,
              ),
            ),
            SliverToBoxAdapter(
              child: _stats(width, tasks.length, workload(), completed),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  width < 500 ? 12 : 18,
                  12,
                  width < 500 ? 12 : 18,
                  12,
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.task_alt_rounded,
                      color: _orange,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'TASKS FOR ${_formattedSelectedDate()}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: _lightOrange,
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1,
                        ),
                      ),
                    ),
                    Text(
                      '${tasks.length} tasks',
                      style: const TextStyle(
                        color: _muted,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (tasks.isEmpty)
              SliverFillRemaining(hasScrollBody: false, child: _emptyState())
            else
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  width < 500 ? 10 : 14,
                  2,
                  width < 500 ? 10 : 14,
                  24,
                ),
                sliver: SliverGrid(
                  delegate: SliverChildBuilderDelegate((context, index) {
                    final task = tasks[index];
                    return _taskCard(task, width);
                  }, childCount: tasks.length),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: taskColumns,
                    crossAxisSpacing: width < 500 ? 8 : 12,
                    mainAxisSpacing: width < 500 ? 8 : 12,
                    mainAxisExtent: cardHeight(width),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _calendar(double width) {
    final horizontalPadding = width < 500 ? 12.0 : 20.0;
    final cellSpacing = width < 500 ? 3.0 : 6.0;

    return Container(
      margin: EdgeInsets.fromLTRB(
        width < 500 ? 10 : 16,
        8,
        width < 500 ? 10 : 16,
        14,
      ),
      padding: EdgeInsets.symmetric(
        horizontal: horizontalPadding,
        vertical: 17,
      ),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF302016), Color(0xFF21140F), Color(0xFF170D09)],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _orange.withValues(alpha: 0.4), width: 1),
        boxShadow: [
          BoxShadow(
            color: _orange.withValues(alpha: 0.11),
            blurRadius: 24,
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
        children: [
          _monthHeader(),
          const SizedBox(height: 21),
          Row(
            children: _weekdays.map((day) {
              return Expanded(
                child: Center(
                  child: Text(
                    day,
                    style: TextStyle(
                      color: day == 'SUN'
                          ? _orange
                          : _muted.withValues(alpha: 0.9),
                      fontSize: width < 500 ? 9 : 11,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.7,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _calendarRows * 7,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              crossAxisSpacing: cellSpacing,
              mainAxisSpacing: cellSpacing,
              childAspectRatio: width < 500 ? 0.9 : 1,
            ),
            itemBuilder: (context, index) {
              final day = index - _firstWeekdayOffset + 1;

              if (day < 1 || day > _daysInMonth) {
                return const SizedBox.shrink();
              }

              final date = DateTime(selected.year, selected.month, day);

              return _dayCell(date, width);
            },
          ),
          const SizedBox(height: 17),
          _calendarLegend(),
        ],
      ),
    );
  }

  Widget _monthHeader() {
    final monthName = _months[selected.month - 1];

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ShaderMask(
                blendMode: BlendMode.srcIn,
                shaderCallback: (bounds) {
                  return _orangeGradient.createShader(bounds);
                },
                child: Text(
                  monthName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 25,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.4,
                  ),
                ),
              ),
              const SizedBox(height: 3),
              Text(
                '${selected.year}  ·  SELECT A DATE',
                style: const TextStyle(
                  color: _muted,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1,
                ),
              ),
            ],
          ),
        ),
        _navigationButton(
          icon: Icons.chevron_left_rounded,
          onTap: () => _changeMonth(-1),
        ),
        const SizedBox(width: 7),
        _navigationButton(
          icon: Icons.chevron_right_rounded,
          onTap: () => _changeMonth(1),
        ),
        const SizedBox(width: 9),
        Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: _goToToday,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                gradient: _orangeGradient,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: _orange.withValues(alpha: 0.25),
                    blurRadius: 12,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: const Text(
                'TODAY',
                style: TextStyle(
                  color: _black,
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.5,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _navigationButton({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: 37,
          height: 37,
          decoration: BoxDecoration(
            color: _surfaceLight,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _orange.withValues(alpha: 0.4)),
          ),
          child: Icon(icon, color: _lightOrange, size: 22),
        ),
      ),
    );
  }

  Widget _dayCell(DateTime date, double width) {
    final isSelected = _isSameDate(date, selected);
    final isToday = _isSameDate(date, today);

    final dayTasks = _tasksForDate(date);
    final hasCompleted = dayTasks.any((task) => task.done);
    final hasPending = dayTasks.any((task) => !task.done);
    final hasTasks = dayTasks.isNotEmpty;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          setState(() {
            selected = DateUtils.dateOnly(date);
          });
        },
        borderRadius: BorderRadius.circular(13),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          decoration: BoxDecoration(
            gradient: isSelected
                ? _orangeGradient
                : isToday
                ? LinearGradient(
                    colors: [_orange.withValues(alpha: 0.18), _surfaceLight],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  )
                : null,
            color: isSelected ? null : Colors.transparent,
            borderRadius: BorderRadius.circular(13),
            border: Border.all(
              color: isSelected
                  ? _lightOrange
                  : isToday
                  ? _orange
                  : hasTasks
                  ? _orange.withValues(alpha: 0.20)
                  : Colors.transparent,
              width: isSelected || isToday ? 1.3 : 0.8,
            ),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: _orange.withValues(alpha: 0.35),
                      blurRadius: 13,
                      spreadRadius: 1,
                    ),
                  ]
                : null,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AnimatedDefaultTextStyle(
                  duration: const Duration(milliseconds: 220),
                  style: TextStyle(
                    color: isSelected
                        ? _black
                        : isToday
                        ? _lightOrange
                        : _text,
                    fontSize: width < 500 ? 12 : 14,
                    fontWeight: isSelected || isToday
                        ? FontWeight.w900
                        : FontWeight.w700,
                  ),
                  child: Text('${date.day}'),
                ),
                const SizedBox(height: 5),
                SizedBox(
                  height: 6,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (hasCompleted)
                        _taskDot(isSelected ? _black : _completedColor),
                      if (hasCompleted && hasPending) const SizedBox(width: 3),
                      if (hasPending)
                        _taskDot(isSelected ? _deepOrange : _pendingColor),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _taskDot(Color color) {
    return Container(
      width: 5,
      height: 5,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.55),
            blurRadius: 5,
            spreadRadius: 0.5,
          ),
        ],
      ),
    );
  }

  Widget _calendarLegend() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _legendItem(_completedColor, 'Completed'),
        const SizedBox(width: 19),
        _legendItem(_pendingColor, 'Pending'),
        const SizedBox(width: 19),
        _legendItem(_lightOrange, 'Today'),
      ],
    );
  }

  Widget _legendItem(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(color: color.withValues(alpha: 0.4), blurRadius: 5),
            ],
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(
            color: _muted,
            fontSize: 9,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  Widget _sectionHeading(String title, IconData icon) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Row(
        children: [
          Icon(icon, color: _orange, size: 19),
          const SizedBox(width: 8),
          Text(
            title,
            style: const TextStyle(
              color: _lightOrange,
              fontSize: 12,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Container(height: 1, color: _orange.withValues(alpha: 0.2)),
          ),
        ],
      ),
    );
  }

  Widget _stats(double width, int total, int totalWorkload, int completed) {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: width < 500 ? 8 : 16,
        vertical: 8,
      ),
      child: Row(
        children: [
          Expanded(
            child: _circularStat('Tasks', '$total', Icons.checklist_rounded),
          ),
          Expanded(
            child: _circularStat(
              'Workload',
              formatMinutes(totalWorkload),
              Icons.schedule_rounded,
            ),
          ),
          Expanded(
            child: _circularStat(
              'Completed',
              '$completed',
              Icons.task_alt_rounded,
            ),
          ),
        ],
      ),
    );
  }

  Widget _circularStat(String title, String value, IconData icon) {
    return AspectRatio(
      aspectRatio: 1,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 5),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF302016), Color(0xFF170D09), Color(0xFF21140F)],
          ),
          shape: BoxShape.circle,
          border: Border.all(
            color: _orange.withValues(alpha: 0.65),
            width: 1.3,
          ),
          boxShadow: [
            BoxShadow(
              color: _orange.withValues(alpha: 0.10),
              blurRadius: 15,
              spreadRadius: 1,
            ),
          ],
        ),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(5),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, color: _lightOrange, size: 19),
                const SizedBox(height: 5),
                ShaderMask(
                  blendMode: BlendMode.srcIn,
                  shaderCallback: (bounds) {
                    return _orangeGradient.createShader(bounds);
                  },
                  child: Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 17,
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
                    color: _muted,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _taskCard(Todo task, double width) {
    final cardPadding = width < 500 ? 10.0 : 13.0;
    final titleSize = width < 500 ? 12.0 : 14.0;
    final smallSize = width < 500 ? 10.0 : 11.5;

    final progress = taskProgress(task).clamp(0.0, 1.0).toDouble();

    return Container(
      padding: EdgeInsets.all(cardPadding),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF2C1A12), Color(0xFF170D09)],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: task.done
              ? _lightOrange.withValues(alpha: 0.75)
              : _orange.withValues(alpha: 0.38),
          width: task.done ? 1.4 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: _orange.withValues(alpha: 0.07),
            blurRadius: 12,
            spreadRadius: 1,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  task.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: _text,
                    fontWeight: FontWeight.w900,
                    fontSize: titleSize,
                    decoration: task.done ? TextDecoration.lineThrough : null,
                    decorationColor: _lightOrange,
                  ),
                ),
              ),
              if (task.done)
                const Icon(
                  Icons.check_circle_rounded,
                  color: _lightOrange,
                  size: 17,
                ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(
                Icons.calendar_today_rounded,
                color: _orange,
                size: 12,
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  dateText(task.completionDate!),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: _muted, fontSize: smallSize),
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          Row(
            children: [
              const Icon(Icons.schedule_rounded, color: _orange, size: 13),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  formatMinutes(task.estimatedMinutes),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: _muted, fontSize: smallSize),
                ),
              ),
            ],
          ),
          const Spacer(),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              backgroundColor: const Color(0xFF382216),
              valueColor: const AlwaysStoppedAnimation<Color>(_orange),
            ),
          ),
          const SizedBox(height: 7),
          Row(
            children: [
              Icon(
                task.done ? Icons.check_circle_outline : Icons.pending_outlined,
                color: task.done ? _lightOrange : _orange,
                size: 14,
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  task.done ? 'COMPLETED' : 'PENDING',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: smallSize,
                    color: task.done ? _lightOrange : _orange,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              Text(
                '${(progress * 100).round()}%',
                style: TextStyle(
                  color: _muted,
                  fontSize: smallSize,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _emptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  colors: [Color(0xFF2C1A12), Color(0xFF170D09)],
                ),
                border: Border.all(color: _orange.withValues(alpha: 0.5)),
                boxShadow: [
                  BoxShadow(
                    color: _orange.withValues(alpha: 0.10),
                    blurRadius: 22,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: const Icon(
                Icons.event_busy_rounded,
                color: _lightOrange,
                size: 38,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'No tasks for this date',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _text,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 7),
            const Text(
              'Choose another date to view your tasks.',
              textAlign: TextAlign.center,
              style: TextStyle(color: _muted, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  String _formattedSelectedDate() {
    const shortMonths = [
      'JAN',
      'FEB',
      'MAR',
      'APR',
      'MAY',
      'JUN',
      'JUL',
      'AUG',
      'SEP',
      'OCT',
      'NOV',
      'DEC',
    ];

    return '${selected.day} ${shortMonths[selected.month - 1]} ${selected.year}';
  }
}
