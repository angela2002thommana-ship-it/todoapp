import 'package:flutter/material.dart';

import 'hover_lift.dart';

const Color _surface = Color(0xFF101010);
const Color _deepOrange = Color(0xFFFF4500);
const Color _orange = Color(0xFFFF6A00);
const Color _lightOrange = Color(0xFFFFB347);
const Color _darkForeground = Color(0xFF241006);

const LinearGradient _orangeGradient = LinearGradient(
  colors: [_deepOrange, _orange, _lightOrange],
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
);

InputDecoration inputDecoration(String text, IconData icon) {
  return InputDecoration(
    labelText: text,
    labelStyle: const TextStyle(
      color: _lightOrange,
      fontWeight: FontWeight.w500,
    ),
    prefixIcon: ShaderMask(
      shaderCallback: (bounds) => _orangeGradient.createShader(bounds),
      child: Icon(icon, color: Colors.white),
    ),
    filled: true,
    fillColor: _surface,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(
        color: _orange.withValues(alpha: 0.55),
        width: 1.2,
      ),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: _lightOrange, width: 1.8),
    ),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: _orange),
    ),
  );
}

Widget sectionTitle(String text) {
  return Align(
    alignment: Alignment.centerLeft,
    child: Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: ShaderMask(
        shaderCallback: (bounds) => _orangeGradient.createShader(bounds),
        child: Text(
          text,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 25,
            color: Colors.white,
          ),
        ),
      ),
    ),
  );
}

Widget optionCard(
  String text,
  IconData icon,
  bool selected,
  VoidCallback onTap,
) {
  return HoverLift(
    lift: 8,
    scale: 1.035,
    glowBlur: 22,
    glowSpread: 1.5,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(15),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        decoration: BoxDecoration(
          gradient: selected ? _orangeGradient : null,
          color: selected ? null : _surface,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(
            color: selected ? _lightOrange : _orange.withValues(alpha: 0.5),
            width: selected ? 1.8 : 1.1,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: _orange.withValues(alpha: 0.25),
                    blurRadius: 12,
                    spreadRadius: 1,
                  ),
                ]
              : [],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 20, color: selected ? _darkForeground : _orange),
            const SizedBox(width: 6),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  text,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: selected ? _darkForeground : _lightOrange,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

Widget infoCard(String title, String value) {
  return HoverLift(
    lift: 7,
    scale: 1.025,
    glowBlur: 20,
    child: Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _orange.withValues(alpha: 0.5)),
        boxShadow: [
          BoxShadow(color: _orange.withValues(alpha: 0.08), blurRadius: 8),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          ShaderMask(
            shaderCallback: (bounds) => _orangeGradient.createShader(bounds),
            child: Text(
              title,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: _lightOrange,
            ),
          ),
        ],
      ),
    ),
  );
}

Widget statCard(
  String title,
  String value,
  IconData icon, {
  Color backgroundColor = const Color(0xFF101010),
  Color textColor = _darkForeground,
  Color iconColor = _darkForeground,
}) {
  return HoverLift(
    lift: 10,
    scale: 1.04,
    glowBlur: 26,
    child: Container(
      constraints: const BoxConstraints(minHeight: 90),
      decoration: BoxDecoration(
        gradient: _orangeGradient,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFFFD08A), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: _orange.withValues(alpha: 0.20),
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
                    Icon(icon, size: 21, color: iconColor),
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
                            color: textColor,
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
                            color: textColor,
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

Widget tag(String text, Color color) {
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
    decoration: BoxDecoration(
      color: _surface,
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: color.withValues(alpha: 0.65), width: 0.8),
    ),
    child: Text(
      text,
      style: TextStyle(fontSize: 10, color: color, fontWeight: FontWeight.bold),
    ),
  );
}
