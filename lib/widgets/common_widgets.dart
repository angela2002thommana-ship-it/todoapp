import 'package:flutter/material.dart';

import 'hover_lift.dart';

// --------------------------------------------------
// THEME COLOURS
// --------------------------------------------------

Color _primary(BuildContext? context) {
  if (context == null) return const Color(0xFFC96828);
  return Theme.of(context).colorScheme.primary;
}

Color _surface(BuildContext? context) {
  if (context == null) return const Color(0xFF101010);
  return Theme.of(context).colorScheme.surfaceContainerHighest;
}

Color _foreground(BuildContext? context) {
  if (context == null) return const Color(0xFFF5E6D3);
  return Theme.of(context).colorScheme.onSurface;
}

Color _mutedForeground(BuildContext? context) {
  if (context == null) return const Color(0xFFFFB347);
  return Theme.of(context).colorScheme.onSurfaceVariant;
}

double _contrastRatio(Color foreground, Color background) {
  final a = foreground.computeLuminance();
  final b = background.computeLuminance();

  final lighter = a > b ? a : b;
  final darker = a > b ? b : a;

  return (lighter + 0.05) / (darker + 0.05);
}

Color _bestTextColor(Color background) {
  const dark = Color(0xFF17120D);
  const light = Colors.white;

  return _contrastRatio(dark, background) >= _contrastRatio(light, background)
      ? dark
      : light;
}

LinearGradient _gradient(BuildContext? context) {
  final primary = _primary(context);

  final brightness = context == null
      ? Brightness.dark
      : Theme.of(context).brightness;

  final darker = brightness == Brightness.dark
      ? Color.lerp(primary, Colors.black, 0.18)!
      : Color.lerp(primary, Colors.white, 0.12)!;

  final lighter = brightness == Brightness.dark
      ? Color.lerp(primary, Colors.white, 0.18)!
      : Color.lerp(primary, Colors.black, 0.08)!;

  return LinearGradient(
    colors: [darker, primary, lighter],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}

// --------------------------------------------------
// INPUT DECORATION
// --------------------------------------------------

InputDecoration inputDecoration(
  String text,
  IconData icon, {
  BuildContext? context,
}) {
  final primary = _primary(context);
  final foreground = _foreground(context);
  final surface = _surface(context);
  final muted = _mutedForeground(context);
  final gradient = _gradient(context);

  return InputDecoration(
    labelText: text,
    labelStyle: TextStyle(color: muted, fontWeight: FontWeight.w500),
    prefixIcon: ShaderMask(
      shaderCallback: (bounds) => gradient.createShader(bounds),
      child: const Icon(Icons.circle, color: Colors.white),
    ),
    filled: true,
    fillColor: surface,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(
        color: primary.withValues(alpha: 0.45),
        width: 1.2,
      ),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: primary, width: 1.8),
    ),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: primary),
    ),
    hintStyle: TextStyle(color: foreground.withValues(alpha: 0.65)),
  );
}

// --------------------------------------------------
// SECTION TITLE
// --------------------------------------------------

Widget sectionTitle(String text, {BuildContext? context}) {
  final foreground = _foreground(context);
  final primary = _primary(context);

  return Align(
    alignment: Alignment.centerLeft,
    child: Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 24,
            decoration: BoxDecoration(
              color: primary,
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 25,
                color: foreground,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

// --------------------------------------------------
// FILTER / SORT / CATEGORY OPTION CARD
// --------------------------------------------------

Widget optionCard(
  String text,
  IconData icon,
  bool selected,
  VoidCallback onTap, {
  BuildContext? context,
}) {
  final primary = _primary(context);
  final surface = _surface(context);
  final foreground = _foreground(context);
  final gradient = _gradient(context);

  final selectedText = _bestTextColor(primary);

  final scheme = context == null ? null : Theme.of(context).colorScheme;

  final unselectedBorder =
      scheme?.outlineVariant ?? primary.withValues(alpha: 0.35);

  final unselectedIcon = _contrastRatio(primary, surface) >= 3
      ? primary
      : foreground;

  return HoverLift(
    lift: 8,
    scale: 1.035,
    glowBlur: 22,
    glowSpread: 1.5,
    child: Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(15),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
          decoration: BoxDecoration(
            gradient: selected ? gradient : null,
            color: selected ? null : surface,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(
              color: selected ? primary : unselectedBorder,
              width: selected ? 1.8 : 1.1,
            ),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: primary.withValues(alpha: 0.22),
                      blurRadius: 12,
                      spreadRadius: 1,
                    ),
                  ]
                : [],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 20,
                color: selected ? selectedText : unselectedIcon,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      text,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: selected ? selectedText : foreground,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

// --------------------------------------------------
// INFORMATION CARD
// --------------------------------------------------

Widget infoCard(String title, String value, {BuildContext? context}) {
  final primary = _primary(context);
  final foreground = _foreground(context);
  final surface = _surface(context);

  return HoverLift(
    lift: 7,
    scale: 1.025,
    glowBlur: 20,
    child: Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: primary.withValues(alpha: 0.5)),
        boxShadow: [
          BoxShadow(color: primary.withValues(alpha: 0.08), blurRadius: 8),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: foreground,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontWeight: FontWeight.bold, color: foreground),
          ),
        ],
      ),
    ),
  );
}

// --------------------------------------------------
// STAT CARD
// --------------------------------------------------

Widget statCard(
  String title,
  String value,
  IconData icon, {
  Color backgroundColor = const Color(0xFF101010),
  Color? textColor,
  Color? iconColor,
  BuildContext? context,
}) {
  final primary = _primary(context);
  final gradient = _gradient(context);

  final effectiveTextColor = textColor ?? _bestTextColor(primary);
  final effectiveIconColor = iconColor ?? effectiveTextColor;

  return HoverLift(
    lift: 10,
    scale: 1.04,
    glowBlur: 26,
    child: Container(
      constraints: const BoxConstraints(minHeight: 90),
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: Color.lerp(primary, Colors.white, 0.35)!,
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: primary.withValues(alpha: 0.20),
            blurRadius: 12,
            spreadRadius: 1,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(17),
        child: Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            Positioned(
              top: -24,
              right: -18,
              child: Container(
                width: 85,
                height: 85,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: backgroundColor.withValues(alpha: 0.10),
                ),
              ),
            ),
            Positioned(
              bottom: -35,
              left: -20,
              child: Container(
                width: 90,
                height: 90,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.10),
                ),
              ),
            ),
            Positioned.fill(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(icon, size: 21, color: effectiveIconColor),
                    const SizedBox(height: 1),
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          value,
                          maxLines: 1,
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            color: effectiveTextColor,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 1),
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          title,
                          maxLines: 1,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: effectiveTextColor,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

// --------------------------------------------------
// TAG
// --------------------------------------------------

Widget tag(String text, Color color, {BuildContext? context}) {
  final surface = _surface(context);
  final foreground = _foreground(context);

  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
    decoration: BoxDecoration(
      color: surface,
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: color.withValues(alpha: 0.65), width: 0.8),
    ),
    child: Text(
      text,
      style: TextStyle(
        fontSize: 10,
        color: _contrastRatio(color, surface) >= 3 ? color : foreground,
        fontWeight: FontWeight.bold,
      ),
    ),
  );
}
