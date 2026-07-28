import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../models/widget_model.dart';
import '../utils/constants.dart';

double _degToRad(double deg) => deg * math.pi / 180;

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

// void _drawTextWithGlow(Canvas canvas, double x, double y, String text,
//     double fontSize, Color color,
//     {FontWeight weight = FontWeight.normal, String font = 'sans'}) {
//   // Glow
//   final glowPainter = TextPainter(
//     text: TextSpan(
//       text: text,
//       style: TextStyle(
//         fontSize: fontSize,
//         fontWeight: weight,
//         fontFamily: font == 'monospace' ? 'monospace' : null,
//         foreground: Paint()
//           ..color = color.withValues(alpha: 0.5)
//           ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
//       ),
//     ),
//     textDirection: TextDirection.ltr,
//   );
//   glowPainter.layout();
//   glowPainter.paint(
//       canvas, Offset(x - glowPainter.width / 2, y - glowPainter.height / 2));

//   // Main text
//   final textPainter = TextPainter(
//     text: TextSpan(
//       text: text,
//       style: TextStyle(
//         fontSize: fontSize,
//         fontWeight: weight,
//         color: color,
//         fontFamily: font == 'monospace' ? 'monospace' : null,
//       ),
//     ),
//     textDirection: TextDirection.ltr,
//   );
//   textPainter.layout();
//   textPainter.paint(
//       canvas, Offset(x - textPainter.width / 2, y - textPainter.height / 2));
// }

/// ============ GAUGE PAINTER (گیج صنعتی حرفه‌ای با ظاهر آنالوگ) ============
///
/// ویژگی‌ها:
/// - حلقه بیرونی فلزی با گرادیان کروم
/// - خط‌کش مدرج با اعداد روی صفحه
/// - زون‌های رنگی: آبی (پایین)، قرمز (آلارم بالا)
/// - عقربه با طراحی حرفه‌ای (پهن در پایه، باریک در نوک) + سایه
/// - کاپ مرکزی برجسته
/// - نمایشگر دیجیتال مقدار در پایین
/// - اثر شیشه / انعکاس روی صفحه
/// - خطوط درجه‌بندی اصلی و فرعی
class GaugePainter extends CustomPainter {
  final ScadaWidget widget;
  final double blinkOpacity;

  GaugePainter(this.widget, {this.blinkOpacity = 1.0});

  static const double _startAngleRad = -225 * math.pi / 180;
  static const double _sweepAngleRad = 270 * math.pi / 180;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2 + 4;
    final outerR = math.min(size.width, size.height) / 2 - 2;
    final innerR = outerR - 14;
    final scaleR = innerR - 2;

    final alarmColor = _getAlarmColor();
    final primary = colorFromHex(widget.primaryColor);
    final color = alarmColor ?? primary;
    final textColor = colorFromHex(widget.textColor);
    final isAlarm = widget.isInAlarm && widget.alarm.enabled;
    final v = widget.scaledValue;
    final pct = _clamp((v - widget.minValue) /
        (widget.maxValue - widget.minValue == 0
            ? 1
            : (widget.maxValue - widget.minValue)));
    final valueAngle = _startAngleRad + pct * _sweepAngleRad;

    // === 1. حلقه بیرونی کروم/فلزی ===
    final bezelPaint = Paint()
      ..shader = ui.Gradient.linear(
        const Offset(0, 0),
        Offset(size.width, size.height),
        [
          const Color(0xFF5A5E6B),
          const Color(0xFF2E323D),
          const Color(0xFF6A6E7B),
          const Color(0xFF2E323D),
        ],
        [0.0, 0.3, 0.7, 1.0],
      );
    canvas.drawCircle(Offset(cx, cy), outerR, bezelPaint);

    // حلقه داخلی (مرز صفحه)
    canvas.drawCircle(
      Offset(cx, cy),
      innerR,
      Paint()..color = const Color(0xFF1A1E26),
    );
    canvas.drawCircle(
      Offset(cx, cy),
      innerR,
      Paint()
        ..color = const Color(0xFF3A3E48)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );

