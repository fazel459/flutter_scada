import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../models/widget_model.dart';
import '../utils/constants.dart';

// double _degToRad(double deg) => deg * math.pi / 180;

// =================== HELPER FUNCTIONS ===================
double _clamp(double v) => v.clamp(0.0, 1.0);

/// رسم پس‌زمینه مشترک با پشتیبانی از شفافیت و بدون فریم
void _drawBackground(Canvas canvas, Size size, ScadaWidget widget) {
  final bgColor = colorFromHex(widget.backgroundColor);
  final radius = widget.frameless ? 0.0 : 12.0;

  if (widget.bgTransparent) return; // بدون پس‌زمینه

  final opacity = widget.bgOpacity.clamp(0.0, 1.0);
  if (opacity <= 0) return;

  final rect = RRect.fromRectAndRadius(
    Rect.fromLTWH(0, 0, size.width, size.height),
    Radius.circular(radius),
  );

  // سایه (فقط در حالت فریم‌دار)
  if (!widget.frameless && opacity > 0.3) {
    canvas.drawRRect(
      rect.shift(const Offset(0, 4)),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.3 * opacity)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );
  }

  // پس‌زمینه با گرادیانت
  final bgPaint = Paint()
    ..shader = ui.Gradient.linear(
      const Offset(0, 0),
      Offset(0, size.height),
      [
        bgColor.withValues(alpha: opacity),
        bgColor.withValues(alpha: opacity * 0.7),
      ],
    );
  canvas.drawRRect(rect, bgPaint);

  // خط نازک داخلی (فقط در حالت فریم‌دار)
  if (!widget.frameless && opacity > 0.5) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(1, 1, size.width - 2, size.height - 2),
        Radius.circular(math.max(0, radius - 1)),
      ),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.08 * opacity)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
  }
}

void _drawText(Canvas canvas, double x, double y, String text, double fontSize,
    Color color,
    {TextAlign align = TextAlign.center,
    FontWeight weight = FontWeight.normal,
    String font = 'sans'}) {
  final textPainter = TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(
        fontSize: fontSize,
        fontWeight: weight,
        color: color,
        fontFamily: font == 'monospace' ? 'monospace' : null,
      ),
    ),
    textDirection: TextDirection.ltr,
    textAlign: align,
  );
  textPainter.layout();

  double dx = x;
  if (align == TextAlign.center) {
    dx = x - textPainter.width / 2;
  } else if (align == TextAlign.right) {
    dx = x - textPainter.width;
  }
  textPainter.paint(canvas, Offset(dx, y - textPainter.height / 2));
}

void _drawTextWithShadow(Canvas canvas, double x, double y, String text,
    double fontSize, Color color,
    {FontWeight weight = FontWeight.normal, bool alignLeft = false}) {
  // Shadow
  final shadowPainter = TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(
        fontSize: fontSize,
        fontWeight: weight,
        color: Colors.black.withValues(alpha: 0.5),
      ),
    ),
    textDirection: TextDirection.ltr,
  );
  shadowPainter.layout();
  final dx = alignLeft ? x : x - shadowPainter.width / 2;
  shadowPainter.paint(canvas, Offset(dx + 1, y - shadowPainter.height / 2 + 1));

  // Main text
  final textPainter = TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(
        fontSize: fontSize,
        fontWeight: weight,
        color: color,
      ),
    ),
    textDirection: TextDirection.ltr,
  );
  textPainter.layout();
  textPainter.paint(canvas, Offset(dx, y - textPainter.height / 2));
}

void _drawTextWithGlow(Canvas canvas, double x, double y, String text,
    double fontSize, Color color,
    {FontWeight weight = FontWeight.normal, String font = 'sans'}) {
  // Glow
  final glowPainter = TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(
        fontSize: fontSize,
        fontWeight: weight,
        fontFamily: font == 'monospace' ? 'monospace' : null,
        foreground: Paint()
          ..color = color.withValues(alpha: 0.5)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
      ),
    ),
    textDirection: TextDirection.ltr,
  );
  glowPainter.layout();
  glowPainter.paint(
      canvas, Offset(x - glowPainter.width / 2, y - glowPainter.height / 2));

  // Main text
  final textPainter = TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(
        fontSize: fontSize,
        fontWeight: weight,
        color: color,
        fontFamily: font == 'monospace' ? 'monospace' : null,
      ),
    ),
    textDirection: TextDirection.ltr,
  );
  textPainter.layout();
  textPainter.paint(
      canvas, Offset(x - textPainter.width / 2, y - textPainter.height / 2));
}

