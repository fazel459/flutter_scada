import 'package:flutter/material.dart';
import '../models/widget_model.dart';
import '../utils/constants.dart';

class StackLightPainter extends CustomPainter {
  final ScadaWidget widget;
  final double blinkOpacity;

  StackLightPainter(this.widget, {this.blinkOpacity = 1.0});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;

    final bg = colorFromHex(widget.backgroundColor);
    final textColor = colorFromHex(widget.textColor);
    final v = widget.scaledValue;

    // 5 segments: Red, Amber, Green, Blue, White
    const colors = [
      Color(0xFFEF4444), // Red
      Color(0xFFF59E0B), // Amber
      Color(0xFF22C55E), // Green
      Color(0xFF3B82F6), // Blue
      Color(0xFFE2E8F0), // White
    ];
    const labels = ['ALARM', 'WARN', 'OK', 'INFO', 'STATUS'];

    final activeIndex = v.toInt().clamp(0, colors.length - 1);
    final segHeight = (h - 20) / colors.length;
    final segWidth = w * 0.5;
    final top = 10.0;

    // Housing
    final housingRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(cx, h / 2), width: segWidth + 16, height: h - 4),
      const Radius.circular(8),
    );
    canvas.drawRRect(housingRect, Paint()..color = bg);
    canvas.drawRRect(housingRect, Paint()
      ..color = const Color(0xFF64748B)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2);

    // Draw segments
    for (int i = 0; i < colors.length; i++) {
      final segTop = top + i * segHeight + 2;
      final segRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(cx - segWidth / 2, segTop, segWidth, segHeight - 4),
        const Radius.circular(4),
      );

      final isActive = i == activeIndex;
      final segColor = colors[i];

      if (isActive) {
        // Active: bright with glow
        canvas.drawRRect(segRect, Paint()..color = segColor.withValues(alpha: blinkOpacity));
        // Glow effect
        canvas.drawRRect(segRect, Paint()
          ..color = segColor.withValues(alpha: 0.3 * blinkOpacity)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8));
      } else {
        // Inactive: dim
        canvas.drawRRect(segRect, Paint()..color = segColor.withValues(alpha: 0.15));
      }

      // Segment label
      final tp = TextPainter(
        text: TextSpan(
          text: labels[i],
          style: TextStyle(
            color: isActive ? Colors.white : Colors.white.withValues(alpha: 0.3),
            fontSize: segHeight * 0.3,
            fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(cx - tp.width / 2, segTop + (segHeight - 4 - tp.height) / 2));
    }

    // Value text at bottom
    final valText = v.toInt().toString();
    final vtp = TextPainter(
      text: TextSpan(text: valText, style: TextStyle(color: textColor, fontSize: 12, fontWeight: FontWeight.bold)),
      textDirection: TextDirection.ltr,
    )..layout();
    vtp.paint(canvas, Offset(cx - vtp.width / 2, h - 2));

    // Alarm blink
    if (widget.isInAlarm && widget.alarm.enabled) {
      canvas.drawRRect(housingRect, Paint()
        ..color = colorFromHex(widget.alarm.alarmColor).withValues(alpha: blinkOpacity)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3);
    }
  }

  @override
  bool shouldRepaint(covariant StackLightPainter old) =>
      old.widget.value != widget.value || old.blinkOpacity != blinkOpacity || old.widget.isInAlarm != widget.isInAlarm;
}