    // === 2. زون‌های رنگی آلارم ===
    if (widget.alarm.enabled && widget.maxValue != widget.minValue) {
      final hiRatio = ((widget.alarm.highThreshold - widget.minValue) /
              (widget.maxValue - widget.minValue))
          .clamp(0.0, 1.0);
      final loRatio = ((widget.alarm.lowThreshold - widget.minValue) /
              (widget.maxValue - widget.minValue))
          .clamp(0.0, 1.0);

      // زون قرمز بالا
      final hiStart = _startAngleRad + hiRatio * _sweepAngleRad;
      final hiSweep = (1 - hiRatio) * _sweepAngleRad;
      if (hiSweep > 0.01) {
        canvas.drawArc(
          Rect.fromCircle(center: Offset(cx, cy), radius: scaleR),
          hiStart,
          hiSweep,
          false,
          Paint()
            ..color = colorFromHex(widget.alarm.alarmColor)
                .withValues(alpha: isAlarm ? 0.35 : 0.18)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 8
            ..strokeCap = StrokeCap.butt,
        );
      }

      // زون آبی پایین
      final loSweep = loRatio * _sweepAngleRad;
      if (loSweep > 0.01) {
        canvas.drawArc(
          Rect.fromCircle(center: Offset(cx, cy), radius: scaleR),
          _startAngleRad,
          loSweep,
          false,
          Paint()
            ..color = const Color(0xFF3498DB).withValues(alpha: 0.18)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 8
            ..strokeCap = StrokeCap.butt,
        );
      }
    }

    // === 3. خطوط درجه‌بندی ===
    final tickStartR = scaleR - 4;
    final tickEndR = scaleR + 2;
    final midTickStartR = scaleR - 0;

    for (int i = 0; i <= 50; i++) {
      final theta = _startAngleRad + (i / 50) * _sweepAngleRad;
      final isMain = i % 5 == 0;
      final startR = isMain ? tickStartR - 4 : tickStartR;
      final endR = isMain ? tickEndR : midTickStartR;

      canvas.drawLine(
        Offset(cx + startR * math.cos(theta), cy + startR * math.sin(theta)),
        Offset(cx + endR * math.cos(theta), cy + endR * math.sin(theta)),
        Paint()
          ..color = isMain ? const Color(0xFFB0B4BE) : const Color(0xFF8A8E98)
          ..strokeWidth = isMain ? 2 : 1.5
          ..strokeCap = StrokeCap.round,
      );
    }

    // === 4. اعداد روی خط‌کش ===
    for (int i = 0; i <= 10; i++) {
      final theta = _startAngleRad + (i / 10) * _sweepAngleRad;
      final labelR = tickStartR - 14;
      if (labelR <= 0) break;
      final px = cx + labelR * math.cos(theta);
      final py = cy + labelR * math.sin(theta);

      final scaledVal =
          widget.minValue + (i / 10) * (widget.maxValue - widget.minValue);
      final label = scaledVal.abs() >= 1000
          ? '${(scaledVal / 1000).toStringAsFixed(0)}k'
          : (scaledVal == scaledVal.roundToDouble()
              ? scaledVal.toInt().toString()
              : scaledVal.toStringAsFixed(1));

      final tp = TextPainter(
        text: TextSpan(
          text: label,
          style: TextStyle(
            color: textColor.withValues(alpha: 0.75),
            fontSize: 9,
            fontWeight: FontWeight.w600,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(px - tp.width / 2, py - tp.height / 2));
    }

    // === 5. کمان مقدار اصلی ===
    final arcRect = Rect.fromCircle(center: Offset(cx, cy), radius: scaleR);

    // Glow
    canvas.drawArc(
      arcRect,
      _startAngleRad,
      pct * _sweepAngleRad,
      false,
      Paint()
        ..color = color.withValues(alpha: 0.3)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );

    // Main value arc
    canvas.drawArc(
      arcRect,
      _startAngleRad,
      pct * _sweepAngleRad,
      false,
      Paint()
        ..shader = ui.Gradient.sweep(
          Offset(cx, cy),
          [color.withValues(alpha: 0.6), color],
          [0.0, 1.0],
          TileMode.clamp,
          _startAngleRad,
          _startAngleRad + _sweepAngleRad,
        )
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round,
    );

    // === 6. عقربه حرفه‌ای ===
    final tipR = scaleR - 16;
    const baseR = -12;

    final tip = Offset(
      cx + tipR * math.cos(valueAngle),
      cy + tipR * math.sin(valueAngle),
    );
    final base1 = Offset(
      cx + baseR * math.cos(valueAngle + math.pi / 2.5),
      cy + baseR * math.sin(valueAngle + math.pi / 2.5),
    );
    final base2 = Offset(
      cx + baseR * math.cos(valueAngle - math.pi / 2.5),
      cy + baseR * math.sin(valueAngle - math.pi / 2.5),
    );

    // سایه عقربه
    final shadowPath = Path()
      ..moveTo(tip.dx + 1.5, tip.dy + 1.5)
      ..lineTo(base1.dx + 1.5, base1.dy + 1.5)
      ..lineTo(base2.dx + 1.5, base2.dy + 1.5)
      ..close();
    canvas.drawPath(
      shadowPath,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.25)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
    );

    // بدنه عقربه
    final needlePath = Path()
      ..moveTo(tip.dx, tip.dy)
      ..lineTo(base1.dx, base1.dy)
      ..lineTo(base2.dx, base2.dy)
      ..close();
    canvas.drawPath(
      needlePath,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(cx, cy - 20),
          Offset(cx, cy + 20),
          [
            color.withValues(alpha: 0.9),
            color,
          ],
        ),
    );

