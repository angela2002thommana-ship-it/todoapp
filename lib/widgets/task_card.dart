import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/todo.dart';
import '../providers/todo_provider.dart';
import 'hover_lift.dart';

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

  static const Color black = Color(0xFF100A07);
  static const Color surface = Color(0xFF1B100B);
  static const Color surfaceLight = Color(0xFF29180F);
  static const Color orange = Color(0xFFC96828);
  static const Color brightOrange = Color(0xFFE6A15A);
  static const Color lightOrange = Color(0xFFF0C18E);
  static const Color paleOrange = Color(0xFFF5E6D3);
  static const Color warmWhite = Color(0xFFFFF3E7);
  static const Color mutedWhite = Color(0xFFB9A28E);

  static const LinearGradient orangeGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFA94E1D), Color(0xFFC96828), Color(0xFFE6A15A)],
  );

  @override
  Widget build(BuildContext context) {
    final isDone = todo.done;

    final borderGradient = todo.pinned
        ? const LinearGradient(
            colors: [Color(0xFFE6A15A), Color(0xFFC96828), Color(0xFF8C431F)],
          )
        : todo.important
        ? const LinearGradient(
            colors: [Color(0xFFD99A5B), Color(0xFFA95A2A), Color(0xFF75401F)],
          )
        : isDone
        ? const LinearGradient(
            colors: [Color(0xFF72513A), Color(0xFF9A704D), Color(0xFF49301E)],
          )
        : const LinearGradient(
            colors: [Color(0xFF49301E), Color(0xFF9A542B), Color(0xFF49301E)],
          );

    return HoverLift(
      lift: 6,
      scale: 1.012,
      glowBlur: 18,
      glowSpread: 0.4,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOutCubic,
        width: double.infinity,
        decoration: BoxDecoration(
          gradient: borderGradient,
          borderRadius: BorderRadius.circular(19),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: isDone ? 0.055 : 0.13),
              blurRadius: 18,
              spreadRadius: 0.4,
              offset: const Offset(0, 6),
            ),
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.25),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        padding: const EdgeInsets.all(1.1),
        child: Material(
          color: black,
          borderRadius: BorderRadius.circular(18),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onDetails,
            splashColor: brightOrange.withValues(alpha: 0.06),
            highlightColor: brightOrange.withValues(alpha: 0.025),
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: isDone
                      ? const [
                          Color(0xFF241810),
                          Color(0xFF1C120D),
                          Color(0xFF140D09),
                        ]
                      : const [
                          Color(0xFF302016),
                          Color(0xFF21140F),
                          Color(0xFF170F0B),
                        ],
                ),
              ),
              child: Stack(
                children: [
                  Positioned(
                    top: -45,
                    right: -35,
                    child: Container(
                      width: 125,
                      height: 125,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: brightOrange.withValues(alpha: 0.045),
                      ),
                    ),
                  ),
                  Positioned(
                    top: -20,
                    right: 35,
                    child: Container(
                      width: 65,
                      height: 65,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: orange.withValues(alpha: 0.025),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    top: 0,
                    bottom: 0,
                    child: Container(
                      width: 3,
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Color(0xFFE6A15A),
                            Color(0xFFC96828),
                            Color(0xFF8C431F),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(11, 10, 10, 11),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final compact = constraints.maxWidth < 260;

                        return SingleChildScrollView(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _topRow(),
                              const SizedBox(height: 8),
                              AnimatedDefaultTextStyle(
                                duration: const Duration(milliseconds: 350),
                                curve: Curves.easeInOut,
                                style: TextStyle(
                                  color: isDone ? mutedWhite : warmWhite,
                                  fontSize: compact ? 12 : 14,
                                  height: 1.3,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.15,
                                  decoration: isDone
                                      ? TextDecoration.lineThrough
                                      : TextDecoration.none,
                                  decorationColor: brightOrange,
                                  decorationThickness: 1.5,
                                ),
                                child: Text(
                                  todo.title,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (todo.description.isNotEmpty) ...[
                                const SizedBox(height: 5),
                                Text(
                                  todo.description,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: compact ? 9 : 10,
                                    height: 1.45,
                                    color: mutedWhite.withValues(alpha: 0.9),
                                    fontWeight: FontWeight.w400,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 11),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: [_priorityTag(), _categoryTag()],
                              ),
                              const SizedBox(height: 11),
                              Container(
                                height: 1,
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      brightOrange.withValues(alpha: 0.25),
                                      brightOrange.withValues(alpha: 0.04),
                                      Colors.transparent,
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 9),
                              _dateRow(),
                              if (!todo.done) ...[
                                const SizedBox(height: 10),
                                _timerControls(context),
                              ],
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ],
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
  }) {
    return ShaderMask(
      shaderCallback: (bounds) {
        return orangeGradient.createShader(bounds);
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
          color: Colors.white,
        ),
      ),
    );
  }

  Widget _timerControls(BuildContext context) {
    return StreamBuilder<int>(
      stream: Stream<int>.periodic(const Duration(seconds: 1), (tick) => tick),
      builder: (context, snapshot) {
        final provider = context.read<TodoProvider>();
        final isRunning = todo.isTimerRunning;
        final elapsedSeconds = todo.elapsedWorkSeconds;
        final hasTrackedTime = todo.trackedSeconds > 0;

        return AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
          decoration: BoxDecoration(
            color: surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isRunning
                  ? brightOrange.withValues(alpha: 0.75)
                  : const Color(0xFF49301E),
              width: isRunning ? 1.1 : 0.8,
            ),
            boxShadow: isRunning
                ? [
                    BoxShadow(
                      color: brightOrange.withValues(alpha: 0.10),
                      blurRadius: 12,
                      spreadRadius: 0.5,
                    ),
                  ]
                : null,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    child: Icon(
                      isRunning ? Icons.timer_rounded : Icons.timer_outlined,
                      key: ValueKey(isRunning),
                      size: 16,
                      color: isRunning ? brightOrange : mutedWhite,
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Expanded(
                    child: Text(
                      'FOCUS TIME',
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.9,
                        color: mutedWhite,
                      ),
                    ),
                  ),
                  if (isRunning) ...[
                    Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        color: Color(0xFFE6A15A),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 5),
                    const Text(
                      'LIVE',
                      style: TextStyle(
                        color: brightOrange,
                        fontSize: 8,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(width: 7),
                  ],
                  _gradientText(
                    _formatDuration(elapsedSeconds),
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                  ),
                ],
              ),
              const SizedBox(height: 9),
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
                    const SizedBox(width: 7),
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
      height: 32,
      child: filled
          ? FilledButton.icon(
              onPressed: onPressed,
              icon: Icon(icon, size: 15),
              label: Text(
                label,
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                ),
              ),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 7),
                backgroundColor: orange,
                foregroundColor: warmWhite,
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
              label: Text(
                label,
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                ),
              ),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 7),
                foregroundColor: brightOrange,
                side: const BorderSide(color: Color(0xFF9A542B), width: 0.9),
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
        Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onToggle,
            borderRadius: BorderRadius.circular(30),
            child: Padding(
              padding: const EdgeInsets.all(3),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                transitionBuilder: (child, animation) {
                  return ScaleTransition(
                    scale: animation,
                    child: FadeTransition(opacity: animation, child: child),
                  );
                },
                child: Icon(
                  todo.done
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked_rounded,
                  key: ValueKey(todo.done),
                  size: 22,
                  color: todo.done ? brightOrange : lightOrange,
                ),
              ),
            ),
          ),
        ),
        const Spacer(),
        if (todo.important)
          const Padding(
            padding: EdgeInsets.only(right: 6),
            child: Icon(Icons.star_rounded, size: 18, color: Color(0xFFE6A15A)),
          ),
        if (todo.pinned)
          const Padding(
            padding: EdgeInsets.only(right: 6),
            child: Icon(Icons.push_pin_rounded, size: 15, color: brightOrange),
          ),
        SizedBox(
          width: 30,
          height: 30,
          child: PopupMenuButton<String>(
            padding: EdgeInsets.zero,
            tooltip: 'Task actions',
            color: const Color(0xFF21140F),
            elevation: 12,
            icon: const Icon(
              Icons.more_horiz_rounded,
              size: 22,
              color: brightOrange,
            ),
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
                color: const Color(0xFFD77B58),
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

  Widget _tag(String label, {required Color accent, required IconData icon}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.085),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: accent.withValues(alpha: 0.35), width: 0.8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 10, color: accent),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 8,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.55,
              color: accent,
            ),
          ),
        ],
      ),
    );
  }

  Widget _priorityTag() {
    final priority = todo.priority.name.toLowerCase();

    final Color accent;
    final IconData icon;

    switch (priority) {
      case 'high':
        accent = const Color(0xFFFF7043);
        icon = Icons.keyboard_double_arrow_up_rounded;
        break;
      case 'medium':
        accent = const Color(0xFFFFB347);
        icon = Icons.remove_rounded;
        break;
      case 'low':
        accent = const Color(0xFF8BC9A5);
        icon = Icons.keyboard_double_arrow_down_rounded;
        break;
      default:
        accent = lightOrange;
        icon = Icons.flag_outlined;
    }

    return _tag(priority.toUpperCase(), accent: accent, icon: icon);
  }

  Widget _categoryTag() {
    return _tag(
      todo.category.name.toUpperCase(),
      accent: const Color(0xFFFFC078),
      icon: Icons.sell_outlined,
    );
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
          const SizedBox(width: 6),
          Text(
            todo.done ? 'Completed' : 'No due date',
            style: const TextStyle(
              fontSize: 10,
              color: mutedWhite,
              fontWeight: FontWeight.w600,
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
        ? const Color(0xFFFF9A35)
        : const Color(0xFFFFC078);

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
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            '${dueDate.day}/${dueDate.month}/${dueDate.year}',
            style: TextStyle(
              fontSize: 10,
              color: dateColor,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        Flexible(
          child: Text(
            dateText,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontSize: 9,
              color: dateColor,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ],
    );
  }
}
