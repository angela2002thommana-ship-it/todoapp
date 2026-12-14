import 'package:flutter/material.dart';

class HoverLift extends StatefulWidget {
  final Widget child;
  final double lift;
  final double scale;
  final double glowBlur;
  final double glowSpread;

  // Optional custom glow colour.
  // If null, the selected app theme's primary colour is used.
  final Color? glowColor;

  final Duration duration;
  final Curve curve;
  final BorderRadius? borderRadius;
  final bool enabled;

  const HoverLift({
    super.key,
    required this.child,
    this.lift = 9,
    this.scale = 1.04,
    this.glowBlur = 26,
    this.glowSpread = 1.5,
    this.glowColor,
    this.duration = const Duration(milliseconds: 240),
    this.curve = Curves.easeOutCubic,
    this.borderRadius,
    this.enabled = true,
  });

  @override
  State<HoverLift> createState() => _HoverLiftState();
}

class _HoverLiftState extends State<HoverLift> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final bool active = widget.enabled && _hovered;

    // Automatically follows the currently selected app theme.
    final Color effectiveGlowColor =
        widget.glowColor ?? Theme.of(context).colorScheme.primary;

    return MouseRegion(
      onEnter: (_) {
        if (widget.enabled && !_hovered) {
          setState(() {
            _hovered = true;
          });
        }
      },
      onExit: (_) {
        if (_hovered) {
          setState(() {
            _hovered = false;
          });
        }
      },
      child: AnimatedContainer(
        duration: widget.duration,
        curve: widget.curve,
        transform: Matrix4.identity()
          ..translateByDouble(0.0, active ? -widget.lift : 0.0, 0.0, 1.0)
          ..scaleByDouble(
            active ? widget.scale : 1.0,
            active ? widget.scale : 1.0,
            1.0,
            1.0,
          ),
        transformAlignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: widget.borderRadius,
          boxShadow: active
              ? [
                  BoxShadow(
                    color: effectiveGlowColor.withValues(alpha: 0.42),
                    blurRadius: widget.glowBlur,
                    spreadRadius: widget.glowSpread,
                    offset: const Offset(0, 6),
                  ),
                ]
              : [],
        ),
        child: widget.child,
      ),
    );
  }
}
