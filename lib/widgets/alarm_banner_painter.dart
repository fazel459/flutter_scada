import 'package:flutter/material.dart';
import '../models/widget_model.dart';
import '../utils/constants.dart';

class AlarmBannerPainter extends CustomPainter {
  final ScadaWidget widget;
  final double blinkOpacity;

  AlarmBannerPainter(this.widget, {this.blinkOpacity = 1.0});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final bg = colorFromHex(widget.backgroundColor);
    final textColor = colorFromHex(widget.textColor);

    final v = widget.scaledValue;
    final isAlarm = v > 0 && widget.alarm.enabled;

    // Background
    final rect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, w, h),
      const Radius.circular(6),
    );
    canvas.drawRRect(rect, Paint()..color = isAlarm
        ? colorFromHex(widget.alarm.alarmColor).withValues(alpha: blinkOpacity)
        : bg);

    // Border
    canvas.drawRRect(rect, Paint()
      ..color = isAlarm
          ? colorFromHex(widget.alarm.alarmColor)
          : const Color(0xFF64748B)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2);

    // Alarm icon
    final iconSize = h * 0.4;
    final iconOffset = Offset(12, (h - iconSize) / 2);
    final iconPainter = TextPainter(
      text: TextSpan(
        text: isAlarm ? '⚠' : '✓',
        style: TextStyle(
          color: isAlarm ? Colors.white : Colors.white54,
          fontSize: iconSize,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    iconPainter.paint(canvas, iconOffset);

    // Text
    final text = isAlarm ? (widget.label.isNotEmpty ? widget.label : 'ALARM') : 'OK';
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: isAlarm ? Colors.white : textColor,
          fontSize: h * 0.35,
          fontWeight: FontWeight.bold,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(iconOffset.dx + iconSize + 8, (h - tp.height) / 2));

    // Alarm count badge
    if (isAlarm && v > 1) {
      final badgeText = v.toInt().toString();
      final badgeRadius = h * 0.25;
      final badgeCenter = Offset(w - badgeRadius - 8, h / 2);
      canvas.drawCircle(badgeCenter, badgeRadius, Paint()..color = Colors.white.withValues(alpha: 0.9));
      final btp = TextPainter(
        text: TextSpan(
          text: badgeText,
          style: TextStyle(color: colorFromHex(widget.alarm.alarmColor), fontSize: badgeRadius, fontWeight: FontWeight.bold),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      btp.paint(canvas, Offset(badgeCenter.dx - btp.width / 2, badgeCenter.dy - btp.height / 2));
    }
  }

  @override
  bool shouldRepaint(covariant AlarmBannerPainter old) =>
      old.widget.value != widget.value || old.blinkOpacity != blinkOpacity || old.widget.isInAlarm != widget.isInAlarm;
}