/// ============ GRAPH PAINTER ============
class GraphPainter extends CustomPainter {
  final ScadaWidget widget;
  final List<double> history;
  GraphPainter(this.widget, this.history);

  @override
  void paint(Canvas canvas, Size size) {
    final alarmColor =
        widget.isInAlarm ? colorFromHex(widget.alarm.alarmColor) : null;
    final color = alarmColor ?? colorFromHex(widget.primaryColor);
    final v = widget.scaledValue;

    _drawBackground(canvas, size, widget);

    _drawText(canvas, 12, 16, widget.label, 10,
        colorFromHex(widget.textColor).withValues(alpha: 0.6),
        align: TextAlign.left);

    // Grid
    for (final l in [0.25, 0.5, 0.75]) {
      final y = 35 + (size.height - 65) * l;
      canvas.drawLine(
          Offset(45, y),
          Offset(size.width - 12, y),
          Paint()
            ..color = Colors.white.withValues(alpha: 0.1)
            ..strokeWidth = 0.5);
    }

    if (history.isNotEmpty && history.length > 1) {
      final path = Path();
      final fillPath = Path();
      final stepX = (size.width - 60) / (history.length - 1);

      for (var i = 0; i < history.length; i++) {
        final pct = _clamp(history[i]);
        final x = 45 + stepX * i;
        final y = 35 + (size.height - 65) * (1 - pct);
        if (i == 0) {
          path.moveTo(x, y);
          fillPath.moveTo(x, size.height - 30);
          fillPath.lineTo(x, y);
        } else {
          path.lineTo(x, y);
          fillPath.lineTo(x, y);
        }
      }
      fillPath.lineTo(size.width - 15, size.height - 30);
      fillPath.close();

      // Fill gradient
      canvas.drawPath(
          fillPath,
          Paint()
            ..shader = ui.Gradient.linear(
                const Offset(0, 35),
                Offset(0, size.height - 30),
                [color.withValues(alpha: 0.3), color.withValues(alpha: 0.0)]));

      // Line glow
      canvas.drawPath(
          path,
          Paint()
            ..color = color.withValues(alpha: 0.5)
            ..strokeWidth = 4
            ..style = PaintingStyle.stroke
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4));

      // Main line
      canvas.drawPath(
          path,
          Paint()
            ..color = color
            ..strokeWidth = 2
            ..style = PaintingStyle.stroke
            ..strokeJoin = StrokeJoin.round);
    }

    _drawTextWithShadow(canvas, size.width - 12, 16,
        '${v.toStringAsFixed(1)}${widget.unit}', 13, color,
        weight: FontWeight.bold, alignLeft: false);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

/// ============ CHART PAINTER ============
class ChartPainter extends CustomPainter {
  final ScadaWidget widget;
  final List<double> history;
  ChartPainter(this.widget, this.history);

  @override
  void paint(Canvas canvas, Size size) {
    final color = colorFromHex(widget.primaryColor);
    final v = widget.scaledValue;

    _drawBackground(canvas, size, widget);

    _drawText(canvas, 12, 16, widget.label, 10,
        colorFromHex(widget.textColor).withValues(alpha: 0.6),
        align: TextAlign.left);

    final barCount = history.isNotEmpty ? history.length : 8;
    final barW = (size.width - 65) / barCount - 4;
    final chartH = size.height - 65;

    for (var i = 0; i < barCount; i++) {
      final value = history.isNotEmpty ? history[i] : 0.5;
      final h = chartH * math.max(0.05, math.min(1, value));
      final x = 45 + i * (barW + 4);
      final y = 35 + chartH - h;

      // Bar glow
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(x - 2, y - 2, barW + 4, h + 4),
            const Radius.circular(4)),
        Paint()
          ..color = color.withValues(alpha: 0.2)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );

      // Bar with gradient
      canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(x, y, barW, h), const Radius.circular(3)),
        Paint()
          ..shader = ui.Gradient.linear(
            Offset(x, y),
            Offset(x, y + h),
            [color, color.withValues(alpha: 0.6)],
          ),
      );
    }

    _drawTextWithShadow(canvas, size.width - 12, 16,
        '${v.toStringAsFixed(1)}${widget.unit}', 13, color,
        weight: FontWeight.bold, alignLeft: false);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

