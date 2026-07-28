import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/widget_model.dart';
import '../utils/constants.dart';

class AngularGaugePainter extends CustomPainter {
  final ScadaWidget widget;
  final double blinkOpacity;

  AngularGaugePainter(this.widget, {this.blinkOpacity = 1.0});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height * 0.55;
    final maxR = math.min(size.width / 2, cy) - 4;
    final outerR = maxR < 10 ? 10.0 : maxR;

    final primary = colorFromHex(widget.primaryColor);
    final textColor = colorFromHex(widget.textColor);
    final isAlarm = widget.isInAlarm && widget.alarm.enabled;
    final color = isAlarm ? colorFromHex(widget.alarm.alarmColor) : primary;
    final v = widget.scaledValue;
    final pct = (v - widget.minValue) / (widget.maxValue - widget.minValue == 0 ? 1 : (widget.maxValue - widget.minValue));
    final clampedPct = pct.clamp(0.0, 1.0);

    // 270° arc from -225° to +45°
    const startAngle = -225 * math.pi / 180;
    const sweepAngle = 270 * math.pi / 180;

    // Background arc
    final bgRect = Rect.fromCircle(center: Offset(cx, cy), radius: outerR);
    canvas.drawArc(bgRect, startAngle, sweepAngle, false, Paint()
      ..color = Colors.white.withValues(alpha: 0.08)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 12
      ..strokeCap = StrokeCap.round);

    // Value arc
    final valueSweep = clampedPct * sweepAngle;
    if (valueSweep > 0.001) {
      canvas.drawArc(bgRect, startAngle, valueSweep, false, Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 12
        ..strokeCap = StrokeCap.round);
    } else {
      canvas.drawArc(bgRect, startAngle, 0.001, false, Paint()
        ..color = color.withValues(alpha: 0.15)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 12
        ..strokeCap = StrokeCap.round);
    }

    // Scale ticks
    final tickPaint = Paint()..color = Colors.white.withValues(alpha: 0.4)..strokeWidth = 1.5;
    for (int i = 0; i <= 10; i++) {
      final angle = startAngle + (i / 10) * sweepAngle;
      final innerTick = outerR - 20;
      final outerTick = outerR - 14;
      canvas.drawLine(
        Offset(cx + innerTick * math.cos(angle), cy + innerTick * math.sin(angle)),
        Offset(cx + outerTick * math.cos(angle), cy + outerTick * math.sin(angle)),
        tickPaint,
      );
    }

    // Scale labels
    final labelPaint = TextPainter(textDirection: TextDirection.ltr);
    for (int i = 0; i <= 5; i++) {
      final angle = startAngle + (i / 5) * sweepAngle;
      final labelR = outerR - 30;
      final labelValue = widget.minValue + (i / 5) * (widget.maxValue - widget.minValue);
      labelPaint.text = TextSpan(
        text: labelValue.toInt().toString(),
        style: TextStyle(color: Colors.white.withValues(alpha: 0.5), fontSize: 10),
      );
      labelPaint.layout();
      labelPaint.paint(canvas, Offset(
        cx + labelR * math.cos(angle) - labelPaint.width / 2,
        cy + labelR * math.sin(angle) - labelPaint.height / 2,
      ));
    }

    // Needle
    final needleAngle = startAngle + clampedPct * sweepAngle;
    final needleLen = outerR * 0.7;
    canvas.drawLine(
      Offset(cx, cy),
      Offset(cx + needleLen * math.cos(needleAngle), cy + needleLen * math.sin(needleAngle)),
      Paint()..color = color..strokeWidth = 2.5..strokeCap = StrokeCap.round,
    );

    // Center cap
    canvas.drawCircle(Offset(cx, cy), 6, Paint()..color = color);
    canvas.drawCircle(Offset(cx, cy), 4, Paint()..color = const Color(0xFF1A1E26));

    // Value display
    final valText = v.toStringAsFixed(1);
    final tp = TextPainter(
      text: TextSpan(text: valText, style: TextStyle(color: textColor, fontSize: outerR * 0.22, fontWeight: FontWeight.bold)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(cx - tp.width / 2, cy + outerR * 0.2));

    // Unit
    if (widget.unit.isNotEmpty) {
      final utp = TextPainter(
        text: TextSpan(text: widget.unit, style: TextStyle(color: textColor.withValues(alpha: 0.6), fontSize: 12)),
        textDirection: TextDirection.ltr,
      )..layout();
      utp.paint(canvas, Offset(cx - utp.width / 2, cy + outerR * 0.38));
    }

    // Alarm
    if (widget.isInAlarm && widget.alarm.enabled) {
      canvas.drawArc(bgRect, startAngle, sweepAngle, false, Paint()
        ..color = colorFromHex(widget.alarm.alarmColor).withValues(alpha: blinkOpacity)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4);
    }
  }

  @override
  bool shouldRepaint(covariant AngularGaugePainter old) =>
      old.widget.value != widget.value || old.blinkOpacity != blinkOpacity || old.widget.isInAlarm != widget.isInAlarm;
}
