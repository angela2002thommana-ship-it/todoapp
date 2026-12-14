import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // Default Espresso theme colors.
  // Theme-dependent widgets should use Theme.of(context).colorScheme.
  static const Color primary = Color(0xFFC96828);
  static const Color background = Color(0xFF120B08);
  static const Color button = Color(0xFFE66A00);
  static const Color lightPrimary = Color(0xFFE6A15A);

  // Default task card colors.
  static const List<Color> taskColors = [
    Color(0xFFED8E22),
    Color(0xFFEF9134),
    Color(0xFFECAC5D),
    Color(0xFFF9D298),
  ];

  // Semantic colors: consistent across all app themes.
  static const Color success = Color(0xFF2EAD65);
  static const Color warning = Color(0xFFE5A000);
  static const Color error = Color(0xFFE53935);

  // Common neutral colors.
  static const Color white = Color(0xFFFFFFFF);
  static const Color black = Color(0xFF000000);
  static const Color transparent = Color(0x00000000);
}