/// ============ CALCULATED WIDGET PAINTER ============
class CalculatedPainter extends CustomPainter {
  final ScadaWidget widget;
  final double blinkOpacity;
  CalculatedPainter(this.widget, {this.blinkOpacity = 1.0});

  @override
  void paint(Canvas canvas, Size size) {
    _drawBackground(canvas, size, widget);
    final v = widget.scaledValue;
    final cx = size.width / 2;
    final cy = size.height / 2;

    // Calculated badge
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          const Rect.fromLTWH(4, 4, 18, 14), const Radius.circular(3)),
      Paint()..color = Colors.purple.withValues(alpha: 0.3),
    );
    _drawText(canvas, 13, 11, 'fx', 8, Colors.purple, weight: FontWeight.bold);

    if (widget.calcIsDigital) {
      // ===== حالت دیجیتال =====
      final isOn = v != 0;
      final stateLabel = isOn ? widget.calcTrueLabel : widget.calcFalseLabel;
      final stateColor =
          colorFromHex(isOn ? widget.calcTrueColor : widget.calcFalseColor);
      final opacity = (isOn && widget.calcBlinkOnTrue) ? blinkOpacity : 1.0;

      final displayAs = widget.calcDisplayAs;

      if (displayAs == 'led') {
        // LED style
        final r = math.min(cx, cy - 10) * 0.4;
        // Glow
        if (isOn) {
          canvas.drawCircle(
              Offset(cx, cy - 4),
              r + 12,
              Paint()
                ..color = stateColor.withValues(alpha: 0.3 * opacity)
                ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12));
        }
        // Bezel
        canvas.drawCircle(
            Offset(cx, cy - 4),
            r + 4,
            Paint()
              ..shader = ui.Gradient.linear(
                  Offset(cx - r, cy - r - 4),
                  Offset(cx + r, cy + r - 4),
                  [const Color(0xFF5A6A7A), const Color(0xFF3A4858)]));
        // LED body
        canvas.drawCircle(
            Offset(cx, cy - 4),
            r,
            Paint()
              ..shader = ui.Gradient.radial(
                  Offset(cx - r * 0.3, cy - r * 0.3 - 4),
                  r * 1.5,
                  isOn
                      ? [
                          Colors.white.withValues(alpha: 0.7 * opacity),
                          stateColor.withValues(alpha: opacity),
                          stateColor.withValues(alpha: 0.5 * opacity)
                        ]
                      : [
                          stateColor.withValues(alpha: 0.3),
                          stateColor.withValues(alpha: 0.1),
                          stateColor.withValues(alpha: 0.05)
                        ],
                  [0.0, 0.4, 1.0]));
        if (isOn) {
          canvas.drawCircle(Offset(cx - r * 0.25, cy - r * 0.25 - 4), r * 0.2,
              Paint()..color = Colors.white.withValues(alpha: 0.5 * opacity));
        }
      } else if (displayAs == 'switch') {
        // Switch style
        final trackW = math.min(size.width * 0.5, 48.0);
        const trackH = 24.0;
        final trackX = cx - trackW / 2;
        final trackY = cy - trackH / 2 - 4;
        canvas.drawRRect(
            RRect.fromRectAndRadius(
                Rect.fromLTWH(trackX, trackY, trackW, trackH),
                const Radius.circular(trackH / 2)),
            Paint()..color = stateColor.withValues(alpha: 0.8 * opacity));
        final thumbX =
            isOn ? trackX + trackW - trackH / 2 : trackX + trackH / 2;
        canvas.drawCircle(
            Offset(thumbX, trackY + trackH / 2),
            trackH / 2 - 3,
            Paint()
              ..shader = ui.Gradient.radial(
                  Offset(thumbX - 2, trackY + trackH / 2 - 2), trackH / 2, [
                Colors.white,
                const Color(0xFFE0E0E0),
                const Color(0xFFB0B0B0)
              ]));
      } else {
        // Status / Default style - دایره بزرگ با لیبل
        final r = math.min(cx, cy - 10) * 0.35;
        canvas.drawCircle(
            Offset(cx, cy - 4),
            r + 6,
            Paint()
              ..shader = ui.Gradient.radial(Offset(cx, cy - 4), r + 8,
                  [const Color(0xFF5A6A7A), const Color(0xFF3A4858)]));
        if (isOn) {
          canvas.drawCircle(
              Offset(cx, cy - 4),
              r + 10,
              Paint()
                ..color = stateColor.withValues(alpha: 0.25 * opacity)
                ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10));
        }
        canvas.drawCircle(
            Offset(cx, cy - 4),
            r,
            Paint()
              ..shader = ui.Gradient.radial(
                  Offset(cx - r * 0.3, cy - r * 0.3 - 4), r * 1.4, [
                Colors.white.withValues(alpha: 0.4 * opacity),
                stateColor.withValues(alpha: opacity),
                stateColor.withValues(alpha: 0.6 * opacity)
              ], [
                0.0,
                0.4,
                1.0
              ]));
      }

      // State label
      _drawText(
          canvas,
          cx,
          cy + (displayAs == 'led' ? math.min(cx, cy - 10) * 0.4 + 14 : 22),
          stateLabel,
          12,
          stateColor.withValues(alpha: opacity),
          weight: FontWeight.bold);

      // Timer
      if (widget.calcActiveSeconds > 0 && isOn) {
        final mins = (widget.calcActiveSeconds / 60).floor();
        final secs = (widget.calcActiveSeconds % 60).floor();
        _drawText(canvas, cx, size.height - 22, '⏱ ${mins}m ${secs}s', 8,
            Colors.white.withValues(alpha: 0.4));
      }
    } else {
      // ===== حالت آنالوگ =====
      final alarmColor =
          widget.isInAlarm ? colorFromHex(widget.alarm.alarmColor) : null;
      final color = alarmColor ?? colorFromHex(widget.primaryColor);

      // Value
      _drawTextWithGlow(canvas, cx, cy - 2, v.toStringAsFixed(2),
          math.min(size.height * 0.35, 28), color,
          weight: FontWeight.bold, font: 'monospace');

      // Unit
      if (widget.unit.isNotEmpty) {
        _drawText(canvas, cx, cy + 18, widget.unit, 11,
            colorFromHex(widget.textColor).withValues(alpha: 0.6));
      }
    }

    // Formula preview
    if (widget.calcFormula.isNotEmpty) {
      final short = widget.calcFormula.length > 25
          ? '${widget.calcFormula.substring(0, 22)}...'
          : widget.calcFormula;
      _drawText(canvas, cx, size.height - 22, short, 7,
          Colors.purple.withValues(alpha: 0.4));
    }

    // Label
    _drawText(canvas, cx, size.height - 8, widget.label, 9,
        colorFromHex(widget.textColor).withValues(alpha: 0.7));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

