import 'dart:math' as math;

import 'package:flutter/material.dart';

class PiePainter extends CustomPainter {
  final double done;
  final double remaining;

  final Color primary;
  final Color secondary;
  final Color background;
  final Color surface;
  final Color remainingColor;

  const PiePainter(
    this.done,
    this.remaining, {
    required this.primary,
    required this.secondary,
    required this.background,
    required this.surface,
    required this.remainingColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final total = done + remaining;

    final diameter = size.shortestSide * 0.90;
    final radius = diameter / 2;
    final center = size.center(Offset.zero);

    final rect = Rect.fromCenter(
      center: center,
      width: diameter,
      height: diameter,
    );

    // Outer pie chart surface.
    final backgroundPaint = Paint()
      ..color = surface
      ..style = PaintingStyle.fill;

    canvas.drawCircle(center, radius, backgroundPaint);

    // Empty state.
    if (total <= 0) {
      final centerPaint = Paint()..color = background;
      canvas.drawCircle(center, radius * 0.60, centerPaint);
      return;
    }

    final progress = (done / total).clamp(0.0, 1.0);
    final angle = progress * 2 * math.pi;

    // Completed section.
    final completedPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          primary,
          secondary,
          Color.lerp(primary, secondary, 0.5)!,
          secondary,
          primary,
        ],
      ).createShader(rect);

    if (angle > 0) {
      canvas.drawArc(rect, -math.pi / 2, angle, true, completedPaint);
    }

    // Remaining section.
    final remainingPaint = Paint()..color = remainingColor;

    if (angle < 2 * math.pi) {
      canvas.drawArc(
        rect,
        -math.pi / 2 + angle,
        2 * math.pi - angle,
        true,
        remainingPaint,
      );
    }

    // Inner circle.
    final centerPaint = Paint()..color = background;

    canvas.drawCircle(center, radius * 0.60, centerPaint);

    // Inner circle border.
    final centerBorderPaint = Paint()
      ..color = primary.withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    canvas.drawCircle(center, radius * 0.60, centerBorderPaint);
  }

  @override
  bool shouldRepaint(covariant PiePainter oldDelegate) {
    return oldDelegate.done != done ||
        oldDelegate.remaining != remaining ||
        oldDelegate.primary != primary ||
        oldDelegate.secondary != secondary ||
        oldDelegate.background != background ||
        oldDelegate.surface != surface ||
        oldDelegate.remainingColor != remainingColor;
  }
}
