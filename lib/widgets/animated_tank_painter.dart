import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../models/widget_model.dart';
import '../utils/constants.dart';

class AnimatedTankPainter extends CustomPainter {
  final ScadaWidget widget;
  final double blinkOpacity;
  final double flowPhase;

  AnimatedTankPainter(this.widget, {this.blinkOpacity = 1.0, this.flowPhase = 0.0});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;
    final cy = h / 2;

    final primary = colorFromHex(widget.primaryColor);
    final secondary = colorFromHex(widget.secondaryColor);
    final bg = colorFromHex(widget.backgroundColor);
    final textColor = colorFromHex(widget.textColor);
    final isAlarm = widget.isInAlarm && widget.alarm.enabled;
    final liquidColor = isAlarm ? colorFromHex(widget.alarm.alarmColor) : primary;

    final v = widget.scaledValue;
    final range = widget.maxValue - widget.minValue;
    final pct = ((v - widget.minValue) / (range == 0 ? 1 : range)).clamp(0.0, 1.0);

    final radius = math.min(w, h) / 2 - 4;
    final bodyRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(cx, cy), width: w - 16, height: h - 8),
      const Radius.circular(12),
    );

    // Tank body outline
    canvas.drawRRect(bodyRect, Paint()
      ..color = secondary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3);

    // Tank body fill (dark)
    canvas.drawRRect(bodyRect, Paint()..color = bg);

    // Liquid fill
    final liquidTop = bodyRect.top + bodyRect.height * (1 - pct) * 0.85 + 4;
    final liquidRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(bodyRect.left + 3, liquidTop, bodyRect.width - 6, bodyRect.bottom - liquidTop - 3),
      const Radius.circular(8),
    );

    final liquidPaint = Paint()
      ..shader = ui.Gradient.linear(
        Offset(0, liquidTop),
        Offset(0, bodyRect.bottom),
        [liquidColor.withValues(alpha: 0.7), liquidColor.withValues(alpha: 0.95)],
      );
    canvas.drawRRect(liquidRect, liquidPaint);

    // Animated wave on top of liquid (clipped to body)
    canvas.save();
    canvas.clipRRect(bodyRect);
    final wavePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final wavePath = Path();
    for (double x = liquidRect.left; x <= liquidRect.right; x += 2) {
      final waveY = liquidTop + math.sin((x - liquidRect.left) * 0.08 + flowPhase * 2) * 3;
      if (x == liquidRect.left) {
        wavePath.moveTo(x, waveY);
      } else {
        wavePath.lineTo(x, waveY);
      }
    }
    canvas.drawPath(wavePath, wavePaint);
    canvas.restore();

    // Percentage text
    final pctText = '${(pct * 100).toInt()}%';
    final tp = TextPainter(
      text: TextSpan(text: pctText, style: TextStyle(color: textColor, fontSize: radius * 0.3, fontWeight: FontWeight.bold)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(cx - tp.width / 2, cy - tp.height / 2));

    // Alarm blink border
    if (widget.isInAlarm && widget.alarm.enabled) {
      canvas.drawRRect(bodyRect, Paint()
        ..color = colorFromHex(widget.alarm.alarmColor).withValues(alpha: blinkOpacity)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4);
    }
  }

  @override
  bool shouldRepaint(covariant AnimatedTankPainter old) =>
      old.widget.value != widget.value || old.flowPhase != flowPhase || old.blinkOpacity != blinkOpacity || old.widget.isInAlarm != widget.isInAlarm;
}
