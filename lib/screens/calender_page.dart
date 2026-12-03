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

  static const Color _background = Color(0xFF050505);
  static const Color _deepOrange = Color(0xFFFF4500);
  static const Color _orange = Color(0xFFFF6A00);
  static const Color _lightOrange = Color(0xFFFFB347);
  static const Color _black = Colors.black;

  static const LinearGradient _orangeGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [_deepOrange, _orange, _lightOrange],
  );

  List<Todo> get selectedTasks {
    return widget.todos.where((todo) {
      final date = todo.completionDate;

      return date != null &&
          date.year == selected.year &&
          date.month == selected.month &&
          date.day == selected.day;
    }).toList();
  }

  Color? get _mutedOrange => null;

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
          shaderCallback: (bounds) => _orangeGradient.createShader(bounds),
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
                        color: Colors.white70,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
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
    return Container(
      margin: EdgeInsets.fromLTRB(
        width < 500 ? 10 : 16,
        8,
        width < 500 ? 10 : 16,
        12,
      ),
      padding: EdgeInsets.symmetric(
        horizontal: width < 500 ? 6 : 16,
        vertical: 12,
      ),
      decoration: BoxDecoration(
        gradient: _orangeGradient,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _lightOrange, width: 1.5),
        boxShadow: const [
          BoxShadow(color: Color(0x55FF6A00), blurRadius: 22, spreadRadius: 2),
        ],
      ),
      child: Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(
            primary: _deepOrange,
            onPrimary: _black,
            secondary: _orange,
            onSecondary: _black,
            surface: _lightOrange,
            onSurface: _black,
          ),
          iconTheme: const IconThemeData(color: _black),
          textTheme: Theme.of(context).textTheme
              .apply(bodyColor: _black, displayColor: _black),
          datePickerTheme: DatePickerThemeData(
            backgroundColor: Colors.transparent,
            headerBackgroundColor: Colors.transparent,
            headerForegroundColor: _black,
            weekdayStyle: const TextStyle(
              color: _black,
              fontWeight: FontWeight.w900,
              fontSize: 12,
            ),
            dayForegroundColor: WidgetStateProperty.resolveWith((states) {
              return _black;
            }),
            dayBackgroundColor: WidgetStateProperty.resolveWith((states) {
              if (states.contains(WidgetState.selected)) {
                return _lightOrange;
              }
              return Colors.transparent;
            }),
            dayShape: WidgetStateProperty.resolveWith<OutlinedBorder?>((
              states,
            ) {
              if (states.contains(WidgetState.selected)) {
                return const CircleBorder(
                  side: BorderSide(color: _black, width: 2),
                );
              }

              return const CircleBorder();
            }),
            todayForegroundColor: const WidgetStatePropertyAll(_black),
            todayBackgroundColor: const WidgetStatePropertyAll(
              Color(0x33FFFFFF),
            ),
            todayBorder: const BorderSide(color: _black, width: 1.5),
            yearForegroundColor: const WidgetStatePropertyAll(_black),
            surfaceTintColor: Colors.transparent,
          ),
        ),
        child: CalendarDatePicker(
          key: ValueKey('${selected.year}-${selected.month}'),
          initialDate: selected,
          currentDate: DateUtils.dateOnly(DateTime.now()),
          firstDate: DateTime(2020),
          lastDate: DateTime(2100),
          onDateChanged: (date) {
            setState(() {
              selected = DateUtils.dateOnly(date);
            });
          },
        ),
      ),
    );
  }

  Widget _sectionHeading(String title, IconData icon) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Row(
        children: [
          const Icon(Icons.analytics_outlined, color: _orange, size: 19),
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
            colors: [Color(0xFF211208), Color(0xFF0B0B0B), Color(0xFF160D07)],
          ),
          shape: BoxShape.circle,
          border: Border.all(color: const Color(0xCCFF6A00), width: 1.4),
          boxShadow: const [
            BoxShadow(
              color: Color(0x33FF6A00),
              blurRadius: 14,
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
                Icon(icon, color: _orange, size: 19),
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
                    color: Colors.white70,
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

    final progress = taskProgress(task).clamp(0.0, 1.0);

    return Container(
      padding: EdgeInsets.all(cardPadding),
      decoration: BoxDecoration(
        color: const Color(0xFF0D0D0D),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: task.done ? _lightOrange : const Color(0xAA9B4815),
          width: task.done ? 1.6 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: task.done
                ? const Color(0x22FFB347)
                : const Color(0x22FF6A00),
            blurRadius: 12,
            spreadRadius: 1,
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
                    color: _lightOrange,
                    fontWeight: FontWeight.w900,
                    fontSize: titleSize,
                    decoration: task.done ? TextDecoration.lineThrough : null,
                    decorationColor: _orange,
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
                  style: TextStyle(color: Colors.white70, fontSize: smallSize),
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
                  style: TextStyle(color: Colors.white70, fontSize: smallSize),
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
              backgroundColor: const Color(0xFF51270F),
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
                  color: _mutedOrange,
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
                color: const Color(0xFF1B1008),
                border: Border.all(color: const Color(0xAAFF6A00)),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x33FF6A00),
                    blurRadius: 22,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: const Icon(
                Icons.event_busy_rounded,
                color: _orange,
                size: 38,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'No tasks for this date',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _lightOrange,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 7),
            const Text(
              'Choose another date to view your tasks.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white60, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  String _formattedSelectedDate() {
    const months = [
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

    return '${selected.day} ${months[selected.month - 1]} ${selected.year}';
  }
}
