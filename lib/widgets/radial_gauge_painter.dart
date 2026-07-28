import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../models/widget_model.dart';
import '../utils/constants.dart';

class RadialGaugePainter extends CustomPainter {
  final ScadaWidget widget;
  final double blinkOpacity;

  RadialGaugePainter(this.widget, {this.blinkOpacity = 1.0});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final outerR = math.min(size.width, size.height) / 2 - 4;

    final primary = colorFromHex(widget.primaryColor);
    final textColor = colorFromHex(widget.textColor);
    final isAlarm = widget.isInAlarm && widget.alarm.enabled;
    final color = isAlarm ? colorFromHex(widget.alarm.alarmColor) : primary;
    final v = widget.scaledValue;
    final pct = (v - widget.minValue) / (widget.maxValue - widget.minValue == 0 ? 1 : (widget.maxValue - widget.minValue));
    final clampedPct = pct.clamp(0.0, 1.0);

    // Outer ring
    canvas.drawCircle(Offset(cx, cy), outerR, Paint()
      ..shader = ui.Gradient.sweep(Offset(cx, cy), [color.withValues(alpha: 0.2), color])
    );

    // Inner dark circle
    canvas.drawCircle(Offset(cx, cy), outerR * 0.72, Paint()..color = const Color(0xFF1A1E26));

    // Value arc
    final arcRect = Rect.fromCircle(center: Offset(cx, cy), radius: outerR * 0.85);
    final startAngle = -math.pi / 2;
    final sweepAngle = clampedPct * 2 * math.pi;
    canvas.drawArc(arcRect, startAngle, sweepAngle, false, Paint()
      ..shader = ui.Gradient.sweep(Offset(cx, cy), [color, color.withValues(alpha: 0.6)])
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round);

    // Scale ticks
    final tickPaint = Paint()..color = Colors.white.withValues(alpha: 0.3)..strokeWidth = 1;
    for (int i = 0; i <= 10; i++) {
      final angle = startAngle + (i / 10) * 2 * math.pi;
      final innerTick = outerR * 0.78;
      final outerTick = outerR * 0.85;
      canvas.drawLine(
        Offset(cx + innerTick * math.cos(angle), cy + innerTick * math.sin(angle)),
        Offset(cx + outerTick * math.cos(angle), cy + outerTick * math.sin(angle)),
        tickPaint,
      );
    }

    // Needle
    final needleAngle = startAngle + clampedPct * 2 * math.pi;
    final needleLen = outerR * 0.65;
    final needlePaint = Paint()
      ..color = color
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(cx, cy),
      Offset(cx + needleLen * math.cos(needleAngle), cy + needleLen * math.sin(needleAngle)),
      needlePaint,
    );

    // Center cap
    canvas.drawCircle(Offset(cx, cy), 5, Paint()..color = color);
    canvas.drawCircle(Offset(cx, cy), 3, Paint()..color = const Color(0xFF1A1E26));

    // Value text
    final valText = v.toStringAsFixed(1);
    final tp = TextPainter(
      text: TextSpan(text: valText, style: TextStyle(color: textColor, fontSize: outerR * 0.28, fontWeight: FontWeight.bold)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(cx - tp.width / 2, cy + outerR * 0.35));

    // Unit
    if (widget.unit.isNotEmpty) {
      final utp = TextPainter(
        text: TextSpan(text: widget.unit, style: TextStyle(color: textColor.withValues(alpha: 0.6), fontSize: outerR * 0.15)),
        textDirection: TextDirection.ltr,
      )..layout();
      utp.paint(canvas, Offset(cx - utp.width / 2, cy + outerR * 0.55));
    }

    // Alarm
    if (widget.isInAlarm && widget.alarm.enabled) {
      canvas.drawCircle(Offset(cx, cy), outerR, Paint()
        ..color = colorFromHex(widget.alarm.alarmColor).withValues(alpha: blinkOpacity)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3);
    }
  }

  @override
  bool shouldRepaint(covariant RadialGaugePainter old) =>
      old.widget.value != widget.value || old.blinkOpacity != blinkOpacity || old.widget.isInAlarm != widget.isInAlarm;
}
