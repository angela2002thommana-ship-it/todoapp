import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/todo.dart';
import '../providers/todo_provider.dart';
import 'hover_lift.dart';

class TaskCard extends StatelessWidget {
  final Todo todo;
  final bool isUpcoming;
  final bool showReorderHandle;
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
    this.isUpcoming = false,
    this.showReorderHandle = false,
    required this.color,
    required this.onToggle,
    required this.onEdit,
    required this.onDelete,
    required this.onDetails,
    required this.onTogglePin,
    required this.onToggleImportant,
  });

  static const double _timerSectionHeight = 91;

  LinearGradient _accentGradient(Color primary) {
    return LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        Color.lerp(primary, Colors.white, 0.22)!,
        primary,
        Color.lerp(primary, Colors.black, 0.22)!,
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = scheme.primary;
    final onSurface = scheme.onSurface;
    final muted = scheme.onSurfaceVariant;
    final cardSurface = scheme.surface;

    final elevatedSurface = Color.lerp(
      cardSurface,
      primary,
      isDark ? 0.10 : 0.045,
    )!;

    final accentGradient = _accentGradient(primary);
    final isDone = todo.done;

    final borderGradient = todo.pinned
        ? _accentGradient(primary)
        : todo.important
        ? LinearGradient(
            colors: [
              Color.lerp(primary, Colors.white, 0.28)!,
              primary,
              Color.lerp(primary, Colors.black, 0.18)!,
            ],
          )
        : isDone
        ? LinearGradient(
            colors: [
              scheme.outlineVariant,
              scheme.outline,
              scheme.outlineVariant,
            ],
          )
        : LinearGradient(
            colors: [
              scheme.outlineVariant,
              Color.lerp(primary, scheme.outline, 0.45)!,
              scheme.outlineVariant,
            ],
          );

    return _UpcomingTaskShimmer(
      enabled: isUpcoming,
      child: HoverLift(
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
                color: color.withValues(alpha: isDone ? 0.045 : 0.11),
                blurRadius: 18,
                spreadRadius: 0.4,
                offset: const Offset(0, 6),
              ),
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.22 : 0.055),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          padding: const EdgeInsets.all(1.1),
          child: Material(
            color: cardSurface,
            borderRadius: BorderRadius.circular(18),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onDetails,
              splashColor: primary.withValues(alpha: 0.07),
              highlightColor: primary.withValues(alpha: 0.035),
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: isDone
                        ? [
                            Color.lerp(
                              cardSurface,
                              onSurface,
                              isDark ? 0.055 : 0.025,
                            )!,
                            cardSurface,
                            Color.lerp(
                              cardSurface,
                              Colors.black,
                              isDark ? 0.035 : 0.0,
                            )!,
                          ]
                        : [
                            elevatedSurface,
                            cardSurface,
                            Color.lerp(
                              cardSurface,
                              primary,
                              isDark ? 0.035 : 0.018,
                            )!,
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
                          color: primary.withValues(
                            alpha: isDark ? 0.055 : 0.035,
                          ),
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
                          color: primary.withValues(alpha: 0.025),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 0,
                      top: 0,
                      bottom: 0,
                      child: Container(
                        width: 3,
                        decoration: BoxDecoration(gradient: accentGradient),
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
                                _topRow(context),

                                const SizedBox(height: 8),

                                AnimatedDefaultTextStyle(
                                  duration: const Duration(milliseconds: 350),
                                  curve: Curves.easeInOut,
                                  style: TextStyle(
                                    color: isDone ? muted : onSurface,
                                    fontSize: compact ? 12 : 14,
                                    height: 1.3,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.15,
                                    decoration: isDone
                                        ? TextDecoration.lineThrough
                                        : TextDecoration.none,
                                    decorationColor: primary,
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
                                      color: muted.withValues(alpha: 0.9),
                                      fontWeight: FontWeight.w400,
                                    ),
                                  ),
                                ],

                                const SizedBox(height: 11),

                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: [
                                    _priorityTag(context),
                                    _categoryTag(context),
                                  ],
                                ),

                                const SizedBox(height: 11),

                                Container(
                                  height: 1,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        primary.withValues(alpha: 0.25),
                                        primary.withValues(alpha: 0.04),
                                        Colors.transparent,
                                      ],
                                    ),
                                  ),
                                ),

                                const SizedBox(height: 9),

                                _dateRow(context),

                                // Fixed-height section for every task.
                                // Pending tasks show timer controls.
                                // Completed tasks show completion status.
                                const SizedBox(height: 10),

                                SizedBox(
                                  height: _timerSectionHeight,
                                  width: double.infinity,
                                  child: todo.done
                                      ? _completedTimerPlaceholder(context)
                                      : _timerControls(context),
                                ),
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
      ),
    );
  }

  Widget _completedTimerPlaceholder(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final primary = scheme.primary;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: BoxDecoration(
        color: Color.lerp(scheme.surface, primary, 0.055),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: scheme.outlineVariant, width: 0.8),
      ),
      child: Row(
        children: [
          Icon(Icons.check_circle_rounded, size: 16, color: primary),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              'TASK COMPLETED',
              style: TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.8,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
          Icon(Icons.verified_rounded, size: 17, color: primary),
        ],
      ),
    );
  }

  Widget _gradientText(
    BuildContext context,
    String text, {
    required double fontSize,
    FontWeight fontWeight = FontWeight.normal,
    int maxLines = 1,
  }) {
    final gradient = _accentGradient(Theme.of(context).colorScheme.primary);

    return ShaderMask(
      shaderCallback: gradient.createShader,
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
        final scheme = Theme.of(context).colorScheme;
        final primary = scheme.primary;
        final muted = scheme.onSurfaceVariant;
        final isRunning = todo.isTimerRunning;
        final elapsedSeconds = todo.elapsedWorkSeconds;
        final hasTrackedTime = todo.trackedSeconds > 0;

        return AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
          decoration: BoxDecoration(
            color: Color.lerp(scheme.surface, primary, 0.055),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isRunning
                  ? primary.withValues(alpha: 0.75)
                  : scheme.outlineVariant,
              width: isRunning ? 1.1 : 0.8,
            ),
            boxShadow: isRunning
                ? [
                    BoxShadow(
                      color: primary.withValues(alpha: 0.10),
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
                      color: isRunning ? primary : muted,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'FOCUS TIME',
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.9,
                        color: muted,
                      ),
                    ),
                  ),
                  if (isRunning) ...[
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: primary,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      'LIVE',
                      style: TextStyle(
                        color: primary,
                        fontSize: 8,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(width: 7),
                  ],
                  _gradientText(
                    context,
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
                      context: context,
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
                        context: context,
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
    required BuildContext context,
    required String label,
    required IconData icon,
    required bool filled,
    required VoidCallback onPressed,
  }) {
    final scheme = Theme.of(context).colorScheme;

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
                backgroundColor: scheme.primary,
                foregroundColor: scheme.onPrimary,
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
                foregroundColor: scheme.primary,
                side: BorderSide(
                  color: scheme.primary.withValues(alpha: 0.65),
                  width: 0.9,
                ),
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

  Widget _topRow(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final primary = scheme.primary;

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
                  color: todo.done ? primary : scheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
        ),
        const Spacer(),
        if (todo.important)
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: Icon(Icons.star_rounded, size: 18, color: primary),
          ),
        if (todo.pinned)
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: Icon(Icons.push_pin_rounded, size: 15, color: primary),
          ),
        if (showReorderHandle)
          Padding(
            padding: const EdgeInsets.only(right: 5),
            child: Tooltip(
              message: 'Long-press this task card to reorder',
              child: Icon(
                Icons.drag_indicator_rounded,
                size: 22,
                color: primary.withValues(alpha: 0.9),
              ),
            ),
          ),
        SizedBox(
          width: 30,
          height: 30,
          child: PopupMenuButton<String>(
            padding: EdgeInsets.zero,
            tooltip: 'Task actions',
            color: scheme.surface,
            elevation: 12,
            icon: Icon(Icons.more_horiz_rounded, size: 22, color: primary),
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
              _menuItem(
                context,
                'details',
                Icons.visibility_outlined,
                'View details',
              ),
              _menuItem(
                context,
                'toggle',
                todo.done
                    ? Icons.radio_button_unchecked
                    : Icons.check_circle_outline,
                todo.done ? 'Mark pending' : 'Mark complete',
              ),
              _menuItem(context, 'edit', Icons.edit_outlined, 'Edit task'),
              _menuItem(
                context,
                'pin',
                todo.pinned ? Icons.push_pin : Icons.push_pin_outlined,
                todo.pinned ? 'Unpin task' : 'Pin task',
              ),
              _menuItem(
                context,
                'important',
                todo.important ? Icons.star : Icons.star_border,
                todo.important ? 'Remove importance' : 'Mark important',
              ),
              _menuItem(
                context,
                'delete',
                Icons.delete_outline,
                'Delete task',
                color: Theme.of(context).colorScheme.error,
              ),
            ],
          ),
        ),
      ],
    );
  }

  PopupMenuItem<String> _menuItem(
    BuildContext context,
    String value,
    IconData icon,
    String title, {
    Color? color,
  }) {
    final scheme = Theme.of(context).colorScheme;

    return PopupMenuItem<String>(
      value: value,
      child: Row(
        children: [
          Icon(icon, size: 19, color: color ?? scheme.primary),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              title,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: scheme.onSurface, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tag(
    BuildContext context,
    String label, {
    required Color accent,
    required IconData icon,
  }) {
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

  Widget _priorityTag(BuildContext context) {
    final priority = todo.priority.name.toLowerCase();

    final Color accent;
    final IconData icon;

    switch (priority) {
      case 'high':
        accent = const Color(0xFFE35D4F);
        icon = Icons.keyboard_double_arrow_up_rounded;
        break;
      case 'medium':
        accent = const Color(0xFFD99A35);
        icon = Icons.remove_rounded;
        break;
      case 'low':
        accent = const Color(0xFF399B68);
        icon = Icons.keyboard_double_arrow_down_rounded;
        break;
      default:
        accent = Theme.of(context).colorScheme.primary;
        icon = Icons.flag_outlined;
    }

    return _tag(context, priority.toUpperCase(), accent: accent, icon: icon);
  }

  Widget _categoryTag(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;

    return _tag(
      context,
      todo.category.name.toUpperCase(),
      accent: primary,
      icon: Icons.sell_outlined,
    );
  }

  Widget _dateRow(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dueDate = todo.completionDate;

    if (dueDate == null) {
      return Row(
        children: [
          Icon(Icons.calendar_today_outlined, size: 12, color: scheme.primary),
          const SizedBox(width: 6),
          Text(
            todo.done ? 'Completed' : 'No due date',
            style: TextStyle(
              fontSize: 10,
              color: scheme.onSurfaceVariant,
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
        ? scheme.onSurfaceVariant
        : daysLeft < 0
        ? const Color(0xFFE35D4F)
        : daysLeft == 0
        ? const Color(0xFFD98A2B)
        : scheme.primary;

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

class _UpcomingTaskShimmer extends StatefulWidget {
  final bool enabled;
  final Widget child;

  const _UpcomingTaskShimmer({required this.enabled, required this.child});

  @override
  State<_UpcomingTaskShimmer> createState() => _UpcomingTaskShimmerState();
}

class _UpcomingTaskShimmerState extends State<_UpcomingTaskShimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );

    if (widget.enabled) {
      _controller.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant _UpcomingTaskShimmer oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.enabled && !oldWidget.enabled) {
      _controller.repeat();
    } else if (!widget.enabled && oldWidget.enabled) {
      _controller.stop();
      _controller.value = 0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.hardEdge,
      children: [
        widget.child,
        if (widget.enabled)
          Positioned.fill(
            child: IgnorePointer(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: AnimatedBuilder(
                  animation: _controller,
                  builder: (context, child) {
                    return CustomPaint(
                      painter: _UpcomingShimmerPainter(
                        progress: _controller.value,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _UpcomingShimmerPainter extends CustomPainter {
  final double progress;
  final Color color;

  const _UpcomingShimmerPainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final bandWidth = size.width * 0.65;
    final start = -bandWidth + (size.width + bandWidth) * progress;
    final rect = Rect.fromLTWH(start, 0, bandWidth, size.height);

    final paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: [
          Colors.transparent,
          color.withValues(alpha: 0.025),
          Colors.white.withValues(alpha: 0.105),
          color.withValues(alpha: 0.025),
          Colors.transparent,
        ],
        stops: const [0, 0.34, 0.5, 0.66, 1],
      ).createShader(rect);

    canvas.drawRect(Offset.zero & size, paint);
  }

  @override
  bool shouldRepaint(covariant _UpcomingShimmerPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.color != color;
  }
}
