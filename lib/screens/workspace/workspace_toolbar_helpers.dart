import 'package:flutter/material.dart';

Widget toolbarIcon(IconData icon, String tooltip, VoidCallback onPressed,
    {Color? color, int? badge, bool isMobile = false}) {
  return Padding(
    padding: const EdgeInsets.only(left: 2),
    child: Stack(
      children: [
        IconButton(
          onPressed: onPressed,
          icon: Icon(icon, size: 18, color: color ?? Colors.white70),
          tooltip: tooltip,
          constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
          padding: EdgeInsets.zero,
        ),
        if (badge != null && badge > 0)
          Positioned(
            top: 2,
            right: 2,
            child: Container(
              padding: const EdgeInsets.all(2),
              constraints: const BoxConstraints(minWidth: 14),
              decoration:
                  const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
              child: Text('$badge',
                  style: const TextStyle(fontSize: 8, color: Colors.white),
                  textAlign: TextAlign.center),
            ),
          ),
      ],
    ),
  );
}

double snapToGrid(double value, double gridSize, bool enabled) {
  if (!enabled) return value;
  return (value / gridSize).round() * gridSize;
}