/// ============ TREND CHART PAINTER (mini تاریخچه) ============
class TrendChartPainter extends CustomPainter {
  final ScadaWidget widget;
  final List<double> history;
  TrendChartPainter(this.widget, this.history);

  @override
  void paint(Canvas canvas, Size size) {
    _drawBackground(canvas, size, widget);
    final color = colorFromHex(widget.primaryColor);
    final cx = size.width / 2;

    // Title
    _drawText(canvas, 10, 14, widget.label, 9,
        colorFromHex(widget.textColor).withValues(alpha: 0.6),
        align: TextAlign.left);

    if (history.length < 2) {
      _drawText(
          canvas, cx, size.height / 2, 'Collecting...', 11, Colors.white38);
      return;
    }

    const pad = EdgeInsets.fromLTRB(35, 25, 10, 25);
    final cw = size.width - pad.left - pad.right;
    final ch = size.height - pad.top - pad.bottom;
    final mn = history.reduce(math.min);
    final mx = history.reduce(math.max);
    final range = math.max(mx - mn, 0.1);

    // Grid
    for (int i = 0; i <= 4; i++) {
      final y = pad.top + ch * i / 4;
      canvas.drawLine(Offset(pad.left, y), Offset(size.width - pad.right, y),
          Paint()..color = Colors.white.withValues(alpha: 0.06));
      final v = mx - range * i / 4;
      _drawText(canvas, pad.left - 4, y + 3, v.toStringAsFixed(0), 7,
          Colors.white.withValues(alpha: 0.3),
          align: TextAlign.right);
    }

    // Line + fill
    final path = Path();
    final fillPath = Path();
    for (int i = 0; i < history.length; i++) {
      final x = pad.left + cw * i / (history.length - 1);
      final y = pad.top + ch * (1 - (history[i] - mn) / range);
      if (i == 0) {
        path.moveTo(x, y);
        fillPath.moveTo(x, pad.top + ch);
        fillPath.lineTo(x, y);
      } else {
        path.lineTo(x, y);
        fillPath.lineTo(x, y);
      }
    }
    fillPath.lineTo(pad.left + cw, pad.top + ch);
    fillPath.close();

    canvas.drawPath(
        fillPath,
        Paint()
          ..shader = ui.Gradient.linear(
              Offset(0, pad.top),
              Offset(0, pad.top + ch),
              [color.withValues(alpha: 0.2), color.withValues(alpha: 0.0)]));
    canvas.drawPath(
        path,
        Paint()
          ..color = color.withValues(alpha: 0.3)
          ..strokeWidth = 3
          ..style = PaintingStyle.stroke
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3));
    canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..strokeWidth = 1.5
          ..style = PaintingStyle.stroke);

    // Current value
    final last = history.last;
    _drawText(canvas, size.width - 10, 14,
        '${last.toStringAsFixed(1)}${widget.unit}', 11, color,
        align: TextAlign.right, weight: FontWeight.bold);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

