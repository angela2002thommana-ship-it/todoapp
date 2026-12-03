import 'dart:math' as math;

import 'package:flutter/material.dart';

class PiePainter extends CustomPainter {
  final double done;
  final double remaining;

  const PiePainter(this.done, this.remaining);

  static const Color _deepOrange = Color(0xFFFF4500);
  static const Color _orange = Color(0xFFFF6A00);
  static const Color _lightOrange = Color(0xFFFFB347);
  static const Color _background = Color(0xFF050505);
  static const Color _surface = Color(0xFF191919);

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

    final backgroundPaint = Paint()
      ..color = _surface
      ..style = PaintingStyle.fill;

    canvas.drawCircle(center, radius, backgroundPaint);

    if (total <= 0) {
      final centerPaint = Paint()..color = _background;

      canvas.drawCircle(center, radius * 0.60, centerPaint);
      return;
    }

    final progress = (done / total).clamp(0.0, 1.0);
    final angle = progress * 2 * math.pi;

    final completedPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [_deepOrange, _orange, _lightOrange, _orange, _deepOrange],
      ).createShader(rect);

    if (angle > 0) {
      canvas.drawArc(rect, -math.pi / 2, angle, true, completedPaint);
    }

    final remainingPaint = Paint()..color = const Color(0xFF302019);

    if (angle < 2 * math.pi) {
      canvas.drawArc(
        rect,
        -math.pi / 2 + angle,
        2 * math.pi - angle,
        true,
        remainingPaint,
      );
    }

    final centerPaint = Paint()..color = _background;

    canvas.drawCircle(center, radius * 0.60, centerPaint);

    final centerBorderPaint = Paint()
      ..color = _orange.withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    canvas.drawCircle(center, radius * 0.60, centerBorderPaint);
  }

  @override
  bool shouldRepaint(covariant PiePainter oldDelegate) {
    return oldDelegate.done != done || oldDelegate.remaining != remaining;
  }
}
