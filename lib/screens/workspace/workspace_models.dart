import 'package:flutter/material.dart';

class DragData {
  final String widgetId;
  final double offsetX;
  final double offsetY;
  DragData(
      {required this.widgetId, required this.offsetX, required this.offsetY});
  DragData copyWith({double? offsetX, double? offsetY}) => DragData(
      widgetId: widgetId,
      offsetX: offsetX ?? this.offsetX,
      offsetY: offsetY ?? this.offsetY);
}

class ResizeData {
  final String widgetId;
  final String handle;
  final double startX;
  final double startY;
  final double startW;
  final double startH;
  ResizeData({
    required this.widgetId,
    required this.handle,
    required this.startX,
    required this.startY,
    required this.startW,
    required this.startH,
  });
}

class ContextMenuItemWidget extends StatelessWidget {
  final IconData icon;
  final String label;
  final String shortcut;
  final Color? color;

  const ContextMenuItemWidget({
    super.key,
    required this.icon,
    required this.label,
    this.shortcut = '',
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 200,
      child: Row(
        children: [
          Icon(icon, size: 16, color: color ?? Colors.white70),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: color ?? Colors.white,
                fontSize: 13,
              ),
            ),
          ),
          if (shortcut.isNotEmpty)
            Text(
              shortcut,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.3),
                fontSize: 10,
                fontFamily: 'monospace',
              ),
            ),
        ],
      ),
    );
  }
}
