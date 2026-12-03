import 'package:flutter/material.dart';

const Color _black = Color(0xFF050505);
const Color _surface = Color(0xFF101010);
const Color _deepOrange = Color(0xFFFF4500);
const Color _orange = Color(0xFFFF6A00);
const Color _lightOrange = Color(0xFFFFB347);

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
  return InkWell(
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
          Icon(icon, size: 20, color: selected ? _black : _orange),
          const SizedBox(width: 6),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                text,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: selected ? _black : _lightOrange,
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

Widget infoCard(String title, String value) {
  return Container(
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
  );
}

Widget statCard(
  String title,
  String value,
  IconData icon, {
  Color backgroundColor = const Color(0xFF101010),
  Color textColor = _lightOrange,
  Color iconColor = _orange,
}) {
  return Container(
    decoration: BoxDecoration(
      color: _black,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: _orange.withValues(alpha: 0.55), width: 1.2),
      boxShadow: [
        BoxShadow(
          color: _orange.withValues(alpha: 0.10),
          blurRadius: 10,
          spreadRadius: 1,
        ),
      ],
    ),
    child: Padding(
      padding: const EdgeInsets.all(6),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: ShaderMask(
                shaderCallback: (bounds) =>
                    _orangeGradient.createShader(bounds),
                child: Icon(icon, size: 27, color: Colors.white),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: ShaderMask(
                shaderCallback: (bounds) =>
                    _orangeGradient.createShader(bounds),
                child: Text(
                  value,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: textColor,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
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