    // === 7. کاپ مرکزی ===
    canvas.drawCircle(
      Offset(cx, cy),
      7,
      Paint()
        ..shader = ui.Gradient.radial(
          Offset(cx - 2, cy - 2),
          8,
          [
            const Color(0xFF6A6E7B),
            const Color(0xFF2E323D),
          ],
        ),
    );
    canvas.drawCircle(
      Offset(cx, cy),
      3.5,
      Paint()..color = const Color(0xFFB0B4BE),
    );

    // === 8. نمایشگر دیجیتال ===
    final displayY = cy + scaleR * 0.6;
    const displayW = 56.0;
    const displayH = 22.0;
    final displayRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
          center: Offset(cx, displayY), width: displayW, height: displayH),
      const Radius.circular(4),
    );
    canvas.drawRRect(
      displayRect,
      Paint()
        ..shader = ui.Gradient.linear(
          const Offset(0, 0),
          const Offset(0, 22),
          [
            const Color(0xFF0D1117),
            const Color(0xFF161B22),
          ],
        ),
    );
    canvas.drawRRect(
      displayRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = const Color(0xFF3A3E48),
    );

    // متن نمایشگر
    final displayText = v.toStringAsFixed(1);
    final tp = TextPainter(
      text: TextSpan(
        text: displayText,
        style: TextStyle(
          color: isAlarm ? const Color(0xFFE74C3C) : const Color(0xFF4CAF50),
          fontSize: 13,
          fontWeight: FontWeight.w700,
          fontFamily: 'monospace',
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(cx - tp.width / 2, displayY - tp.height / 2));

    // === 9. برچسب و واحد ===
    // Unit
    if (widget.unit.isNotEmpty) {
      _drawText(canvas, cx, displayY + displayH / 2 + 14, widget.unit, 11,
          textColor.withValues(alpha: 0.6),
          align: TextAlign.center);
    }

    // Label
    _drawText(canvas, cx, size.height - 8, widget.label, 9,
        textColor.withValues(alpha: 0.7),
        align: TextAlign.center);

    // === 10. اثر انعکاس شیشه ===
    final glassRect =
        Rect.fromCircle(center: Offset(cx - 2, cy - 2), radius: innerR);
    canvas.clipPath(Path()..addOval(glassRect));

    canvas.drawRect(
      glassRect,
      Paint()
        ..shader = ui.Gradient.linear(
          const Offset(0, 0),
          Offset(size.width, size.height),
          [
            Colors.white.withValues(alpha: 0.10),
            Colors.transparent,
            Colors.transparent,
            Colors.white.withValues(alpha: 0.03),
          ],
          [0.0, 0.3, 0.7, 1.0],
        ),
    );
  }

  Color? _getAlarmColor() {
    if (!widget.alarm.enabled) return null;
    if (widget.isInAlarm) return colorFromHex(widget.alarm.alarmColor);
    return null;
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}


class AnalogGaugePainter extends CustomPainter {
  final ScadaWidget widget;
  final double blinkOpacity;

  AnalogGaugePainter(this.widget, {this.blinkOpacity = 1.0});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final radius = math.min(cx, cy) * 0.7;
    final alarmColor = _getAlarmColor();
    final primary = colorFromHex(widget.primaryColor);
    final color = alarmColor ?? primary;

    // Background
    _drawBackground(canvas, size, widget);

    const startAngle = -225.0;
    const endAngle = 45.0;
    final v = widget.scaledValue;
    final pct =
        _clamp((v - widget.minValue) / (widget.maxValue - widget.minValue));
    final valueAngle = startAngle + pct * (endAngle - startAngle);

    // Background arc with glow
    final trackPaint = Paint()
      ..color = const Color(0xFF283850)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: Offset(cx, cy), radius: radius),
      _degToRad(startAngle),
      _degToRad(endAngle - startAngle),
      false,
      trackPaint,
    );

    // Value arc with gradient and glow
    final arcRect = Rect.fromCircle(center: Offset(cx, cy), radius: radius);

    // Glow effect
    final glowPaint = Paint()
      ..color = color.withValues(alpha: 0.4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 20
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10);

    canvas.drawArc(arcRect, _degToRad(startAngle),
        _degToRad(valueAngle - startAngle), false, glowPaint);

    // Main arc with gradient
    final valuePaint = Paint()
      ..shader = ui.Gradient.sweep(
        Offset(cx, cy),
        [color.withValues(alpha: 0.6), color, color],
        [0.0, 0.5, 1.0],
        TileMode.clamp,
        _degToRad(startAngle),
        _degToRad(endAngle),
      )
      ..style = PaintingStyle.stroke
      ..strokeWidth = 12
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(arcRect, _degToRad(startAngle),
        _degToRad(valueAngle - startAngle), false, valuePaint);

    // Needle with shadow
    final needleRad = _degToRad(valueAngle);
    final nx = cx + (radius - 20) * math.cos(needleRad);
    final ny = cy + (radius - 20) * math.sin(needleRad);

    // Needle shadow
    canvas.drawLine(
      Offset(cx + 2, cy + 2),
      Offset(nx + 2, ny + 2),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.3)
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round,
    );

    // Needle
    canvas.drawLine(
      Offset(cx, cy),
      Offset(nx, ny),
      Paint()
        ..color = color
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );

    // Center dot with gradient
    final centerGradient = Paint()
      ..shader = ui.Gradient.radial(
        Offset(cx - 2, cy - 2),
        10,
        [
          Colors.white.withValues(alpha: 0.3),
          color,
          color.withValues(alpha: 0.8)
        ],
        [0.0, 0.3, 1.0],
      );
    canvas.drawCircle(Offset(cx, cy), 8, centerGradient);

    // Highlight on center
    canvas.drawCircle(
      Offset(cx - 2, cy - 2),
      3,
      Paint()..color = Colors.white.withValues(alpha: 0.5),
    );

    // Value text with shadow
    _drawTextWithShadow(canvas, cx, cy + 28, v.toStringAsFixed(1),
        size.width > 120 ? 20 : 16, color,
        weight: FontWeight.bold);

    // Unit
    if (widget.unit.isNotEmpty) {
      _drawText(canvas, cx, cy + 46, widget.unit, 12,
          colorFromHex(widget.textColor).withValues(alpha: 0.7),
          align: TextAlign.center);
    }

    // Label with glass effect
    final labelBg = RRect.fromRectAndRadius(
      Rect.fromCenter(
          center: Offset(cx, size.height - 16),
          width: size.width - 20,
          height: 20),
      const Radius.circular(10),
    );
    canvas.drawRRect(
        labelBg, Paint()..color = Colors.black.withValues(alpha: 0.2));
    _drawText(canvas, cx, size.height - 12, widget.label, 10,
        colorFromHex(widget.textColor).withValues(alpha: 0.8),
        align: TextAlign.center);

    // Scale marks
    for (int i = 0; i <= 10; i++) {
      final angle = startAngle + (endAngle - startAngle) * (i / 10);
      final rad = _degToRad(angle);
      final innerR = radius - 22;
      final outerR = radius - 16;
      final x1 = cx + innerR * math.cos(rad);
      final y1 = cy + innerR * math.sin(rad);
      final x2 = cx + outerR * math.cos(rad);
      final y2 = cy + outerR * math.sin(rad);
      canvas.drawLine(
        Offset(x1, y1),
        Offset(x2, y2),
        Paint()
          ..color = Colors.white.withValues(alpha: i % 5 == 0 ? 0.6 : 0.3)
          ..strokeWidth = i % 5 == 0 ? 2 : 1,
      );
    }
  }

  Color? _getAlarmColor() {
    if (!widget.alarm.enabled) return null;
    if (widget.isInAlarm) return colorFromHex(widget.alarm.alarmColor);
    return null;
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