/// ============ SPC CHART PAINTER (نمودار کنترل کیفیت آماری) ============
class SpcChartPainter extends CustomPainter {
  final ScadaWidget widget;
  final List<double> history;
  SpcChartPainter(this.widget, this.history);

  @override
  void paint(Canvas canvas, Size size) {
    _drawBackground(canvas, size, widget);
    final color = colorFromHex(widget.primaryColor);
    final cx = size.width / 2;

    // Title + SPC badge
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            const Rect.fromLTWH(4, 4, 26, 14), const Radius.circular(3)),
        Paint()..color = Colors.teal.withValues(alpha: 0.3));
    _drawText(canvas, 17, 11, 'SPC', 7, Colors.teal, weight: FontWeight.bold);
    _drawText(canvas, 35, 14, widget.label, 9,
        colorFromHex(widget.textColor).withValues(alpha: 0.6),
        align: TextAlign.left);

    if (history.length < 2) {
      _drawText(
          canvas, cx, size.height / 2, 'Collecting...', 11, Colors.white38);
      return;
    }

    final ucl = widget.spcUcl;
    final lcl = widget.spcLcl;
    final target = widget.spcTarget;
    final allVals = [...history, ucl, lcl, target];
    final mn = allVals.reduce(math.min) - 2;
    final mx = allVals.reduce(math.max) + 2;
    final range = math.max(mx - mn, 0.1);

    const pad = EdgeInsets.fromLTRB(40, 25, 10, 25);
    final cw = size.width - pad.left - pad.right;
    final ch = size.height - pad.top - pad.bottom;

    double toY(double v) => pad.top + ch * (1 - (v - mn) / range);

    // UCL line (red dashed)
    final uclY = toY(ucl);
    _drawDashedLine(
        canvas,
        pad.left,
        uclY,
        size.width - pad.right,
        uclY,
        Paint()
          ..color = Colors.red.withValues(alpha: 0.7)
          ..strokeWidth = 1);
    _drawText(canvas, pad.left - 4, uclY + 3, 'UCL', 7,
        Colors.red.withValues(alpha: 0.7),
        align: TextAlign.right);

    // LCL line (red dashed)
    final lclY = toY(lcl);
    _drawDashedLine(
        canvas,
        pad.left,
        lclY,
        size.width - pad.right,
        lclY,
        Paint()
          ..color = Colors.red.withValues(alpha: 0.7)
          ..strokeWidth = 1);
    _drawText(canvas, pad.left - 4, lclY + 3, 'LCL', 7,
        Colors.red.withValues(alpha: 0.7),
        align: TextAlign.right);

    // Target line (green)
    final tgtY = toY(target);
    canvas.drawLine(
        Offset(pad.left, tgtY),
        Offset(size.width - pad.right, tgtY),
        Paint()
          ..color = Colors.green.withValues(alpha: 0.5)
          ..strokeWidth = 1);
    _drawText(canvas, pad.left - 4, tgtY + 3, 'CL', 7,
        Colors.green.withValues(alpha: 0.6),
        align: TextAlign.right);

    // Zone fills (±1σ, ±2σ)
    final sigma = (ucl - lcl) / 6;
    // Zone C (green) ±1σ
    canvas.drawRect(
        Rect.fromLTRB(pad.left, toY(target + sigma), size.width - pad.right,
            toY(target - sigma)),
        Paint()..color = Colors.green.withValues(alpha: 0.05));
    // Zone B (yellow) ±2σ
    canvas.drawRect(
        Rect.fromLTRB(pad.left, toY(target + 2 * sigma), size.width - pad.right,
            toY(target + sigma)),
        Paint()..color = Colors.yellow.withValues(alpha: 0.03));
    canvas.drawRect(
        Rect.fromLTRB(pad.left, toY(target - sigma), size.width - pad.right,
            toY(target - 2 * sigma)),
        Paint()..color = Colors.yellow.withValues(alpha: 0.03));

    // Data points + line
    final path = Path();
    for (int i = 0; i < history.length; i++) {
      final x = pad.left + cw * i / (history.length - 1);
      final y = toY(history[i]);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }

      // Point color: red if out of control
      final outOfControl = history[i] > ucl || history[i] < lcl;
      canvas.drawCircle(Offset(x, y), outOfControl ? 4 : 2.5,
          Paint()..color = outOfControl ? Colors.red : color);
      if (outOfControl) {
        canvas.drawCircle(
            Offset(x, y),
            8,
            Paint()
              ..color = Colors.red.withValues(alpha: 0.2)
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4));
      }
    }
    canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..strokeWidth = 1.5
          ..style = PaintingStyle.stroke);

    // Current value
    final last = history.last;
    final lastOoc = last > ucl || last < lcl;
    _drawText(
        canvas,
        size.width - 10,
        14,
        '${last.toStringAsFixed(1)} ${widget.unit}',
        11,
        lastOoc ? Colors.red : color,
        align: TextAlign.right,
        weight: FontWeight.bold);
  }

  void _drawDashedLine(
      Canvas canvas, double x1, double y1, double x2, double y2, Paint paint) {
    const dashWidth = 5.0;
    const dashSpace = 3.0;
    final dx = x2 - x1;
    final totalLength = dx.abs();
    double drawn = 0;
    while (drawn < totalLength) {
      final start = x1 + drawn * dx.sign;
      final end = x1 + math.min(drawn + dashWidth, totalLength) * dx.sign;
      canvas.drawLine(Offset(start, y1), Offset(end, y2), paint);
      drawn += dashWidth + dashSpace;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

// ============ PIE CHART ============
class PieChartPainter extends CustomPainter {
  final ScadaWidget widget;
  final List<double> history;
  PieChartPainter(this.widget, [this.history = const []]);

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final r = math.min(size.width, size.height) * 0.3;
    final v = widget.scaledValue;
    final pct =
        _clamp((v - widget.minValue) / (widget.maxValue - widget.minValue));
    final alarmColor =
        widget.isInAlarm ? colorFromHex(widget.alarm.alarmColor) : null;
    final color = alarmColor ?? colorFromHex(widget.primaryColor);

    _drawBackground(canvas, size, widget);

    // Background ring
    canvas.drawCircle(
        Offset(cx, cy), r, Paint()..color = const Color(0xFF1A2535));
    canvas.drawCircle(
        Offset(cx, cy),
        r,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.08)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1);

    // Fill arc
    final fillPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.3
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(Rect.fromCircle(center: Offset(cx, cy), radius: r * 0.85),
        -math.pi / 2, 2 * math.pi * pct, false, fillPaint);

    // Inner glow
    canvas.drawCircle(
        Offset(cx, cy), r * 0.5, Paint()..color = color.withValues(alpha: 0.1));

    // Percentage text
    _drawTextWithShadow(
        canvas, cx, cy - 4, '${(pct * 100).round()}%', 20, Colors.white,
        weight: FontWeight.bold);
    _drawText(canvas, cx, cy + 14, widget.unit, 9, Colors.white60);

    // Label
    _drawText(canvas, cx, size.height - 10, widget.label, 9,
        colorFromHex(widget.textColor).withValues(alpha: 0.6),
        align: TextAlign.center);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

