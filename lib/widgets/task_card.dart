import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/todo.dart';
import '../providers/todo_provider.dart';

class TaskCard extends StatelessWidget {
  final Todo todo;
  final Color color;
  final VoidCallback onToggle;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onDetails;
  final VoidCallback onTogglePin;
  final VoidCallback onToggleImportant;

  const TaskCard({
    super.key,
    required this.todo,
    required this.color,
    required this.onToggle,
    required this.onEdit,
    required this.onDelete,
    required this.onDetails,
    required this.onTogglePin,
    required this.onToggleImportant,
  });

  static const Color black = Color(0xFF080808);
  static const Color darkBlack = Color(0xFF111111);
  static const Color orange = Color(0xFFFF6A00);
  static const Color brightOrange = Color(0xFFFF9A35);
  static const Color lightOrange = Color(0xFFFFC078);
  static const Color paleOrange = Color(0xFFFFD8A8);

  static const LinearGradient orangeGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFFFF4D00),
      Color(0xFFFF7900),
      Color(0xFFFFA32B),
      Color(0xFFFFD08A),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final isDone = todo.done;

    final borderGradient = todo.pinned
        ? const LinearGradient(
            colors: [Color(0xFFFFD08A), Color(0xFFFF6A00), Color(0xFFFFB347)],
          )
        : todo.important
        ? const LinearGradient(
            colors: [Color(0xFFFFC078), Color(0xFFFF7900), Color(0xFFFF4D00)],
          )
        : isDone
        ? const LinearGradient(
            colors: [Color(0xFFB87333), Color(0xFFFF9A35), Color(0xFF8C430F)],
          )
        : orangeGradient;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: borderGradient,
        borderRadius: BorderRadius.circular(19),
        boxShadow: [
          BoxShadow(
            color: orange.withValues(alpha: 0.16),
            blurRadius: 12,
            spreadRadius: 1,
          ),
        ],
      ),
      padding: const EdgeInsets.all(1.5),
      child: Material(
        color: black,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onDetails,
          child: Container(
            width: double.infinity,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF111111),
                  Color(0xFF080808),
                  Color(0xFF15100C),
                ],
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _topRow(),
                    const SizedBox(height: 5),
                    _gradientText(
                      todo.title,
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      maxLines: 2,
                      lineThrough: isDone,
                    ),
                    if (todo.description.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        todo.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 10,
                          height: 1.2,
                          color: lightOrange,
                        ),
                      ),
                    ],
                    const SizedBox(height: 7),
                    Wrap(
                      spacing: 4,
                      runSpacing: 4,
                      children: [_priorityTag(), _categoryTag()],
                    ),
                    const SizedBox(height: 7),
                    _dateRow(),
                    if (!todo.done) ...[
                      const SizedBox(height: 8),
                      _timerControls(context),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _gradientText(
    String text, {
    required double fontSize,
    FontWeight fontWeight = FontWeight.normal,
    int maxLines = 1,
    bool lineThrough = false,
  }) {
    return ShaderMask(
      shaderCallback: (bounds) {
        return (lineThrough
                ? const LinearGradient(
                    colors: [Color(0xFFB87333), Color(0xFF8C430F)],
                  )
                : orangeGradient)
            .createShader(bounds);
      },
      blendMode: BlendMode.srcIn,
      child: Text(
        text,
        maxLines: maxLines,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: fontSize,
          height: 1.15,
          fontWeight: fontWeight,
          decoration: lineThrough ? TextDecoration.lineThrough : null,
          color: Colors.white,
        ),
      ),
    );
  }

  Widget _timerControls(BuildContext context) {
    return StreamBuilder<int>(
      stream: Stream<int>.periodic(const Duration(seconds: 1), (tick) => tick),
      builder: (context, snapshot) {
        final provider = context.watch<TodoProvider>();
        final isRunning = todo.isTimerRunning;
        final elapsedSeconds = todo.elapsedWorkSeconds;
        final hasTrackedTime = todo.trackedSeconds > 0;

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
          decoration: BoxDecoration(
            color: const Color(0xFF17100B),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isRunning ? brightOrange : const Color(0xFF69330F),
              width: 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.timer_outlined,
                    size: 16,
                    color: isRunning ? lightOrange : brightOrange,
                  ),
                  const SizedBox(width: 5),
                  const Expanded(
                    child: Text(
                      'Focus time',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: lightOrange,
                      ),
                    ),
                  ),
                  _gradientText(
                    _formatDuration(elapsedSeconds),
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ],
              ),
              const SizedBox(height: 7),
              Row(
                children: [
                  Expanded(
                    child: _timerButton(
                      label: isRunning
                          ? 'Pause'
                          : hasTrackedTime
                          ? 'Resume'
                          : 'Start',
                      icon: isRunning
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                      filled: true,
                      onPressed: () {
                        if (isRunning) {
                          provider.pauseTimer(todo);
                        } else if (hasTrackedTime) {
                          provider.resumeTimer(todo);
                        } else {
                          provider.startTimer(todo);
                        }
                      },
                    ),
                  ),
                  if (isRunning) ...[
                    const SizedBox(width: 6),
                    Expanded(
                      child: _timerButton(
                        label: 'Complete',
                        icon: Icons.check_rounded,
                        filled: false,
                        onPressed: () {
                          provider.completeTodo(todo);
                        },
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _timerButton({
    required String label,
    required IconData icon,
    required bool filled,
    required VoidCallback onPressed,
  }) {
    return SizedBox(
      height: 30,
      child: filled
          ? FilledButton.icon(
              onPressed: onPressed,
              icon: Icon(icon, size: 15),
              label: Text(label, style: const TextStyle(fontSize: 10)),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 7),
                backgroundColor: orange,
                foregroundColor: black,
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(9),
                ),
              ),
            )
          : OutlinedButton.icon(
              onPressed: onPressed,
              icon: Icon(icon, size: 15),
              label: Text(label, style: const TextStyle(fontSize: 10)),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 7),
                foregroundColor: lightOrange,
                side: const BorderSide(color: brightOrange, width: 1),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(9),
                ),
              ),
            ),
    );
  }

  String _formatDuration(int totalSeconds) {
    final hours = totalSeconds ~/ 3600;
    final minutes = (totalSeconds % 3600) ~/ 60;
    final seconds = totalSeconds % 60;

    if (hours > 0) {
      return '${hours.toString().padLeft(2, '0')}:'
          '${minutes.toString().padLeft(2, '0')}:'
          '${seconds.toString().padLeft(2, '0')}';
    }

    return '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
  }

  Widget _topRow() {
    return Row(
      children: [
        IconButton(
          onPressed: onToggle,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
          icon: Icon(
            todo.done ? Icons.check_circle : Icons.radio_button_unchecked,
            size: 21,
            color: todo.done ? brightOrange : lightOrange,
          ),
          tooltip: todo.done ? 'Mark pending' : 'Mark complete',
        ),
        const Spacer(),
        if (todo.important)
          const Padding(
            padding: EdgeInsets.only(right: 4),
            child: Icon(Icons.star, size: 20, color: Color(0xFFFFC078)),
          ),
        if (todo.pinned)
          const Padding(
            padding: EdgeInsets.only(right: 4),
            child: Icon(Icons.push_pin, size: 15, color: brightOrange),
          ),
        SizedBox(
          width: 28,
          height: 28,
          child: PopupMenuButton<String>(
            padding: EdgeInsets.zero,
            tooltip: 'Task actions',
            color: const Color(0xFF17100B),
            icon: const Icon(Icons.more_vert, size: 20, color: brightOrange),
            onSelected: (action) {
              switch (action) {
                case 'details':
                  onDetails();
                  break;
                case 'toggle':
                  onToggle();
                  break;
                case 'edit':
                  onEdit();
                  break;
                case 'pin':
                  onTogglePin();
                  break;
                case 'important':
                  onToggleImportant();
                  break;
                case 'delete':
                  onDelete();
                  break;
              }
            },
            itemBuilder: (context) => [
              _menuItem('details', Icons.visibility_outlined, 'View details'),
              _menuItem(
                'toggle',
                todo.done
                    ? Icons.radio_button_unchecked
                    : Icons.check_circle_outline,
                todo.done ? 'Mark pending' : 'Mark complete',
              ),
              _menuItem('edit', Icons.edit_outlined, 'Edit task'),
              _menuItem(
                'pin',
                todo.pinned ? Icons.push_pin : Icons.push_pin_outlined,
                todo.pinned ? 'Unpin task' : 'Pin task',
              ),
              _menuItem(
                'important',
                todo.important ? Icons.star : Icons.star_border,
                todo.important ? 'Remove importance' : 'Mark important',
              ),
              _menuItem(
                'delete',
                Icons.delete_outline,
                'Delete task',
                color: const Color(0xFFFF7043),
              ),
            ],
          ),
        ),
      ],
    );
  }

  PopupMenuItem<String> _menuItem(
    String value,
    IconData icon,
    String title, {
    Color? color,
  }) {
    return PopupMenuItem<String>(
      value: value,
      child: Row(
        children: [
          Icon(icon, size: 19, color: color ?? brightOrange),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              title,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: paleOrange, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tag(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0xFF1C120B),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: const Color(0xFF91440F), width: 0.8),
      ),
      child: ShaderMask(
        shaderCallback: (bounds) => orangeGradient.createShader(bounds),
        blendMode: BlendMode.srcIn,
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 8,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.4,
            color: Colors.white,
          ),
        ),
      ),
    );
  }

  Widget _priorityTag() {
    return _tag(todo.priority.name.toUpperCase());
  }

  Widget _categoryTag() {
    return _tag(todo.category.name.toUpperCase());
  }

  Widget _dateRow() {
    final dueDate = todo.completionDate;

    if (dueDate == null) {
      return Row(
        children: [
          const Icon(
            Icons.calendar_today_outlined,
            size: 12,
            color: brightOrange,
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Text(
              todo.done ? 'Completed' : 'No due date',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 10,
                color: lightOrange,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      );
    }

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final dueDay = DateTime(dueDate.year, dueDate.month, dueDate.day);

    final daysLeft = dueDay.difference(today).inDays;

    final dateColor = todo.done
        ? const Color(0xFFB87333)
        : daysLeft < 0
        ? const Color(0xFFFF7043)
        : daysLeft == 0
        ? const Color(0xFFFF6A00)
        : const Color(0xFFFFB347);

    final dateText = todo.done
        ? 'Completed'
        : daysLeft < 0
        ? '${daysLeft.abs()}d overdue'
        : daysLeft == 0
        ? 'Due today'
        : '$daysLeft days left';

    return Row(
      children: [
        Icon(Icons.calendar_today_outlined, size: 12, color: dateColor),
        const SizedBox(width: 4),
        Expanded(
          child: Text(
            '${dueDate.day}/${dueDate.month}/${dueDate.year}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10,
              color: dateColor,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(width: 3),
        Flexible(
          child: Text(
            dateText,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontSize: 9,
              color: dateColor,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }
}
