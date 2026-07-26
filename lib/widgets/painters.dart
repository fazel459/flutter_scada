import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../models/widget_model.dart';
import '../utils/constants.dart';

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

  static const double _startAngleDeg = -225.0;
  static const double _endAngleDeg = 45.0;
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
          hiStart, hiSweep, false,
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
          _startAngleRad, loSweep, false,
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
          ..color = isMain
              ? const Color(0xFFB0B4BE)
              : const Color(0xFF8A8E98)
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
      arcRect, _startAngleRad, pct * _sweepAngleRad, false,
      Paint()
        ..color = color.withValues(alpha: 0.3)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );

    // Main value arc
    canvas.drawArc(
      arcRect, _startAngleRad, pct * _sweepAngleRad, false,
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
      Rect.fromCenter(center: Offset(cx, displayY), width: displayW, height: displayH),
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
    final glassRect = Rect.fromCircle(
        center: Offset(cx - 2, cy - 2), radius: innerR);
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

/// ============ ANALOG GAUGE PAINTER (گیج کلاسیک آنالوگ با صفحه روشن) ============
///
/// گیج آنالوگ کلاسیک با صفحه کرم روشن، متفاوت از Gauge تیره پروژه:
/// - صفحه روشن کرم (#F5F0E8) به جای پس‌زمینه تیره
/// - زاویه شروع ۱۴۰ درجه (به جای ۲۲۵-)
/// - عقربه قرمز ثابت (نه از primaryColor)
/// - خطوط مشکی روی صفحه روشن
/// - کمان رنگ ساده بدون Glow/Sweep
/// - کمان پس‌زمینه خاکستری برای دید بهتر
/// - نمایشگر LCD در پایین
/// - بدون label/unit
class AnalogGaugePainter extends CustomPainter {
  final ScadaWidget widget;
  final double blinkOpacity;

  AnalogGaugePainter(this.widget, {this.blinkOpacity = 1.0});

  static const double startAngle = 140 * math.pi / 180;
  static const double sweepAngle = 260 * math.pi / 180;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2 + 4;
    final outerR = math.min(size.width, size.height) / 2 - 2;
    final innerR = outerR - 14;
    final scaleR = innerR - 2;

    final alarmColor = _getAlarmColor();
    final primary = colorFromHex(widget.primaryColor);
    final arcColor = alarmColor ?? primary;
    final isAlarm = widget.isInAlarm && widget.alarm.enabled;
    final v = widget.scaledValue;
    final pct = _clamp((v - widget.minValue) /
        (widget.maxValue - widget.minValue == 0
            ? 1
            : (widget.maxValue - widget.minValue)));
    final valueAngle = startAngle + pct * sweepAngle;

    // === 1. حلقه بیرونی تیره (متالیک تیره) ===
    final bezelPaint = Paint()
      ..shader = ui.Gradient.linear(
        const Offset(0, 0),
        Offset(size.width, size.height),
        [
          const Color(0xFF3A3D45),
          const Color(0xFF1A1C23),
          const Color(0xFF4A4D55),
          const Color(0xFF1A1C23),
        ],
        [0.0, 0.3, 0.7, 1.0],
      );
    canvas.drawCircle(Offset(cx, cy), outerR, bezelPaint);

    // حلقه داخلی (صفحه گیج) -- رنگ کرم روشن
    canvas.drawCircle(
      Offset(cx, cy),
      innerR,
      Paint()..color = const Color(0xFFF5F0E8),
    );
    canvas.drawCircle(
      Offset(cx, cy),
      innerR,
      Paint()
        ..color = const Color(0xFFC8C2B8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    // === 2. خطوط درجه‌بندی مشکی ===
    final tickStartR = innerR - 10;
    final tickEndR = innerR - 2;
    final midTickStartR = innerR - 6;

    final tickPaint = Paint()
      ..color = const Color(0xFF444444)
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;

    final midTickPaint = Paint()
      ..color = const Color(0xFF222222)
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;

    // زون‌های رنگی
    _drawColorZones(canvas, cx, cy, scaleR, isAlarm);

    // خطوط درجه‌بندی
    for (var i = 0; i <= 50; i++) {
      final theta = startAngle + (i / 50) * sweepAngle;
      final isMain = i % 5 == 0;
      final start = isMain ? tickStartR - 4 : tickStartR;
      final end = isMain ? tickEndR : midTickStartR;

      final p1 = Offset(
        cx + start * math.cos(theta),
        cy + start * math.sin(theta),
      );
      final p2 = Offset(
        cx + end * math.cos(theta),
        cy + end * math.sin(theta),
      );
      canvas.drawLine(p1, p2, isMain ? midTickPaint : tickPaint);
    }

    // === 3. اعداد مشکی روی خط‌کش ===
    for (var i = 0; i <= 10; i++) {
      final theta = startAngle + (i / 10) * sweepAngle;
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
          style: const TextStyle(
            color: Color(0xFF222222),
            fontSize: 10,
            fontWeight: FontWeight.w700,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(px - tp.width / 2, py - tp.height / 2));
    }

    // === 4. کمان پس‌زمینه (خاکستری روشن برای نمایش مسیر) ===
    final arcRect = Rect.fromCircle(center: Offset(cx, cy), radius: scaleR);
    canvas.drawArc(
      arcRect, startAngle, sweepAngle, false,
      Paint()
        ..color = const Color(0xFFDDD8D0)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 8
        ..strokeCap = StrokeCap.round,
    );

    // کمان مقدار فعال
    final valuePaint = Paint()
      ..color = arcColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      arcRect, startAngle, sweepAngle * pct.clamp(0.0, 1.0), false, valuePaint,
    );

    // === 5. عقربه قرمز ===
    _drawNeedle(canvas, cx, cy, scaleR, valueAngle);

    // === 6. کاپ مرکزی نقره‌ای ===
    canvas.drawCircle(
      Offset(cx, cy),
      9,
      Paint()
        ..shader = ui.Gradient.radial(
          Offset(cx - 2, cy - 2),
          10,
          [
            const Color(0xFFC0C0C0),
            const Color(0xFF808080),
            const Color(0xFF505050),
          ],
          [0.0, 0.6, 1.0],
        ),
    );
    canvas.drawCircle(
      Offset(cx, cy),
      4,
      Paint()..color = const Color(0xFFE0E0E0),
    );

    // === 7. نمایشگر دیجیتال LCD ===
    _drawDigitalDisplay(canvas, cx, cy, innerR, v, isAlarm);

    // === 8. اثر شیشه ===
    _drawGlassReflection(canvas, cx, cy, innerR);
  }

  void _drawColorZones(Canvas canvas, double cx, double cy, double r, bool isAlarm) {
    if (!widget.alarm.enabled ||
        widget.maxValue == widget.minValue) {
      return;
    }

    final hiRatio = ((widget.alarm.highThreshold - widget.minValue) /
            (widget.maxValue - widget.minValue))
        .clamp(0.0, 1.0);
    final loRatio = ((widget.alarm.lowThreshold - widget.minValue) /
            (widget.maxValue - widget.minValue))
        .clamp(0.0, 1.0);

    // زون قرمز بالا
    final hiStart = startAngle + hiRatio * sweepAngle;
    final hiSweep = (1 - hiRatio) * sweepAngle;
    if (hiSweep > 0.01) {
      final alarmPaint = Paint()
        ..color = const Color(0xFFE74C3C).withValues(alpha: isAlarm ? 0.45 : 0.25)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10
        ..strokeCap = StrokeCap.butt;
      canvas.drawArc(
        Rect.fromCircle(center: Offset(cx, cy), radius: r),
        hiStart, hiSweep, false, alarmPaint,
      );
    }

    // زون آبی پایین
    final loSweep = loRatio * sweepAngle;
    if (loSweep > 0.01) {
      final alarmPaint = Paint()
        ..color = const Color(0xFF2980B9).withValues(alpha: 0.25)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10
        ..strokeCap = StrokeCap.butt;
      canvas.drawArc(
        Rect.fromCircle(center: Offset(cx, cy), radius: r),
        startAngle, loSweep, false, alarmPaint,
      );
    }
  }

  void _drawNeedle(Canvas canvas, double cx, double cy, double r, double angle) {
    final tipR = r - 18;
    const baseR = -14;

    final tip = Offset(
      cx + tipR * math.cos(angle),
      cy + tipR * math.sin(angle),
    );
    final base1 = Offset(
      cx + baseR * math.cos(angle + math.pi / 2.5),
      cy + baseR * math.sin(angle + math.pi / 2.5),
    );
    final base2 = Offset(
      cx + baseR * math.cos(angle - math.pi / 2.5),
      cy + baseR * math.sin(angle - math.pi / 2.5),
    );

    // سایه عقربه
    final shadowPath = Path()
      ..moveTo(tip.dx + 2, tip.dy + 2)
      ..lineTo(base1.dx + 2, base1.dy + 2)
      ..lineTo(base2.dx + 2, base2.dy + 2)
      ..close();
    canvas.drawPath(
      shadowPath,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.3)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
    );

    // بدنه عقربه قرمز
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
            const Color(0xFFE74C3C).withValues(alpha: 0.9),
            const Color(0xFFC0392B),
          ],
        ),
    );
  }

  void _drawDigitalDisplay(Canvas canvas, double cx, double cy, double innerR, double value, bool isAlarm) {
    final displayY = cy + innerR * 0.65;
    const displayW = 56.0;
    const displayH = 22.0;
    final displayRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(cx, displayY),
        width: displayW,
        height: displayH,
      ),
      const Radius.circular(4),
    );

    // بدنه LCD
    canvas.drawRRect(
      displayRect,
      Paint()
        ..shader = ui.Gradient.linear(
          const Offset(0, 0),
          const Offset(0, 22),
          [
            const Color(0xFF0A0E14),
            const Color(0xFF141820),
          ],
        ),
    );

    // حاشیه LCD
    canvas.drawRRect(
      displayRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = const Color(0xFF2A2E38),
    );

    // متن LCD
    final displayText = value.toStringAsFixed(1);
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
    tp.paint(
      canvas,
      Offset(cx - tp.width / 2, displayY - tp.height / 2),
    );
  }

  void _drawGlassReflection(Canvas canvas, double cx, double cy, double r) {
    final glassRect = Rect.fromCircle(center: Offset(cx, cy), radius: r);
    canvas.clipPath(
      Path()..addOval(glassRect),
    );

    final reflectionPaint = Paint()
      ..shader = ui.Gradient.linear(
        const Offset(0, 0),
        Offset(r * 2, r * 2),
        [
          Colors.white.withValues(alpha: 0.15),
          Colors.transparent,
          Colors.transparent,
          Colors.white.withValues(alpha: 0.04),
        ],
        [0.0, 0.3, 0.7, 1.0],
      );
    canvas.drawRect(glassRect, reflectionPaint);
  }

  Color? _getAlarmColor() {
    if (!widget.alarm.enabled) return null;
    if (widget.isInAlarm) return colorFromHex(widget.alarm.alarmColor);
    return null;
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
/// ============ VERTICAL TANK PAINTER (با افکت 3D) ============
class VerticalTankPainter extends CustomPainter {
  final ScadaWidget widget;
  final double blinkOpacity;
  VerticalTankPainter(this.widget, {this.blinkOpacity = 1.0});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final v = widget.scaledValue;
    final pct =
        _clamp((v - widget.minValue) / (widget.maxValue - widget.minValue));
    final alarmColor = _getAlarmColor();
    final primary = colorFromHex(widget.primaryColor);
    final color = alarmColor ?? primary;

    // Background
    _drawBackground(canvas, size, widget);

    const tankX = 20.0;
    final tankW = size.width - 40;
    const tankY = 30.0;
    final tankH = size.height - 70;

    // Tank body with 3D effect
    final tankRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(tankX, tankY, tankW, tankH),
      const Radius.circular(8),
    );

    // Tank shadow
    canvas.drawRRect(
      tankRect.shift(const Offset(3, 3)),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.4)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );

    // Tank gradient background
    canvas.drawRRect(
      tankRect,
      Paint()
        ..shader = ui.Gradient.linear(
          const Offset(tankX, tankY),
          Offset(tankX + tankW, tankY),
          [
            const Color(0xFF1A2535),
            const Color(0xFF2A3848),
            const Color(0xFF1A2535)
          ],
          [0.0, 0.5, 1.0],
        ),
    );

    // Tank border with metallic effect
    canvas.drawRRect(
      tankRect,
      Paint()
        ..shader = ui.Gradient.linear(
          const Offset(tankX, tankY),
          Offset(tankX + tankW, tankY),
          [
            const Color(0xFF4A5868),
            const Color(0xFF6A7A8A),
            const Color(0xFF4A5868)
          ],
          [0.0, 0.5, 1.0],
        )
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );

    // Liquid fill with gradient and wave effect
    final fillH = tankH * pct;
    if (fillH > 4) {
      final fillRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(
            tankX + 3, tankY + tankH - fillH + 3, tankW - 6, fillH - 6),
        const Radius.circular(5),
      );

      // Liquid gradient
      canvas.drawRRect(
        fillRect,
        Paint()
          ..shader = ui.Gradient.linear(
            Offset(tankX, tankY + tankH - fillH),
            Offset(tankX + tankW, tankY + tankH - fillH),
            [color.withValues(alpha: 0.6), color, color.withValues(alpha: 0.6)],
            [0.0, 0.5, 1.0],
          ),
      );

      // Liquid surface highlight
      canvas.drawLine(
        Offset(tankX + 8, tankY + tankH - fillH + 6),
        Offset(tankX + tankW - 8, tankY + tankH - fillH + 6),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.4)
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round,
      );

      // Bubbles effect
      final random = math.Random(42);
      for (int i = 0; i < 5; i++) {
        final bx = tankX + 10 + random.nextDouble() * (tankW - 20);
        final by =
            tankY + tankH - fillH + 15 + random.nextDouble() * (fillH - 25);
        final br = 2 + random.nextDouble() * 3;
        canvas.drawCircle(
          Offset(bx, by),
          br,
          Paint()..color = Colors.white.withValues(alpha: 0.2),
        );
      }
    }

    // Level lines with glow
    for (final l in [0.25, 0.5, 0.75]) {
      final y = tankY + tankH * (1 - l);
      canvas.drawLine(
        Offset(tankX + 5, y),
        Offset(tankX + tankW - 5, y),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.15)
          ..strokeWidth = 1,
      );
      // Level label
      _drawText(canvas, tankX + tankW + 5, y + 3, '${(l * 100).toInt()}%', 8,
          Colors.white.withValues(alpha: 0.4),
          align: TextAlign.left);
    }

    // Glass reflection
    final reflectionPath = Path()
      ..moveTo(tankX + 5, tankY + 5)
      ..lineTo(tankX + 15, tankY + 5)
      ..lineTo(tankX + 8, tankY + tankH - 5)
      ..lineTo(tankX + 5, tankY + tankH - 5)
      ..close();
    canvas.drawPath(
      reflectionPath,
      Paint()
        ..shader = ui.Gradient.linear(
          const Offset(tankX, tankY),
          const Offset(tankX + 15, tankY),
          [
            Colors.white.withValues(alpha: 0.1),
            Colors.white.withValues(alpha: 0.02)
          ],
        ),
    );

    // Value display
    _drawTextWithShadow(canvas, cx, tankY + tankH / 2,
        '${v.toStringAsFixed(1)}${widget.unit}', 16, Colors.white,
        weight: FontWeight.bold);

    // Label
    _drawText(canvas, cx, size.height - 10, widget.label, 10,
        colorFromHex(widget.textColor).withValues(alpha: 0.7),
        align: TextAlign.center);
  }

  Color? _getAlarmColor() {
    if (!widget.alarm.enabled) return null;
    if (widget.isInAlarm) return colorFromHex(widget.alarm.alarmColor);
    return null;
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

/// ============ HORIZONTAL TANK PAINTER ============
class HorizontalTankPainter extends CustomPainter {
  final ScadaWidget widget;
  final double blinkOpacity;
  HorizontalTankPainter(this.widget, {this.blinkOpacity = 1.0});

  @override
  void paint(Canvas canvas, Size size) {
    // 1. هم‌ترازی پیکسلی مرکزها
    final cx = (size.width / 2).roundToDouble();
    final cy = (size.height / 2).roundToDouble(); // بسیار مهم برای بیضی‌ها

    final v = widget.scaledValue;
    final pct =
        _clamp((v - widget.minValue) / (widget.maxValue - widget.minValue));
    final alarmColor = _getAlarmColor();
    final primary = colorFromHex(widget.primaryColor);
    final color = alarmColor ?? primary;

    _drawBackground(canvas, size, widget);

    const tankX = 15.0;
    // 2. هم‌ترازی پیکسلی ابعاد تانک
    final tankW = (size.width - 30).roundToDouble();
    const tankY = 20.0;
    final tankH = (size.height - 55).roundToDouble(); // بسیار مهم برای بیضی‌ها

    final fillW = tankW * pct;

    // ✅ End cap left
    canvas.drawOval(
      Rect.fromCenter(center: Offset(tankX + 12, cy), width: 24, height: tankH),
      Paint()
        ..filterQuality = ui.FilterQuality.none // جلوگیری از ماتی گرادیانت
        ..shader = ui.Gradient.linear(
          const Offset(tankX, tankY),
          Offset(tankX + 24, tankY + tankH),
          [
            const Color(0xFF2A3545),
            const Color(0xFF3A4858),
            const Color(0xFF2A3545)
          ],
          [0.0, 0.5, 1.0],
        ),
    );
    // End cap left border
    canvas.drawOval(
      Rect.fromCenter(center: Offset(tankX + 12, cy), width: 24, height: tankH),
      Paint()
        ..color = const Color(0xFF5A6A7A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    // ✅ End cap right
    canvas.drawOval(
      Rect.fromCenter(
          center: Offset(tankX + tankW - 12, cy), width: 24, height: tankH),
      Paint()
        ..filterQuality = ui.FilterQuality.none
        ..shader = ui.Gradient.linear(
          Offset(tankX + tankW - 24, tankY),
          Offset(tankX + tankW, tankY + tankH),
          [
            const Color(0xFF2A3545),
            const Color(0xFF3A4858),
            const Color(0xFF2A3545)
          ],
          [0.0, 0.5, 1.0],
        ),
    );
    canvas.drawOval(
      Rect.fromCenter(
          center: Offset(tankX + tankW - 12, cy), width: 24, height: tankH),
      Paint()
        ..color = const Color(0xFF5A6A7A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    // ✅ Tank body
    canvas.drawRect(
      Rect.fromLTWH(tankX + 12, tankY, tankW - 24, tankH),
      Paint()
        ..filterQuality = ui.FilterQuality.none
        ..shader = ui.Gradient.linear(
          const Offset(tankX, tankY),
          Offset(tankX, tankY + tankH),
          [
            const Color(0xFF2A3545),
            const Color(0xFF1A2535),
            const Color(0xFF2A3545)
          ],
          [0.0, 0.6, 0.9],
        ),
    );
    // Tank body border
    canvas.drawRect(
      Rect.fromLTWH(tankX + 12, tankY, tankW - 24, tankH),
      Paint()
        ..color = const Color(0xFF5A6A7A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    // ✅ خطوط تزئینی
    for (final ratio in [0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8, 0.9]) {
      final lineX =
          (tankX + 12 + (tankW - 24) * ratio).roundToDouble(); // هم‌ترازی خطوط
      canvas.drawLine(
        Offset(lineX, tankY + 2),
        Offset(lineX, tankY + tankH - 2),
        Paint()
          ..color = const Color(0xFF4A5A6A).withValues(alpha: 0.3)
          ..strokeWidth = 1,
      );
    }

    // ✅ Fill
    // برای جلوگیری از محاسبات اعشاری درون if، ابتدا چک می‌کنیم
    if (fillW > 4) {
      final safeFillW = fillW.roundToDouble(); // هم‌ترازی پیکسلی عرض مایع

      final fillRect = Rect.fromLTWH(
        tankX + 14,
        tankY + 3,
        (safeFillW - 4).clamp(0.0, tankW - 28),
        tankH - 6,
      );

      // Fill glow (کاهش بلور از 6 به 3 تا تار و مات نکند)
      canvas.drawRect(
        fillRect,
        Paint()
          ..color = color.withValues(alpha: 0.2)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
      );

      // Fill gradient
      canvas.drawRect(
        fillRect,
        Paint()
          ..filterQuality = ui.FilterQuality.none
          ..shader = ui.Gradient.linear(
            const Offset(tankX, tankY),
            Offset(tankX, tankY + tankH),
            [
              color.withValues(alpha: 0.5),
              color.withValues(alpha: 0.9),
              color.withValues(alpha: 0.5)
            ],
            [0.0, 0.5, 1.0],
          ),
      );

      // Fill surface line
      canvas.drawLine(
        Offset(tankX + 14 + safeFillW - 4, tankY + 6),
        Offset(tankX + 14 + safeFillW - 4, tankY + tankH - 6),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.3)
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round,
      );
    }

    // ✅ Scale marks
    for (final ratio in [0.25, 0.5, 0.75]) {
      final markX =
          (tankX + 12 + (tankW - 24) * ratio).roundToDouble(); // هم‌ترازی
      canvas.drawLine(
        Offset(markX, tankY + tankH + 2),
        Offset(markX, tankY + tankH + 8),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.8)
          ..strokeWidth = 1,
      );
      final labelVal =
          widget.minValue + (widget.maxValue - widget.minValue) * ratio;
      _drawText(canvas, markX, tankY + tankH + 14, labelVal.toStringAsFixed(0),
          8, colorFromHex(widget.textColor).withValues(alpha: 0.8),
          align: TextAlign.center);
    }

    // Value
    _drawTextWithShadow(canvas, cx, cy + 5,
        '${v.toStringAsFixed(1)}${widget.unit}', 14, Colors.white,
        weight: FontWeight.bold);

    // Label
    _drawText(canvas, cx, size.height - 8, widget.label, 10,
        colorFromHex(widget.textColor).withValues(alpha: 0.6),
        align: TextAlign.center);
  }

  Color? _getAlarmColor() {
    if (!widget.alarm.enabled) return null;
    if (widget.isInAlarm) return colorFromHex(widget.alarm.alarmColor);
    return null;
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

/// ============ TEMPERATURE PAINTER (با افکت ترمومتر واقعی) ============
class TemperaturePainter extends CustomPainter {
  final ScadaWidget widget;
  final double blinkOpacity;
  TemperaturePainter(this.widget, {this.blinkOpacity = 1.0});

  @override
  void paint(Canvas canvas, Size size) {
    // 1. هم‌ترازی پیکسلی برای مرکز
    final cx = (size.width / 2).roundToDouble();
    final v = widget.scaledValue;
    final pct =
        _clamp((v - widget.minValue) / (widget.maxValue - widget.minValue));
    final alarmColor =
        widget.isInAlarm ? colorFromHex(widget.alarm.alarmColor) : null;

    // Temperature-based color
    Color color;
    if (alarmColor != null) {
      color = alarmColor;
    } else if (v > 80) {
      color = const Color(0xFFEF4444);
    } else if (v > 50) {
      color = const Color(0xFFF97316);
    } else if (v > 25) {
      color = const Color(0xFFEAB308);
    } else {
      color = const Color(0xFF3B82F6);
    }

    _drawBackground(canvas, size, widget);

    const tubeW = 16.0;
    // 2. هم‌ترازی پیکسلی برای ارتفاع و موقعیت‌ها
    final tubeH = math.max(40.0, size.height - 90).roundToDouble();
    const tubeY = 25.0;
    final bulbR = math.min(22.0, size.width / 2 - 8).roundToDouble();
    final bulbCY =
        math.min(tubeY + tubeH + 12, size.height - bulbR - 20).roundToDouble();

    // ✅ Tube shadow (کاهش شدید بلور از 4 به 2)
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(cx - tubeW / 2 + 2, tubeY + 2, tubeW, tubeH),
        const Radius.circular(8),
      ),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.3)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6), // کاهش بلور
    );

    // ✅ Tube background
    canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(cx - tubeW / 2, tubeY, tubeW, tubeH),
          const Radius.circular(8),
        ),
        Paint()
          ..filterQuality = ui.FilterQuality.none // جلوگیری از ماتی گرادیانت

        );

    // ✅ Tube border
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(cx - tubeW / 2, tubeY, tubeW, tubeH),
        const Radius.circular(8),
      ),
      Paint()
        ..color = const Color(0xFF5A6A7A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    // Glass reflection
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(cx - tubeW / 2 + 2, tubeY + 2, 4, tubeH - 4),
        const Radius.circular(6),
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.15),
    );

    // ✅ Mercury/Fill
    final fillH = tubeH * pct;
    if (fillH > 2) {
      final safeFillH =
          fillH.roundToDouble(); // هم‌ترازی پیکسلی برای ارتفاع پر شده

      // ✅ Glow (کاهش شدید بلور از 8 به 3)
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(cx - tubeW / 2 - 4, tubeY + tubeH - safeFillH - 4,
              tubeW + 8, safeFillH + 8),
          const Radius.circular(10),
        ),
        Paint()
          ..color = color.withValues(alpha: 0.3)
          ..maskFilter =
              const MaskFilter.blur(BlurStyle.normal, 3), // کاهش بلور
      );

      // Fill gradient
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(cx - tubeW / 2 + 3, tubeY + tubeH - safeFillH,
              tubeW - 6, safeFillH),
          const Radius.circular(5),
        ),
        Paint()
          ..filterQuality = ui.FilterQuality.none
          ..shader = ui.Gradient.linear(
            Offset(cx - tubeW / 2, tubeY),
            Offset(cx + tubeW / 2, tubeY),
            [
              color.withValues(alpha: 0.7),
              color,
              // color.withValues(alpha: 0.7),
            ],
          ),
      );
    }

    // ✅ Bulb shadow (کاهش بلور از 6 به 2)
    canvas.drawCircle(
      Offset(cx + 2, bulbCY + 3),
      bulbR,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.4)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2), // کاهش بلور
    );

    // Bulb gradient
    canvas.drawCircle(
      Offset(cx, bulbCY),
      bulbR,
      Paint()
        ..filterQuality = ui.FilterQuality.none
        ..shader = ui.Gradient.radial(
          Offset(cx - 5, bulbCY - 4),
          bulbR,
          [
            color.withValues(alpha: 0.9),
            color,
            color.withValues(alpha: 0.6),
          ],
          [0.0, 0.5, 1.0],
        ),
    );

    // Bulb highlight
    canvas.drawCircle(
      Offset(cx - 6, bulbCY - 6),
      6,
      Paint()..color = Colors.white.withValues(alpha: 0.4),
    );

    // ✅ Bulb glow (کاهش بلور از 10 به 4)
    canvas.drawCircle(
      Offset(cx, bulbCY),
      bulbR + 8,
      Paint()
        ..color = color.withValues(alpha: 0.2)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4), // کاهش بلور
    );

    // ✅ Bulb border
    canvas.drawCircle(
      Offset(cx, bulbCY),
      bulbR,
      Paint()
        ..color = const Color(0xFF5A6A7A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    // ✅ اتصال لوله به حباب (با اعداد گرد شده خطای دید برطرف می‌شود)
    canvas.drawRect(
      Rect.fromLTWH(cx - tubeW / 2 + 3, tubeY + tubeH - 2, tubeW - 6,
          (bulbCY - tubeY - tubeH + 4).roundToDouble()),
      Paint()..color = color.withValues(alpha: pct > 0 ? 0.8 : 0.2),
    );

    // Scale marks
    for (final l in [0.0, 0.25, 0.5, 0.75, 1.0]) {
      final y =
          (tubeY + tubeH * (1 - l)).roundToDouble(); // گرد کردن خطوط مقیاس
      canvas.drawLine(
        Offset(cx + tubeW / 2 + 4, y),
        Offset(cx + tubeW / 2 + 12, y),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.5)
          ..strokeWidth = l == 0.5 ? 2 : 1,
      );
      final value = widget.minValue + (widget.maxValue - widget.minValue) * l;
      _drawText(canvas, cx + tubeW / 2 + 16, y + 3, value.toStringAsFixed(0), 9,
          colorFromHex(widget.textColor).withValues(alpha: 0.6),
          align: TextAlign.left);
    }

    // Value display
    _drawTextWithShadow(canvas, cx, size.height - 12,
        '${v.toStringAsFixed(1)}${widget.unit}', 13, color,
        weight: FontWeight.bold);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

/// ============ LED PAINTER (با افکت Glow) ============
class LedPainter extends CustomPainter {
  final ScadaWidget widget;
  final double blinkOpacity; // برای چشمک زدن (0.0 - 1.0)
  LedPainter(this.widget, {this.blinkOpacity = 1.0});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2 - 6;
    final on = widget.boolValue || widget.value > 0;
    final color = on
        ? colorFromHex(widget.activeColor)
        : colorFromHex(widget.inactiveColor);
    final r = math.min(size.width, size.height) / 2 - 14;

    // Background
    // _drawBackground(canvas, size, widget);

    // LED housing (bezel)
    canvas.drawCircle(
      Offset(cx, cy),
      r + 6,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(cx - r, cy - r),
          Offset(cx + r, cy + r),
          [
            const Color(0xFF5A6A7A),
            const Color(0xFF3A4858),
            const Color(0xFF2A3848)
          ],
          [0.60, 0.5, 0.6],
        ),
    );

    if (on) {
      // Outer glow
      canvas.drawCircle(
        Offset(cx, cy),
        r + 15,
        Paint()
          ..color = color.withValues(alpha: 0.3)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 19),
      );

      // Inner glow
      canvas.drawCircle(
        Offset(cx, cy),
        r + 5,
        Paint()
          ..color = color.withValues(alpha: 0.5)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
    }

    // LED body with gradient
    canvas.drawCircle(
      Offset(cx, cy),
      r,
      Paint()
        ..shader = ui.Gradient.radial(
          Offset(cx - r * 0.3, cy - r * 0.3),
          r * 1.5,
          on
              ? [
                  Colors.white.withValues(alpha: 0.8),
                  color,
                  color.withValues(alpha: 0.6)
                ]
              : [
                  color.withValues(alpha: 0.4),
                  color.withValues(alpha: 0.2),
                  color.withValues(alpha: 0.1)
                ],
          [0.0, 0.4, 1.0],
        ),
    );

    // Highlight
    if (on) {
      canvas.drawCircle(
        Offset(cx - r * 0.3, cy - r * 0.3),
        r * 0.3,
        Paint()..color = Colors.white.withValues(alpha: 0.6),
      );
    }

    _drawText(canvas, cx, size.height - 8, widget.label, 9,
        colorFromHex(widget.textColor).withValues(alpha: 0.7),
        align: TextAlign.center);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

/// ============ LED DUAL PAINTER (دو ورودی با چشمک زدن) ============
class LedDualPainter extends CustomPainter {
  final ScadaWidget widget;
  final double blinkOpacity; // برای چشمک زدن (0.0 - 1.0)

  LedDualPainter(this.widget, {this.blinkOpacity = 1.0});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2 - 6;
    final config = widget.ledDualConfig;
    final r = math.min(size.width, size.height) / 2 - 14;

    // تعیین وضعیت و رنگ
    final bool input1Active = config.input1 || widget.value > 0;
    final bool input2Active = config.input2 || widget.boolValue;

    Color color;
    bool shouldBlink = false;

    if (input2Active) {
      // حالت دوم (آلارم) - اولویت بالاتر
      color = colorFromHex(config.input2Color);
      shouldBlink = config.blinkOnInput2;
    } else if (input1Active) {
      // حالت عادی
      color = colorFromHex(config.input1Color);
    } else {
      // خاموش
      color = colorFromHex(widget.inactiveColor);
    }

    // محاسبه شفافیت برای چشمک زدن
    final opacity = shouldBlink ? blinkOpacity : 1.0;
    final isOn = input1Active || input2Active;

    // Background
    // _drawBackground(canvas, size, widget);

    // LED housing (bezel)
    canvas.drawCircle(
      Offset(cx, cy),
      r + 6,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(cx - r, cy - r),
          Offset(cx + r, cy + r),
          [
            const Color(0xFF5A6A7A),
            const Color(0xFF3A4858),
            const Color(0xFF2A3848)
          ],
          [0.0, 0.5, 1.0],
        ),
    );

    if (isOn) {
      // Outer glow with blink
      canvas.drawCircle(
        Offset(cx, cy),
        r + 18,
        Paint()
          ..color = color.withValues(alpha: 0.4 * opacity)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18),
      );

      // Inner glow with blink
      canvas.drawCircle(
        Offset(cx, cy),
        r + 8,
        Paint()
          ..color = color.withValues(alpha: 0.6 * opacity)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
      );
    }

    // LED body with gradient and blink opacity
    canvas.drawCircle(
      Offset(cx, cy),
      r,
      Paint()
        ..shader = ui.Gradient.radial(
          Offset(cx - r * 0.3, cy - r * 0.3),
          r * 1.5,
          isOn
              ? [
                  Colors.white.withValues(alpha: 0.8 * opacity),
                  color.withValues(alpha: opacity),
                  color.withValues(alpha: 0.6 * opacity)
                ]
              : [
                  color.withValues(alpha: 0.4),
                  color.withValues(alpha: 0.2),
                  color.withValues(alpha: 0.1)
                ],
          [0.0, 0.4, 1.0],
        ),
    );

    // Highlight
    if (isOn) {
      canvas.drawCircle(
        Offset(cx - r * 0.3, cy - r * 0.3),
        r * 0.3,
        Paint()..color = Colors.white.withValues(alpha: 0.6 * opacity),
      );
    }

    // Status indicators (دو نقطه کوچک برای نشان دادن ورودی‌ها)
    // Input 1 indicator
    canvas.drawCircle(
      Offset(cx - 12, size.height - 14),
      4,
      Paint()
        ..color = input1Active
            ? colorFromHex(config.input1Color)
            : Colors.grey.withValues(alpha: 0.3),
    );
    // Input 2 indicator
    canvas.drawCircle(
      Offset(cx + 12, size.height - 14),
      4,
      Paint()
        ..color = input2Active
            ? colorFromHex(config.input2Color).withValues(alpha: opacity)
            : Colors.grey.withValues(alpha: 0.3),
    );

    _drawText(canvas, cx, size.height - 26, widget.label, 8,
        colorFromHex(widget.textColor).withValues(alpha: 0.7),
        align: TextAlign.center);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

/// ============ SWITCH PAINTER (با افکت مدرن) ============
class SwitchPainter extends CustomPainter {
  final ScadaWidget widget;
  SwitchPainter(this.widget);

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final on = widget.boolValue || widget.value > 0;
    final color =
        on ? colorFromHex(widget.activeColor) : const Color(0xFF475569);

    // Background
    _drawBackground(canvas, size, widget);

    // Track shadow
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromLTWH(cx - 26, 14, 52, 28), const Radius.circular(14)),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.3)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );

    // Track with gradient
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromLTWH(cx - 24, 12, 48, 24), const Radius.circular(12)),
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(cx - 24, 12),
          Offset(cx - 24, 36),
          on
              ? [
                  color.withValues(alpha: 0.8),
                  color,
                  color.withValues(alpha: 0.9)
                ]
              : [
                  const Color(0xFF4A5868),
                  const Color(0xFF3A4858),
                  const Color(0xFF4A5868)
                ],
          [0.0, 0.5, 1.0],
        ),
    );

    // Track inner shadow
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromLTWH(cx - 22, 14, 44, 20), const Radius.circular(10)),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.2)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );

    // Glow when on
    if (on) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(cx - 28, 8, 56, 32), const Radius.circular(16)),
        Paint()
          ..color = color.withValues(alpha: 0.3)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
      );
    }

    // Thumb shadow
    final thumbX = on ? cx + 12 : cx - 12;
    canvas.drawCircle(
      Offset(thumbX + 1, 25),
      10,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.3)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
    );

    // Thumb with gradient
    canvas.drawCircle(
      Offset(thumbX, 24),
      10,
      Paint()
        ..shader = ui.Gradient.radial(
          Offset(thumbX - 3, 21),
          12,
          [Colors.white, const Color(0xFFE0E0E0), const Color(0xFFB0B0B0)],
          [0.0, 0.5, 1.0],
        ),
    );

    _drawText(
        canvas,
        cx,
        size.height - 8,
        '${widget.label}: ${on ? 'ON' : 'OFF'}',
        10,
        colorFromHex(widget.textColor),
        align: TextAlign.center);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

/// ============ DIGITAL DISPLAY PAINTER (با افکت LCD) ============
class DigitalDisplayPainter extends CustomPainter {
  final ScadaWidget widget;
  DigitalDisplayPainter(this.widget);

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final v = widget.scaledValue;
    final alarmColor =
        widget.isInAlarm ? colorFromHex(widget.alarm.alarmColor) : null;
    final color = alarmColor ?? colorFromHex(widget.primaryColor);

    // Outer bezel
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(0, 0, size.width, size.height),
          const Radius.circular(8)),
      Paint()
        ..shader = ui.Gradient.linear(
          const Offset(0, 0),
          Offset(0, size.height),
          [const Color(0xFF4A5868), const Color(0xFF2A3848)],
        ),
    );

    // LCD screen with slight inset
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromLTWH(4, 4, size.width - 8, size.height - 8),
          const Radius.circular(4)),
      Paint()..color = const Color(0xFF050810),
    );

    // Screen glow
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromLTWH(6, 6, size.width - 12, size.height - 12),
          const Radius.circular(3)),
      Paint()
        ..color = color.withValues(alpha: 0.05)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
    );

    // Scan line effect
    for (int i = 0; i < size.height.toInt(); i += 3) {
      canvas.drawLine(
        Offset(6, i.toDouble()),
        Offset(size.width - 6, i.toDouble()),
        Paint()..color = Colors.white.withValues(alpha: 0.02),
      );
    }

    // Value with glow
    _drawTextWithGlow(canvas, cx, cy, v.toStringAsFixed(2),
        math.min(size.height * 0.45, 32), color,
        weight: FontWeight.bold, font: 'monospace');

    // Unit
    if (widget.unit.isNotEmpty) {
      _drawText(canvas, size.width - 12, cy, widget.unit, 11,
          color.withValues(alpha: 0.7),
          align: TextAlign.right);
    }

    // Label
    _drawText(canvas, 12, 14, widget.label, 9,
        colorFromHex(widget.textColor).withValues(alpha: 0.5),
        align: TextAlign.left);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

/// ============ TEXT DISPLAY PAINTER ============
class TextDisplayPainter extends CustomPainter {
  final ScadaWidget widget;
  TextDisplayPainter(this.widget);

  @override
  void paint(Canvas canvas, Size size) {
    final v = widget.scaledValue;
    final alarmColor =
        widget.isInAlarm ? colorFromHex(widget.alarm.alarmColor) : null;
    final color = alarmColor ?? colorFromHex(widget.textColor);

    _drawBackground(canvas, size, widget);

    _drawText(canvas, 12, size.height / 2 - 8, widget.label, 10,
        colorFromHex(widget.textColor).withValues(alpha: 0.6),
        align: TextAlign.left);
    _drawTextWithShadow(canvas, 12, size.height / 2 + 12,
        '${v.toStringAsFixed(1)} ${widget.unit}', 16, color,
        weight: FontWeight.bold, alignLeft: true);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

/// ============ VERTICAL BAR PAINTER ============
class VerticalBarPainter extends CustomPainter {
  final ScadaWidget widget;
  VerticalBarPainter(this.widget);

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final v = widget.scaledValue;
    final pct =
        _clamp((v - widget.minValue) / (widget.maxValue - widget.minValue));
    final alarmColor =
        widget.isInAlarm ? colorFromHex(widget.alarm.alarmColor) : null;
    final color = alarmColor ?? colorFromHex(widget.primaryColor);

    _drawBackground(canvas, size, widget);

    final barW = size.width - 24;
    final barH = size.height - 45;
    const bx = 12.0;
    const by = 12.0;

    // Bar background
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromLTWH(bx, by, barW, barH), const Radius.circular(4)),
      Paint()..color = const Color(0xFF1A2535),
    );

    // Fill with gradient
    final fillH = barH * pct;
    if (fillH > 2) {
      // Glow
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(bx - 3, by + barH - fillH - 3, barW + 6, fillH + 6),
          const Radius.circular(6),
        ),
        Paint()
          ..color = color.withValues(alpha: 0.3)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );

      canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(bx + 2, by + barH - fillH, barW - 4, fillH),
            const Radius.circular(3)),
        Paint()
          ..shader = ui.Gradient.linear(
            const Offset(bx, by),
            Offset(bx + barW, by),
            [color.withValues(alpha: 0.9), color, color.withValues(alpha: 0.6)],
            [0.0, 0.5, 1.0],
          ),
      );
    }

    _drawTextWithShadow(canvas, cx, size.height - 10,
        '${v.toStringAsFixed(1)}${widget.unit}', 14, color,
        weight: FontWeight.bold);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

/// ============ HORIZONTAL BAR PAINTER ============
class HorizontalBarPainter extends CustomPainter {
  final ScadaWidget widget;
  HorizontalBarPainter(this.widget);

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final v = widget.scaledValue;
    final pct =
        _clamp((v - widget.minValue) / (widget.maxValue - widget.minValue));
    final alarmColor =
        widget.isInAlarm ? colorFromHex(widget.alarm.alarmColor) : null;
    final color = alarmColor ?? colorFromHex(widget.primaryColor);

    _drawBackground(canvas, size, widget);

    final barW = size.width - 20;
    final barH = size.height - 38;

    _drawText(canvas, 10, 12, widget.label, 9,
        colorFromHex(widget.textColor).withValues(alpha: 0.6),
        align: TextAlign.left);

    canvas.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromLTWH(10, 20, barW, barH), const Radius.circular(4)),
      Paint()..color = const Color(0xFF1A2535),
    );

    final fillW = (barW - 4) * pct;
    if (fillW > 2) {
      // Glow
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(10, 18, fillW + 4, barH + 4),
            const Radius.circular(5)),
        Paint()
          ..color = color.withValues(alpha: 0.3)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      );

      canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(12, 22, fillW, barH - 4), const Radius.circular(2)),
        Paint()
          ..shader = ui.Gradient.linear(
            const Offset(12, 20),
            Offset(12, 20 + barH),
            [color.withValues(alpha: 0.7), color, color.withValues(alpha: 0.7)],
            [0.0, 0.5, 1.0],
          ),
      );
    }

    _drawTextWithShadow(canvas, cx, 20 + barH / 2 + 4,
        '${v.toStringAsFixed(1)}${widget.unit}', 12, Colors.white,
        weight: FontWeight.bold);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

/// ============ FAN PAINTER (با انیمیشن چرخش واقعی) ============
class FanPainter extends CustomPainter {
  final ScadaWidget widget;
  final double rotation;
  FanPainter(this.widget, this.rotation);

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2 - 8;
    final on = widget.boolValue || widget.value > 0;
    final color = on
        ? colorFromHex(widget.activeColor)
        : colorFromHex(widget.inactiveColor);
    final r = math.min(cx, cy) * 0.6;

    // Background
    _drawBackground(canvas, size, widget);

    // Housing shadow
    canvas.drawCircle(
      Offset(cx + 2, cy + 3),
      r + 12,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.3)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );

    // Fan housing with metallic gradient
    canvas.drawCircle(
      Offset(cx, cy),
      r + 10,
      Paint()
        ..shader = ui.Gradient.radial(
          Offset(cx - 10, cy - 10),
          r + 20,
          [
            const Color(0xFF6A7A8A),
            const Color(0xFF4A5868),
            const Color(0xFF3A4858)
          ],
          [0.0, 0.5, 1.0],
        ),
    );

    // Inner ring
    canvas.drawCircle(
      Offset(cx, cy),
      r + 5,
      Paint()
        ..color = const Color(0xFF2A3848)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );

    // Glow when running
    if (on) {
      canvas.drawCircle(
        Offset(cx, cy),
        r + 15,
        Paint()
          ..color = color.withValues(alpha: 0.2)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
      );
    }

    // Fan blades
    canvas.save();
    canvas.translate(cx, cy);
    canvas.rotate(rotation);

    for (int i = 0; i < 4; i++) {
      final angle = i * math.pi / 2;
      canvas.save();
      canvas.rotate(angle);

      // Blade shape
      final bladePath = Path()
        ..moveTo(0, -8)
        ..quadraticBezierTo(r * 0.4, -r * 0.3, r * 0.8, -r * 0.1)
        ..quadraticBezierTo(r * 0.85, 0, r * 0.8, r * 0.1)
        ..quadraticBezierTo(r * 0.4, r * 0.3, 0, 8)
        ..close();

      // Blade shadow
      canvas.drawPath(
        bladePath.shift(const Offset(2, 2)),
        Paint()
          ..color = Colors.black.withValues(alpha: 0.3)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
      );

      // Blade with gradient
      canvas.drawPath(
        bladePath,
        Paint()
          ..shader = ui.Gradient.linear(
            const Offset(0, -10),
            const Offset(0, 10),
            [color.withValues(alpha: 0.9), color.withValues(alpha: 0.6)],
          ),
      );

      canvas.restore();
    }
    canvas.restore();

    // Center hub
    canvas.drawCircle(
      Offset(cx, cy),
      12,
      Paint()
        ..shader = ui.Gradient.radial(
          Offset(cx - 3, cy - 3),
          15,
          [
            const Color(0xFF6A7080),
            const Color(0xFF5A6A7A),
            const Color(0xFF4A5868)
          ],
          [0.0, 0.5, 1.0],
        ),
    );
    canvas.drawCircle(
      Offset(cx - 3, cy - 3),
      4,
      Paint()..color = Colors.white.withValues(alpha: 0.3),
    );

    _drawText(
        canvas,
        cx,
        size.height - 10,
        '${widget.label} ${on ? 'ON' : 'OFF'}',
        10,
        colorFromHex(widget.textColor),
        align: TextAlign.center);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

/// ============ MOTOR PAINTER ============
class MotorPainter extends CustomPainter {
  final ScadaWidget widget;
  MotorPainter(this.widget);

  @override
  void paint(Canvas canvas, Size size) {
    final on = widget.boolValue || widget.value > 0;
    final color = on
        ? colorFromHex(widget.activeColor)
        : colorFromHex(widget.inactiveColor);
    const mx = 20.0;
    const my = 18.0;
    final mw = size.width - 50;
    final mh = size.height - 48;

    // Background
    _drawBackground(canvas, size, widget);

    // Motor body shadow
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromLTWH(mx + 3, my + 3, mw, mh), const Radius.circular(10)),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.4)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );

    // Motor body with metallic gradient
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromLTWH(mx, my, mw, mh), const Radius.circular(10)),
      Paint()
        ..shader = ui.Gradient.linear(
          const Offset(mx, my),
          Offset(mx, my + mh),
          [
            const Color(0xFF4A5868),
            const Color(0xFF3A4858),
            const Color(0xFF2A3848)
          ],
          [0.0, 0.5, 1.0],
        ),
    );

    // Motor body border
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromLTWH(mx, my, mw, mh), const Radius.circular(10)),
      Paint()
        ..color = color.withValues(alpha: 0.8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    // Cooling fins
    for (int i = 0; i < 4; i++) {
      final finY = my + 8 + i * (mh - 16) / 4;
      canvas.drawLine(
        Offset(mx + 8, finY),
        Offset(mx + mw - 8, finY),
        Paint()
          ..color = const Color(0xFF2A3848)
          ..strokeWidth = 2,
      );
    }

    // M label with glow
    if (on) {
      final textPainter = TextPainter(
        text: TextSpan(
          text: 'M',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            foreground: Paint()
              ..color = color
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
          ),
        ),
        textDirection: TextDirection.ltr,
      );
      textPainter.layout();
      textPainter.paint(
          canvas,
          Offset(mx + mw / 2 - textPainter.width / 2,
              my + mh / 2 - textPainter.height / 2));
    }

    final textPainter2 = TextPainter(
      text: TextSpan(
          text: 'M',
          style: TextStyle(
              fontSize: 22, fontWeight: FontWeight.bold, color: color)),
      textDirection: TextDirection.ltr,
    );
    textPainter2.layout();
    textPainter2.paint(
        canvas,
        Offset(mx + mw / 2 - textPainter2.width / 2,
            my + mh / 2 - textPainter2.height / 2));

    // Shaft with 3D effect
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(mx + mw, my + mh / 2 - 5, 22, 10),
          const Radius.circular(2)),
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(mx + mw, my + mh / 2 - 5),
          Offset(mx + mw, my + mh / 2 + 5),
          [
            const Color(0xFF7A8090),
            const Color(0xFF6A7A8A),
            const Color(0xFF5A6A7A)
          ],
          [0.0, 0.5, 1.0],
        ),
    );

    // Status LED
    if (on) {
      canvas.drawCircle(
        const Offset(mx + 15, my + 15),
        8,
        Paint()
          ..color = const Color(0xFF22C55E).withValues(alpha: 0.4)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
    }
    canvas.drawCircle(
      const Offset(mx + 15, my + 15),
      5,
      Paint()..color = on ? const Color(0xFF22C55E) : const Color(0xFF64748B),
    );

    final label = on ? '${widget.scaledValue.toStringAsFixed(0)} RPM' : 'OFF';
    _drawText(canvas, size.width / 2, size.height - 8, '${widget.label} $label',
        9, colorFromHex(widget.textColor),
        align: TextAlign.center);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

/// ============ GATE VALVE PAINTER ============
class GateValvePainter extends CustomPainter {
  final ScadaWidget widget;
  GateValvePainter(this.widget);

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2 - 5;
    final state = widget.currentState ?? 'unknown';
    final stateColors = {
      'open': widget.states['open']?.color ?? '#22C55E',
      'closed': widget.states['closed']?.color ?? '#EF4444',
      'partial': widget.states['partial']?.color ?? '#EAB308',
      'unknown': widget.states['unknown']?.color ?? '#94A3B8',
    };
    final color = colorFromHex(stateColors[state] ?? '#94A3B8');

    // Background
    _drawBackground(canvas, size, widget);

    // Pipes with 3D effect
    _drawPipe(canvas, 5, cy - 8, cx - 22, 16);
    _drawPipe(canvas, cx + 17, cy - 8, cx - 22, 16);

    // Valve body shadow
    canvas.drawRect(
      Rect.fromCenter(center: Offset(cx + 2, cy + 2), width: 28, height: 38),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.3)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );

    // Valve body with gradient
    final valvePath = Path()
      ..moveTo(cx - 14, cy - 19)
      ..lineTo(cx + 14, cy - 19)
      ..lineTo(cx + 14, cy + 19)
      ..lineTo(cx - 14, cy + 19)
      ..close();

    canvas.drawPath(
      valvePath,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(cx - 14, cy),
          Offset(cx + 14, cy),
          [color.withValues(alpha: 0.6), color, color.withValues(alpha: 0.6)],
          [0.0, 0.5, 1.0],
        ),
    );
    canvas.drawPath(
        valvePath,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2);

    // Glow for open state
    if (state == 'open') {
      canvas.drawPath(
        valvePath,
        Paint()
          ..color = color.withValues(alpha: 0.4)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
      );
    }

    // Stem and handwheel
    canvas.drawRect(
      Rect.fromLTWH(cx - 3, cy - 35, 6, 18),
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(cx - 3, cy - 35),
          Offset(cx + 3, cy - 35),
          [
            const Color(0xFF7A8090),
            const Color(0xFFA0A8B0),
            const Color(0xFF7A8090)
          ],
          [0.0, 0.5, 1.0],
        ),
    );

    // Handwheel
    canvas.drawCircle(
      Offset(cx, cy - 38),
      10,
      Paint()
        ..shader = ui.Gradient.radial(
          Offset(cx - 3, cy - 41),
          12,
          [
            const Color(0xFFB0B8C0),
            const Color(0xFF7A8090),
            const Color(0xFF6A7A8A)
          ],
          [0.0, 0.5, 1.0],
        ),
    );
    canvas.drawCircle(
        Offset(cx, cy - 38), 3, Paint()..color = const Color(0xFF4A5868));

    final label = (widget.states[state]?.label ?? state).toUpperCase();
    _drawText(canvas, cx, size.height - 8, '${widget.label}: $label', 9,
        colorFromHex(widget.textColor),
        align: TextAlign.center);
  }

  void _drawPipe(Canvas canvas, double x, double y, double w, double h) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromLTWH(x, y, w, h), const Radius.circular(2)),
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(x, y),
          Offset(x, y + h),
          [
            const Color(0xFF6A7A8A),
            const Color(0xFF4A5868),
            const Color(0xFF3A4858)
          ],
          [0.0, 0.5, 1.0],
        ),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

/// ============ CONTROL VALVE PAINTER ============
class ControlValvePainter extends CustomPainter {
  final ScadaWidget widget;
  ControlValvePainter(this.widget);

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final v = widget.scaledValue;
    final pct =
        _clamp((v - widget.minValue) / (widget.maxValue - widget.minValue));
    final alarmColor =
        widget.isInAlarm ? colorFromHex(widget.alarm.alarmColor) : null;
    final color = alarmColor ?? colorFromHex(widget.primaryColor);

    _drawBackground(canvas, size, widget);

    // Pipes
    _drawPipe(canvas, 5, cy - 6, cx - 20, 12);
    _drawPipe(canvas, cx + 15, cy - 6, cx - 20, 12);

    // Valve triangles with gradient
    final leftPath = Path()
      ..moveTo(cx - 16, cy - 16)
      ..lineTo(cx, cy)
      ..lineTo(cx - 16, cy + 16)
      ..close();

    canvas.drawPath(
        leftPath,
        Paint()
          ..shader = ui.Gradient.linear(
            Offset(cx - 16, cy - 16),
            Offset(cx, cy),
            [color.withValues(alpha: 0.5), color.withValues(alpha: 0.9)],
            [0.0, 0.5, 1.0],
          ));

    final rightPath = Path()
      ..moveTo(cx + 16, cy - 16)
      ..lineTo(cx, cy)
      ..lineTo(cx + 16, cy + 16)
      ..close();

    canvas.drawPath(
        rightPath,
        Paint()
          ..shader = ui.Gradient.linear(
            Offset(cx + 16, cy - 16),
            Offset(cx, cy),
            [color.withValues(alpha: 0.5), color.withValues(alpha: 0.9)],
          ));

    // Stem
    canvas.drawRect(
      Rect.fromLTWH(cx - 2, cy - 30, 4, 18),
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(cx - 2, cy - 30),
          Offset(cx + 2, cy - 30),
          [
            const Color(0xFF7A8090),
            const Color(0xFFA0A8B0),
            const Color(0xFF7A8090)
          ],
          [0.0, 0.5, 1.0],
        ),
    );

    // Actuator
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromLTWH(cx - 12, cy - 42, 24, 14), const Radius.circular(4)),
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(cx, cy - 42),
          Offset(cx, cy - 28),
          [const Color(0xFF5A6A7A), const Color(0xFF3A4858)],
          [0.0, 0.5, 1.0],
        ),
    );

    // Percentage display
    _drawText(canvas, cx, cy - 33, '${(pct * 100).toStringAsFixed(0)}%', 9,
        Colors.white,
        align: TextAlign.center, weight: FontWeight.bold);
    _drawText(canvas, cx, size.height - 8, widget.label, 9,
        colorFromHex(widget.textColor),
        align: TextAlign.center);
  }

  void _drawPipe(Canvas canvas, double x, double y, double w, double h) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromLTWH(x, y, w, h), const Radius.circular(2)),
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(x, y),
          Offset(x, y + h),
          [
            const Color(0xFF6A7A8A),
            const Color(0xFF4A5868),
            const Color(0xFF3A4858)
          ],
          [0.0, 0.5, 1.0],
        ),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

/// ============ RELAY PAINTER ============
class RelayPainter extends CustomPainter {
  final ScadaWidget widget;
  RelayPainter(this.widget);

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2 - 5;
    final on = widget.boolValue || widget.value > 0;
    final color = on
        ? colorFromHex(widget.activeColor)
        : colorFromHex(widget.inactiveColor);

    _drawBackground(canvas, size, widget);

    // Relay body shadow
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromLTWH(cx - 22, cy - 20, 44, 40), const Radius.circular(6)),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.3)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );

    // Relay body
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromLTWH(cx - 20, cy - 18, 40, 36), const Radius.circular(4)),
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(cx - 20, cy - 18),
          Offset(cx - 20, cy + 18),
          [const Color(0xFF3A4858), const Color(0xFF2A3848)],
        ),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromLTWH(cx - 20, cy - 18, 40, 36), const Radius.circular(4)),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    // Contacts
    final contactPaint = Paint()
      ..color = color
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
        Offset(cx - 12, cy - 8), Offset(cx - 12, cy + 8), contactPaint);
    canvas.drawLine(
        Offset(cx + 12, cy - 8), Offset(cx + 12, cy + 8), contactPaint);

    // Moving contact
    if (on) {
      canvas.drawLine(Offset(cx - 12, cy), Offset(cx + 12, cy), contactPaint);
      // Spark effect
      canvas.drawCircle(
          Offset(cx, cy),
          4,
          Paint()
            ..color = Colors.yellow.withValues(alpha: 0.6)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4));
    } else {
      canvas.drawLine(
          Offset(cx - 12, cy), Offset(cx + 12, cy - 12), contactPaint);
    }

    // Status LED
    if (on) {
      canvas.drawCircle(
          Offset(cx, cy - 13),
          5,
          Paint()
            ..color = const Color(0xFF22C55E).withValues(alpha: 0.4)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5));
    }
    canvas.drawCircle(
        Offset(cx, cy - 13),
        3,
        Paint()
          ..color = on ? const Color(0xFF22C55E) : const Color(0xFF64748B));

    _drawText(
        canvas,
        cx,
        size.height - 8,
        '${widget.label} ${on ? 'ON' : 'OFF'}',
        9,
        colorFromHex(widget.textColor),
        align: TextAlign.center);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

/// ============ SLIDER PAINTER ============
class SliderPainter extends CustomPainter {
  final ScadaWidget widget;
  SliderPainter(this.widget);

  @override
  void paint(Canvas canvas, Size size) {
    final v = widget.scaledValue;
    final pct =
        _clamp((v - widget.minValue) / (widget.maxValue - widget.minValue));
    final trackY = size.height / 2;
    const trackX = 15.0;
    final trackW = size.width - 30;
    final color = colorFromHex(widget.primaryColor);

    _drawBackground(canvas, size, widget);

    _drawText(canvas, 10, 12, widget.label, 9,
        colorFromHex(widget.textColor).withValues(alpha: 0.6),
        align: TextAlign.left);

    // Track background
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(trackX, trackY - 4, trackW, 8),
          const Radius.circular(4)),
      Paint()..color = const Color(0xFF1A2535),
    );

    // Track fill with glow
    final fillW = trackW * pct;
    if (fillW > 0) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(trackX - 2, trackY - 6, fillW + 4, 12),
            const Radius.circular(6)),
        Paint()
          ..color = color.withValues(alpha: 0.3)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(trackX, trackY - 4, fillW, 8),
            const Radius.circular(4)),
        Paint()
          ..shader = ui.Gradient.linear(
            Offset(trackX, trackY - 4),
            Offset(trackX, trackY + 4),
            [color.withValues(alpha: 0.8), color],
          ),
      );
    }

    // Thumb
    final thumbX = trackX + trackW * pct;
    canvas.drawCircle(
        Offset(thumbX, trackY),
        12,
        Paint()
          ..color = Colors.black.withValues(alpha: 0.3)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3));
    canvas.drawCircle(
        Offset(thumbX, trackY),
        10,
        Paint()
          ..shader = ui.Gradient.radial(
            Offset(thumbX - 3, trackY - 3),
            12,
            [Colors.white, color, color.withValues(alpha: 0.8)],
            [0.0, 0.5, 1.0],
          ));

    _drawText(canvas, size.width - 10, size.height - 10,
        '${v.toStringAsFixed(1)}${widget.unit}', 10, color,
        align: TextAlign.right, weight: FontWeight.bold);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

/// ============ STATUS INDICATOR PAINTER ============
class StatusIndicatorPainter extends CustomPainter {
  final ScadaWidget widget;
  StatusIndicatorPainter(this.widget);

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2 - 10;
    final state = widget.currentState ?? 'unknown';
    final color = colorFromHex(widget.states[state]?.color ?? '#94A3B8');
    final label = widget.states[state]?.label ?? state;
    final r = math.min(cx, cy) * 0.45;

    _drawBackground(canvas, size, widget);

    // Outer ring
    canvas.drawCircle(
        Offset(cx, cy),
        r + 8,
        Paint()
          ..shader = ui.Gradient.radial(
            Offset(cx, cy),
            r + 10,
            [const Color(0xFF5A6A7A), const Color(0xFF3A4858)],
          ));
    canvas.drawCircle(
        Offset(cx, cy), r + 5, Paint()..color = const Color(0xFF2A3848));

    // Glow
    canvas.drawCircle(
        Offset(cx, cy),
        r + 12,
        Paint()
          ..color = color.withValues(alpha: 0.3)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12));

    // Main indicator with gradient
    canvas.drawCircle(
        Offset(cx, cy),
        r,
        Paint()
          ..shader = ui.Gradient.radial(
            Offset(cx - r * 0.3, cy - r * 0.3),
            r * 1.5,
            [
              Colors.white.withValues(alpha: 0.5),
              color,
              color.withValues(alpha: 0.7)
            ],
            [0.0, 0.4, 1.0],
          ));

    // Highlight
    canvas.drawCircle(Offset(cx - r * 0.3, cy - r * 0.3), r * 0.25,
        Paint()..color = Colors.white.withValues(alpha: 0.5));

    _drawTextWithShadow(
        canvas, cx, cy + r + 20, label, 11, colorFromHex(widget.textColor),
        weight: FontWeight.bold);
    _drawText(canvas, cx, size.height - 8, widget.label, 9,
        colorFromHex(widget.textColor).withValues(alpha: 0.6),
        align: TextAlign.center);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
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

/// ============ STATIC LABEL PAINTER ============
class StaticLabelPainter extends CustomPainter {
  final ScadaWidget widget;
  StaticLabelPainter(this.widget);

  @override
  void paint(Canvas canvas, Size size) {
    _drawBackground(canvas, size, widget);
    final color = colorFromHex(widget.staticFontColor);
    canvas.save();
    if (widget.staticRotation != 0) {
      canvas.translate(size.width / 2, size.height / 2);
      canvas.rotate(widget.staticRotation * math.pi / 180);
      canvas.translate(-size.width / 2, -size.height / 2);
    }
    final tp = TextPainter(
      text: TextSpan(
        text: widget.staticText.isEmpty ? widget.label : widget.staticText,
        style: TextStyle(
          fontSize: widget.staticFontSize,
          fontWeight: widget.staticBold ? FontWeight.bold : FontWeight.normal,
          color: color,
        ),
      ),
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
    );
    tp.layout(maxWidth: size.width - 8);
    tp.paint(canvas,
        Offset((size.width - tp.width) / 2, (size.height - tp.height) / 2));
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

/// ============ STATIC IMAGE PAINTER ============
class StaticImagePainter extends CustomPainter {
  final ScadaWidget widget;
  StaticImagePainter(this.widget);

  @override
  void paint(Canvas canvas, Size size) {
    _drawBackground(canvas, size, widget);
    // تصویر از طریق ویجت Flutter بارگذاری می‌شود نه Canvas
    // اینجا placeholder
    final iconPaint = Paint()..color = Colors.white.withValues(alpha: 0.3);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromLTWH(10, 10, size.width - 20, size.height - 20),
          const Radius.circular(8)),
      iconPaint
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    _drawText(canvas, size.width / 2, size.height / 2, '🖼️', 24,
        Colors.white.withValues(alpha: 0.4));
    if (widget.staticImageUrl.isEmpty) {
      _drawText(canvas, size.width / 2, size.height / 2 + 20, 'Set Image URL',
          10, Colors.white.withValues(alpha: 0.3));
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

/// ============ STATIC SHAPE PAINTER ============
class StaticShapePainter extends CustomPainter {
  final ScadaWidget widget;
  StaticShapePainter(this.widget);

  @override
  void paint(Canvas canvas, Size size) {
    if (!widget.bgTransparent) _drawBackground(canvas, size, widget);
    final color = colorFromHex(widget.staticShapeColor);
    final borderColor = colorFromHex(widget.staticBorderColor);
    final fillPaint = Paint()..color = color;
    final strokePaint = Paint()
      ..color = borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = widget.staticShapeBorder;

    canvas.save();
    if (widget.staticRotation != 0) {
      canvas.translate(size.width / 2, size.height / 2);
      canvas.rotate(widget.staticRotation * math.pi / 180);
      canvas.translate(-size.width / 2, -size.height / 2);
    }

    const m = 4.0;
    switch (widget.staticShapeType) {
      case 'circle':
        final r = math.min(size.width, size.height) / 2 - m;
        if (widget.staticFilled) {
          canvas.drawCircle(
              Offset(size.width / 2, size.height / 2), r, fillPaint);
        }
        canvas.drawCircle(
            Offset(size.width / 2, size.height / 2), r, strokePaint);
        break;
      case 'ellipse':
        final rect =
            Rect.fromLTWH(m, m, size.width - m * 2, size.height - m * 2);
        if (widget.staticFilled) canvas.drawOval(rect, fillPaint);
        canvas.drawOval(rect, strokePaint);
        break;
      case 'diamond':
        final path = Path()
          ..moveTo(size.width / 2, m)
          ..lineTo(size.width - m, size.height / 2)
          ..lineTo(size.width / 2, size.height - m)
          ..lineTo(m, size.height / 2)
          ..close();
        if (widget.staticFilled) canvas.drawPath(path, fillPaint);
        canvas.drawPath(path, strokePaint);
        break;
      default: // rectangle
        final rect = RRect.fromRectAndRadius(
            Rect.fromLTWH(m, m, size.width - m * 2, size.height - m * 2),
            const Radius.circular(4));
        if (widget.staticFilled) canvas.drawRRect(rect, fillPaint);
        canvas.drawRRect(rect, strokePaint);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

/// ============ STATIC PIPE PAINTER ============
class StaticPipePainter extends CustomPainter {
  final ScadaWidget widget;
  StaticPipePainter(this.widget);

  @override
  void paint(Canvas canvas, Size size) {
    final color = colorFromHex(widget.staticPipeColor);
    final w = widget.staticPipeWidth;
    final highlight = Paint()
      ..color = Colors.white.withValues(alpha: 0.15)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    final pipePaint = Paint()
      ..color = color
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round;
    final pipeEdge = Paint()
      ..color = color.withValues(alpha: 0.5)
      ..strokeWidth = w + 4
      ..strokeCap = StrokeCap.round;

    final cx = size.width / 2, cy = size.height / 2;

    switch (widget.staticPipeDirection) {
      case 'vertical':
        canvas.drawLine(Offset(cx, 0), Offset(cx, size.height), pipeEdge);
        canvas.drawLine(Offset(cx, 0), Offset(cx, size.height), pipePaint);
        canvas.drawLine(Offset(cx - w / 3, 2),
            Offset(cx - w / 3, size.height - 2), highlight);
        break;
      case 'elbow_right':
        canvas.drawLine(Offset(0, cy), Offset(cx, cy), pipeEdge);
        canvas.drawLine(Offset(cx, cy), Offset(cx, size.height), pipeEdge);
        canvas.drawLine(Offset(0, cy), Offset(cx, cy), pipePaint);
        canvas.drawLine(Offset(cx, cy), Offset(cx, size.height), pipePaint);
        break;
      case 'elbow_left':
        canvas.drawLine(Offset(cx, 0), Offset(cx, cy), pipeEdge);
        canvas.drawLine(Offset(cx, cy), Offset(size.width, cy), pipeEdge);
        canvas.drawLine(Offset(cx, 0), Offset(cx, cy), pipePaint);
        canvas.drawLine(Offset(cx, cy), Offset(size.width, cy), pipePaint);
        break;
      case 'tee_right':
        canvas.drawLine(Offset(0, cy), Offset(size.width, cy), pipeEdge);
        canvas.drawLine(Offset(cx, cy), Offset(cx, size.height), pipeEdge);
        canvas.drawLine(Offset(0, cy), Offset(size.width, cy), pipePaint);
        canvas.drawLine(Offset(cx, cy), Offset(cx, size.height), pipePaint);
        break;
      case 'tee_down':
        canvas.drawLine(Offset(cx, 0), Offset(cx, size.height), pipeEdge);
        canvas.drawLine(Offset(cx, cy), Offset(size.width, cy), pipeEdge);
        canvas.drawLine(Offset(cx, 0), Offset(cx, size.height), pipePaint);
        canvas.drawLine(Offset(cx, cy), Offset(size.width, cy), pipePaint);
        break;
      case 'cross':
        canvas.drawLine(Offset(0, cy), Offset(size.width, cy), pipeEdge);
        canvas.drawLine(Offset(cx, 0), Offset(cx, size.height), pipeEdge);
        canvas.drawLine(Offset(0, cy), Offset(size.width, cy), pipePaint);
        canvas.drawLine(Offset(cx, 0), Offset(cx, size.height), pipePaint);
        break;
      default: // horizontal
        canvas.drawLine(Offset(0, cy), Offset(size.width, cy), pipeEdge);
        canvas.drawLine(Offset(0, cy), Offset(size.width, cy), pipePaint);
        canvas.drawLine(Offset(2, cy - w / 3),
            Offset(size.width - 2, cy - w / 3), highlight);
    }
    // Flanges at ends
    canvas.drawCircle(Offset(0, cy), w / 2 + 2,
        Paint()..color = color.withValues(alpha: 0.6));
    canvas.drawCircle(Offset(size.width, cy), w / 2 + 2,
        Paint()..color = color.withValues(alpha: 0.6));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

/// ============ STATIC PANEL PAINTER ============
class StaticPanelPainter extends CustomPainter {
  final ScadaWidget widget;
  StaticPanelPainter(this.widget);

  @override
  void paint(Canvas canvas, Size size) {
    final borderColor = colorFromHex(widget.staticBorderColor);
    final titleBg = colorFromHex(widget.staticShapeColor);

    // Panel border
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromLTWH(0, 12, size.width, size.height - 12),
          const Radius.circular(8)),
      Paint()
        ..color = borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    // Title background
    final titleW = widget.staticPanelTitle.length * 8.0 + 20;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromLTWH(12, 2, titleW, 20), const Radius.circular(4)),
      Paint()..color = titleBg,
    );
    _drawText(
        canvas, 12 + titleW / 2, 12, widget.staticPanelTitle, 11, Colors.white,
        weight: FontWeight.bold);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

/// ============ STATIC ICON PAINTER ============
class StaticIconPainter extends CustomPainter {
  final ScadaWidget widget;
  StaticIconPainter(this.widget);

  static const Map<String, String> icons = {
    'star': '⭐',
    'warning': '⚠️',
    'check': '✅',
    'cross': '❌',
    'fire': '🔥',
    'water': '💧',
    'bolt': '⚡',
    'gear': '⚙️',
    'tank': '🛢️',
    'pipe': '🔗',
    'valve': '🔧',
    'pump': '💨',
    'thermometer': '🌡️',
    'pressure': '⏲️',
    'alert': '🚨',
    'power': '🔋',
    'signal': '📡',
    'lock': '🔒',
    'unlock': '🔓',
    'eye': '👁️',
    'home': '🏠',
    'factory': '🏭',
    'tool': '🛠️',
    'nuclear': '☢️',
  };

  @override
  void paint(Canvas canvas, Size size) {
    _drawBackground(canvas, size, widget);
    canvas.save();
    if (widget.staticRotation != 0) {
      canvas.translate(size.width / 2, size.height / 2);
      canvas.rotate(widget.staticRotation * math.pi / 180);
      canvas.translate(-size.width / 2, -size.height / 2);
    }
    final iconText = icons[widget.staticIconName] ?? '⭐';
    _drawText(canvas, size.width / 2, size.height / 2, iconText,
        math.min(size.width, size.height) * 0.6, Colors.white);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

/// ============ STATIC LINE PAINTER ============
class StaticLinePainter extends CustomPainter {
  final ScadaWidget widget;
  StaticLinePainter(this.widget);

  @override
  void paint(Canvas canvas, Size size) {
    final color = colorFromHex(widget.staticShapeColor);
    final w = widget.staticShapeBorder;
    canvas.drawLine(
        Offset(0, size.height / 2),
        Offset(size.width, size.height / 2),
        Paint()
          ..color = color
          ..strokeWidth = w
          ..strokeCap = StrokeCap.round);
    // Glow
    canvas.drawLine(
        Offset(0, size.height / 2),
        Offset(size.width, size.height / 2),
        Paint()
          ..color = color.withValues(alpha: 0.3)
          ..strokeWidth = w + 4
          ..strokeCap = StrokeCap.round
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

/// ============ STATIC ARROW PAINTER ============
class StaticArrowPainter extends CustomPainter {
  final ScadaWidget widget;
  StaticArrowPainter(this.widget);

  @override
  void paint(Canvas canvas, Size size) {
    final color = colorFromHex(widget.staticShapeColor);
    final cx = size.width / 2, cy = size.height / 2;
    final aw = size.width * 0.35;

    canvas.save();
    canvas.translate(cx, cy);
    switch (widget.staticArrowDir) {
      case 'left':
        canvas.rotate(math.pi);
        break;
      case 'up':
        canvas.rotate(-math.pi / 2);
        break;
      case 'down':
        canvas.rotate(math.pi / 2);
        break;
      default:
        break; // right
    }

    // Arrow body
    final bodyPath = Path()
      ..moveTo(-aw, -6)
      ..lineTo(aw - 12, -6)
      ..lineTo(aw - 12, -14)
      ..lineTo(aw, 0)
      ..lineTo(aw - 12, 14)
      ..lineTo(aw - 12, 6)
      ..lineTo(-aw, 6)
      ..close();

    // Glow
    canvas.drawPath(
        bodyPath,
        Paint()
          ..color = color.withValues(alpha: 0.3)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
    // Fill
    canvas.drawPath(bodyPath, Paint()..color = color);
    // Highlight
    canvas.drawPath(
        bodyPath,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.1)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1);

    canvas.restore();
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

/// ============ DATA TABLE PAINTER ============
class DataTablePainter extends CustomPainter {
  final ScadaWidget widget;
  DataTablePainter(this.widget);

  @override
  void paint(Canvas canvas, Size size) {
    _drawBackground(canvas, size, widget);

    final rows = widget.tableRows;
    final cols = widget.tableCols;
    final cells = widget.tableCells;
    final borderColor = colorFromHex(widget.tableBorderColor);
    final headerColor = colorFromHex(widget.tableHeaderColor);
    final showHeader = widget.tableShowHeader;
    final alarmColoring = widget.tableAlarmColoring;
    final showQualityIcon = widget.tableShowQualityIcon;

    const pad = 4.0;
    final tableW = size.width - pad * 2;
    final tableH = size.height - pad * 2;
    final cellW = tableW / cols;
    final cellH = tableH / rows;
    const tx = pad;
    const ty = pad;

    // Track merged areas that should be skipped
    final skip = <String>{};

    // Base header row background
    if (showHeader) {
      canvas.drawRect(
          Rect.fromLTWH(tx, ty, tableW, cellH), Paint()..color = headerColor);
    }

    // Draw merged cell backgrounds and content first
    for (final rawCell in cells) {
      final cell = Map<String, dynamic>.from(rawCell);
      final r = (cell['row'] ?? 0) as int;
      final c = (cell['col'] ?? 0) as int;
      final rowSpan = ((cell['rowSpan'] ?? 1) as num).toInt().clamp(1, rows);
      final colSpan = ((cell['colSpan'] ?? 1) as num).toInt().clamp(1, cols);
      final isHeader = r == 0 && showHeader;
      final cellRect = Rect.fromLTWH(
          tx + c * cellW, ty + r * cellH, cellW * colSpan, cellH * rowSpan);

      // Mark covered cells to skip later
      for (int rr = r; rr < r + rowSpan; rr++) {
        for (int cc = c; cc < c + colSpan; cc++) {
          if (!(rr == r && cc == c)) skip.add('$rr:$cc');
        }
      }

      // Alarm-based fill
      if (!isHeader && alarmColoring && cell['alarmColor'] != null) {
        canvas.drawRect(
            cellRect,
            Paint()
              ..color =
                  colorFromHex(cell['alarmColor']).withValues(alpha: 0.12));
      }

      final cellCx = cellRect.left + cellRect.width / 2;
      final cellCy = cellRect.top + cellRect.height / 2;
      final tagName = cell['tagName']?.toString() ?? '';
      final tagDesc = cell['tagDesc']?.toString() ?? '';
      final value = cell['value'];
      final unit = cell['unit']?.toString() ?? '';
      final quality = cell['quality']?.toString() ?? 'unknown';

      if (isHeader) {
        _drawText(canvas, cellCx, cellCy,
            tagName.isEmpty ? 'Col ${c + 1}' : tagName, 10, Colors.white,
            weight: FontWeight.bold);
      } else {
        if (value != null) {
          final valStr =
              value is double ? value.toStringAsFixed(1) : value.toString();
          _drawText(canvas, cellCx, cellCy - 6, '$valStr $unit', 11,
              colorFromHex(widget.primaryColor),
              weight: FontWeight.bold);
          _drawText(canvas, cellCx, cellCy + 8, tagName, 7,
              Colors.white.withValues(alpha: 0.4));
        } else {
          _drawText(canvas, cellCx, cellCy - 4, tagName, 9,
              Colors.white.withValues(alpha: 0.7));
          if (tagDesc.isNotEmpty) {
            _drawText(canvas, cellCx, cellCy + 8, tagDesc, 7,
                Colors.white.withValues(alpha: 0.3));
          }
        }

        // Quality icon
        if (showQualityIcon) {
          Color qColor;
          switch (quality) {
            case 'good':
              qColor = Colors.green;
              break;
            case 'bad':
              qColor = Colors.red;
              break;
            case 'uncertain':
              qColor = Colors.amber;
              break;
            default:
              qColor = Colors.grey;
          }
          canvas.drawCircle(Offset(cellRect.right - 8, cellRect.top + 8), 3,
              Paint()..color = qColor);
        }
      }
    }

    // Grid lines with merged-cell awareness
    final linePaint = Paint()
      ..color = borderColor
      ..strokeWidth = 1;
    for (int r = 0; r <= rows; r++) {
      final y = ty + r * cellH;
      canvas.drawLine(Offset(tx, y), Offset(tx + tableW, y), linePaint);
    }
    for (int c = 0; c <= cols; c++) {
      final x = tx + c * cellW;
      canvas.drawLine(Offset(x, ty), Offset(x, ty + tableH), linePaint);
    }

    // Redraw merged cells over grid to hide internal lines, then draw content again
    for (final rawCell in cells) {
      final cell = Map<String, dynamic>.from(rawCell);
      final r = (cell['row'] ?? 0) as int;
      final c = (cell['col'] ?? 0) as int;
      final rowSpan = ((cell['rowSpan'] ?? 1) as num).toInt().clamp(1, rows);
      final colSpan = ((cell['colSpan'] ?? 1) as num).toInt().clamp(1, cols);
      if (rowSpan <= 1 && colSpan <= 1) continue;
      final isHeader = r == 0 && showHeader;
      final cellRect = Rect.fromLTWH(
          tx + c * cellW, ty + r * cellH, cellW * colSpan, cellH * rowSpan);
      final cellCx = cellRect.left + cellRect.width / 2;
      final cellCy = cellRect.top + cellRect.height / 2;
      final tagName = cell['tagName']?.toString() ?? '';
      final tagDesc = cell['tagDesc']?.toString() ?? '';
      final value = cell['value'];
      final unit = cell['unit']?.toString() ?? '';
      final quality = cell['quality']?.toString() ?? 'unknown';

      Color fillColor;
      if (isHeader) {
        fillColor = headerColor;
      } else if (alarmColoring && cell['alarmColor'] != null) {
        fillColor = colorFromHex(cell['alarmColor']).withValues(alpha: 0.12);
      } else {
        fillColor = widget.bgTransparent
            ? const Color(0x00000000)
            : colorFromHex(widget.backgroundColor)
                .withValues(alpha: widget.bgOpacity);
      }

      canvas.drawRect(cellRect, Paint()..color = fillColor);
      canvas.drawRect(
          cellRect,
          Paint()
            ..color = borderColor
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1);

      if (isHeader) {
        _drawText(canvas, cellCx, cellCy,
            tagName.isEmpty ? 'Col ${c + 1}' : tagName, 10, Colors.white,
            weight: FontWeight.bold);
      } else {
        if (value != null) {
          final valStr =
              value is double ? value.toStringAsFixed(1) : value.toString();
          _drawText(canvas, cellCx, cellCy - 6, '$valStr $unit', 11,
              colorFromHex(widget.primaryColor),
              weight: FontWeight.bold);
          _drawText(canvas, cellCx, cellCy + 8, tagName, 7,
              Colors.white.withValues(alpha: 0.4));
        } else {
          _drawText(canvas, cellCx, cellCy - 4, tagName, 9,
              Colors.white.withValues(alpha: 0.7));
          if (tagDesc.isNotEmpty) {
            _drawText(canvas, cellCx, cellCy + 8, tagDesc, 7,
                Colors.white.withValues(alpha: 0.3));
          }
        }
        if (showQualityIcon) {
          Color qColor;
          switch (quality) {
            case 'good':
              qColor = Colors.green;
              break;
            case 'bad':
              qColor = Colors.red;
              break;
            case 'uncertain':
              qColor = Colors.amber;
              break;
            default:
              qColor = Colors.grey;
          }
          canvas.drawCircle(Offset(cellRect.right - 8, cellRect.top + 8), 3,
              Paint()..color = qColor);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

/// ============ ANIMATED PATH PAINTER (جریان مایع/گاز) ============
class AnimatedPathPainter extends CustomPainter {
  final ScadaWidget widget;
  final double animPhase; // 0.0 - 1.0 برای انیمیشن

  AnimatedPathPainter(this.widget, this.animPhase);

  @override
  void paint(Canvas canvas, Size size) {
    final flowColor = colorFromHex(widget.pathFlowColor);
    final pw = widget.pathWidth;
    final flowing =
        widget.pathFlowing && (widget.boolValue || widget.value > 0);
    final dir = widget.pathDirection;
    final cx = size.width / 2;
    final cy = size.height / 2;

    final branches = _buildBranches(size, dir, cx, cy);

    final pipePaint = Paint()
      ..shader = ui.Gradient.linear(
          Offset(0, cy - pw / 2), Offset(0, cy + pw / 2), [
        const Color(0xFF5A6A7A),
        const Color(0xFF3A4A5A),
        const Color(0xFF2A3A4A)
      ], [
        0,
        0.5,
        1.0
      ])
      ..strokeWidth = pw + 4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    final innerPaint = Paint()
      ..color = const Color(0xFF1A2A3A)
      ..strokeWidth = pw
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    final highlightPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.08)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    for (final pts in branches) {
      final pipePath = Path();
      for (int i = 0; i < pts.length; i++) {
        if (i == 0) {
          pipePath.moveTo(pts[i].dx, pts[i].dy);
        } else {
          pipePath.lineTo(pts[i].dx, pts[i].dy);
        }
      }
      canvas.drawPath(pipePath, pipePaint);
      canvas.drawPath(pipePath, innerPaint);
      canvas.drawPath(pipePath, highlightPaint);

      if (flowing) {
        final totalLen = _pathLength(pts);
        final particleCount = math.max(1, (totalLen / 20).floor());
        final lanes = widget.pathLanes.clamp(1, 6);
        final particleSize = math.max(1.2, pw * 0.22);

        for (int lane = 0; lane < lanes; lane++) {
          final laneShift =
              lanes == 1 ? 0.0 : ((lane / (lanes - 1)) - 0.5) * (pw * 0.45);
          for (int i = 0; i < particleCount; i++) {
            final base =
                ((i / particleCount) + animPhase * widget.pathSpeed) % 1.0;
            final t = widget.pathReverse ? (1.0 - base) : base;
            final pos = _pointAlongPath(pts, t, totalLen);
            final opacity = 0.25 + 0.75 * math.sin(base * math.pi);
            final shifted = _shiftPointForDirection(pos, pts, laneShift);
            canvas.drawCircle(
                shifted,
                particleSize + 2,
                Paint()
                  ..color = flowColor.withValues(alpha: 0.18 * opacity)
                  ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4));
            canvas.drawCircle(shifted, particleSize,
                Paint()..color = flowColor.withValues(alpha: opacity));
          }
        }

        canvas.drawPath(
            pipePath,
            Paint()
              ..color = flowColor.withValues(alpha: 0.12)
              ..strokeWidth = pw - 2
              ..style = PaintingStyle.stroke
              ..strokeCap = StrokeCap.round
              ..strokeJoin = StrokeJoin.round
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4));
      }

      // Flanges for each branch ends
      for (final p in [pts.first, pts.last]) {
        canvas.drawCircle(
            p,
            pw / 2 + 3,
            Paint()
              ..shader = ui.Gradient.radial(p, pw / 2 + 4,
                  [const Color(0xFF6A7A8A), const Color(0xFF3A4A5A)]));
      }
    }

    // Display text on path
    final displayText = widget.pathDisplayText.isNotEmpty
        ? widget.pathDisplayText
        : (widget.unit.isNotEmpty
            ? '${widget.value.toStringAsFixed(1)} ${widget.unit}'
            : widget.label);
    if (displayText.isNotEmpty) {
      final textW = math.min(size.width * 0.5, 140.0);
      const textH = 20.0;
      final tx = (size.width - textW) / 2;
      final ty = math.max(2.0, cy - textH / 2);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(tx, ty, textW, textH), const Radius.circular(8)),
        Paint()..color = Colors.black.withValues(alpha: 0.35),
      );
      _drawText(canvas, tx + textW / 2, ty + textH / 2 + 1, displayText, 9,
          Colors.white,
          weight: FontWeight.w600);
    }
  }

  List<List<Offset>> _buildBranches(
      Size size, String dir, double cx, double cy) {
    switch (dir) {
      case 'vertical':
        return [
          [Offset(cx, 0), Offset(cx, size.height)]
        ];
      case 'elbow_right':
        return [
          [Offset(0, cy), Offset(cx, cy), Offset(cx, size.height)]
        ];
      case 'elbow_left':
        return [
          [Offset(cx, 0), Offset(cx, cy), Offset(size.width, cy)]
        ];
      case 'elbow_down':
        return [
          [Offset(cx, 0), Offset(cx, cy), Offset(size.width, cy)]
        ];
      case 'elbow_up':
        return [
          [Offset(0, cy), Offset(cx, cy), Offset(cx, 0)]
        ];
      case 'tee_right':
        return [
          [Offset(0, cy), Offset(size.width, cy)],
          [Offset(cx, cy), Offset(cx, size.height)],
        ];
      case 'tee_down':
        return [
          [Offset(cx, 0), Offset(cx, size.height)],
          [Offset(cx, cy), Offset(size.width, cy)],
        ];
      case 'cross':
        return [
          [Offset(0, cy), Offset(size.width, cy)],
          [Offset(cx, 0), Offset(cx, size.height)],
        ];
      default:
        return [
          [Offset(0, cy), Offset(size.width, cy)]
        ];
    }
  }

  double _pathLength(List<Offset> pts) {
    double len = 0;
    for (int i = 1; i < pts.length; i++) {
      len += (pts[i] - pts[i - 1]).distance;
    }
    return len;
  }

  Offset _pointAlongPath(List<Offset> pts, double t, double totalLen) {
    double target = t * totalLen;
    double accumulated = 0;
    for (int i = 1; i < pts.length; i++) {
      final segLen = (pts[i] - pts[i - 1]).distance;
      if (accumulated + segLen >= target) {
        final segT = (target - accumulated) / segLen;
        return Offset.lerp(pts[i - 1], pts[i], segT)!;
      }
      accumulated += segLen;
    }
    return pts.last;
  }

  Offset _shiftPointForDirection(Offset p, List<Offset> pts, double shift) {
    if (pts.length < 2 || shift == 0) return p;
    final a = pts.first;
    final b = pts.length > 1 ? pts[1] : pts.first;
    final dx = b.dx - a.dx;
    final dy = b.dy - a.dy;
    if (dx.abs() >= dy.abs()) {
      return Offset(p.dx, p.dy + shift);
    }
    return Offset(p.dx + shift, p.dy);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

// =================== HELPER FUNCTIONS ===================
double _clamp(double v) => v.clamp(0.0, 1.0);
double _degToRad(double deg) => deg * math.pi / 180;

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

// ============ SINGLE SEGMENT BAR (با سگمنت‌های مجزا) ============
class SingleSegmentBarPainter extends CustomPainter {
  final ScadaWidget widget;
  SingleSegmentBarPainter(this.widget);

  @override
  void paint(Canvas canvas, Size size) {
    final v = widget.scaledValue;
    final pct =
        _clamp((v - widget.minValue) / (widget.maxValue - widget.minValue));
    final isVertical = widget.barOrientation == 'vertical';
    final alarmColor =
        widget.isInAlarm ? colorFromHex(widget.alarm.alarmColor) : null;
    final fillColor = alarmColor ?? colorFromHex(widget.primaryColor);

    _drawBackground(canvas, size, widget);

    if (isVertical) {
      _drawVertical(canvas, size, pct, fillColor);
    } else {
      _drawHorizontal(canvas, size, pct, fillColor);
    }
  }

  void _drawVertical(Canvas canvas, Size size, double pct, Color fillColor) {
    const n = 10;
    final cx = size.width / 2;
    final barW = (size.width - 40).clamp(24.0, size.width - 40);
    final barH = math.max(40.0, size.height - 60);
    final bx = cx - barW / 2;
    const by = 14.0;
    const gap = 2.0;
    final segH = (barH - gap * (n - 1)) / n;
    final lit = (pct * n).round().clamp(0, n);

    // Track background — lighter shade so unlit segments are visible
    final trackRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(bx, by, barW, barH), const Radius.circular(6));
    canvas.drawRRect(trackRect, Paint()..color = const Color(0xFF0F172A));
    // Track border
    canvas.drawRRect(
        trackRect,
        Paint()
          ..color = const Color(0xFF475569).withValues(alpha: 0.4)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5);

    // Segments bottom to top
    for (int i = n - 1; i >= 0; i--) {
      final segY = by + barH - (i + 1) * segH - i * gap;
      final segRect = RRect.fromRectAndRadius(
          Rect.fromLTWH(bx + 3, segY, barW - 6, segH), const Radius.circular(3));
      final isLit = i < lit;
      final t = (i + 0.5) / n;

      Color segColor;
      if (t < 0.5) {
        segColor = const Color(0xFF22C55E);
      } else if (t < 0.75) {
        segColor = const Color(0xFFEAB308);
      } else if (t < 0.9) {
        segColor = const Color(0xFFF97316);
      } else {
        segColor = const Color(0xFFEF4444);
      }

      if (isLit) {
        // Glow
        canvas.drawRRect(
            RRect.fromRectAndRadius(
                Rect.fromLTWH(bx + 1, segY - 1, barW - 2, segH + 2),
                const Radius.circular(4)),
            Paint()
              ..color = segColor.withValues(alpha: 0.2)
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3));
        // Filled segment
        canvas.drawRRect(
            segRect,
            Paint()
              ..shader = ui.Gradient.linear(
                  Offset(bx, segY), Offset(bx + barW, segY), [
                segColor.withValues(alpha: 0.6),
                segColor,
              ]));
        // Highlight on top
        canvas.drawRRect(
            RRect.fromRectAndRadius(
                Rect.fromLTWH(bx + 5, segY + 2, barW - 14, segH * 0.35),
                const Radius.circular(2)),
            Paint()..color = Colors.white.withValues(alpha: 0.2));
      } else {
        // Unlit segment — visible outline so it's not invisible
        canvas.drawRRect(segRect,
            Paint()..color = const Color(0xFF1E293B));
        canvas.drawRRect(
            segRect,
            Paint()
              ..color = const Color(0xFF475569).withValues(alpha: 0.2)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 0.5);
      }
    }

    // Scale marks
    for (final l in [0.0, 0.25, 0.5, 0.75, 1.0]) {
      final my = by + barH * (1 - l);
      canvas.drawLine(
          Offset(bx - 6, my),
          Offset(bx - 2, my),
          Paint()
            ..color = Colors.white.withValues(alpha: 0.3)
            ..strokeWidth = 1);
      _drawText(canvas, bx - 10, my - 4, '${(l * 100).toInt()}', 7,
          Colors.white.withValues(alpha: 0.35),
          align: TextAlign.right);
    }

    _drawTextWithShadow(canvas, cx, size.height - 12,
        '${widget.scaledValue.toStringAsFixed(1)}${widget.unit}', 14, fillColor,
        weight: FontWeight.bold);
    _drawText(canvas, cx, size.height - 28, widget.label, 9,
        colorFromHex(widget.textColor).withValues(alpha: 0.6),
        align: TextAlign.center);
  }

  void _drawHorizontal(Canvas canvas, Size size, double pct, Color fillColor) {
    const n = 10;
    final cy = size.height / 2 + 6;
    final barW = size.width - 40;
    final barH = (size.height - 48).clamp(20.0, size.height - 48);
    const bx = 20.0;
    final by = cy - barH / 2;
    const gap = 2.0;
    final segW = (barW - gap * (n - 1)) / n;
    final lit = (pct * n).round().clamp(0, n);

    // Track background — solid dark
    final trackRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(bx, by, barW, barH), const Radius.circular(6));
    canvas.drawRRect(trackRect, Paint()..color = const Color(0xFF0F172A));
    canvas.drawRRect(
        trackRect,
        Paint()
          ..color = const Color(0xFF475569).withValues(alpha: 0.4)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5);

    for (int i = 0; i < n; i++) {
      final segX = bx + i * (segW + gap);
      final segRect = RRect.fromRectAndRadius(
          Rect.fromLTWH(segX, by + 3, segW, barH - 6), const Radius.circular(3));
      final isLit = i < lit;
      final t = (i + 0.5) / n;

      Color segColor;
      if (t < 0.5) {
        segColor = const Color(0xFF22C55E);
      } else if (t < 0.75) {
        segColor = const Color(0xFFEAB308);
      } else if (t < 0.9) {
        segColor = const Color(0xFFF97316);
      } else {
        segColor = const Color(0xFFEF4444);
      }

      if (isLit) {
        // Glow
        canvas.drawRRect(
            RRect.fromRectAndRadius(
                Rect.fromLTWH(segX - 1, by + 1, segW + 2, barH - 2),
                const Radius.circular(4)),
            Paint()
              ..color = segColor.withValues(alpha: 0.2)
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3));
        // Filled segment
        canvas.drawRRect(
            segRect,
            Paint()
              ..shader = ui.Gradient.linear(
                  Offset(segX, by), Offset(segX, by + barH), [
                segColor.withValues(alpha: 0.5),
                segColor,
              ]));
        // Highlight
        canvas.drawRRect(
            RRect.fromRectAndRadius(
                Rect.fromLTWH(segX + 3, by + 4, segW - 8, (barH - 8) * 0.35),
                const Radius.circular(2)),
            Paint()..color = Colors.white.withValues(alpha: 0.2));
      } else {
        // Unlit — visible outline
        canvas.drawRRect(segRect,
            Paint()..color = const Color(0xFF1E293B));
        canvas.drawRRect(
            segRect,
            Paint()
              ..color = const Color(0xFF475569).withValues(alpha: 0.2)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 0.5);
      }
    }

    for (final l in [0.0, 0.25, 0.5, 0.75, 1.0]) {
      final mx = bx + barW * l;
      canvas.drawLine(
          Offset(mx, by + barH + 2),
          Offset(mx, by + barH + 6),
          Paint()
            ..color = Colors.white.withValues(alpha: 0.3)
            ..strokeWidth = 1);
      _drawText(canvas, mx, by + barH + 10, '${(l * 100).toInt()}', 7,
          Colors.white.withValues(alpha: 0.35),
          align: TextAlign.center);
    }

    _drawTextWithShadow(canvas, size.width / 2, cy,
        '${widget.scaledValue.toStringAsFixed(1)}${widget.unit}', 14, fillColor,
        weight: FontWeight.bold);
    _drawText(canvas, 20, 12, widget.label, 9,
        colorFromHex(widget.textColor).withValues(alpha: 0.6),
        align: TextAlign.left);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

// ============ BATCH SEGMENT BAR ============
class BatchSegmentBarPainter extends CustomPainter {
  final ScadaWidget widget;
  BatchSegmentBarPainter(this.widget);

  @override
  void paint(Canvas canvas, Size size) {
    final isVertical = widget.barOrientation == 'vertical';
    _drawBackground(canvas, size, widget);

    // Generate defaults so the bar always shows something
    var items = widget.barItems;
    if (items.isEmpty) {
      items = [
        {'label': 'A', 'value': 65, 'unit': ''},
        {'label': 'B', 'value': 42, 'unit': ''},
        {'label': 'C', 'value': 78, 'unit': ''},
        {'label': 'D', 'value': 30, 'unit': ''},
      ];
    }

    const int segCount = 10;                // ← 10 سگمنت دقيقاً مثل SingleSegmentBar
    const double barGap = 6.0;
    final int barCount = items.length.clamp(1, 8);
    final double totalBarGap = barGap * (barCount - 1);

    final double trackW = size.width - 32;
    final double trackH = size.height - 32;

    // محاسبه ابعاد هر نوار بر اساس جهت
    final double barW = isVertical
        ? (trackW - totalBarGap) / barCount
        : trackW;
    final double barH = isVertical
        ? trackH
        : (trackH - totalBarGap) / barCount;

    if (barW < 6 || barH < 20) return;

    for (int i = 0; i < barCount; i++) {
      final item = items[i];
      final double val = (item['value'] as num?)?.toDouble() ?? widget.value;
      final double pct = _clamp((val - widget.zero) / (widget.span > 0 ? widget.span : 100));
      final int lit = (pct * segCount).round().clamp(0, segCount);

      final double bx = isVertical ? 16.0 + i * (barW + barGap) : 16.0;
      final double by = isVertical ? 16.0 : 16.0 + i * (barH + barGap);

      // === Track (پس‌زمینه تیره نوار) ===
      final trackRect = RRect.fromRectAndRadius(
          Rect.fromLTWH(bx, by, barW, barH), const Radius.circular(4));
      canvas.drawRRect(trackRect, Paint()..color = const Color(0xFF0F172A));
      canvas.drawRRect(
          trackRect,
          Paint()
            ..color = const Color(0xFF475569).withValues(alpha: 0.25)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1);

      // === 10 سگمنت مجزا ===
      const double segGap = 1.5;
      final double segSize = isVertical
          ? ((barH - 4) - segGap * (segCount - 1)) / segCount
          : ((barW - 4) - segGap * (segCount - 1)) / segCount;

      for (int s = segCount - 1; s >= 0; s--) {
        final int segIdx = isVertical ? s : s; // bottom→top / left→right
        final bool isLit = segIdx < lit;
        final double t = (segIdx + 0.5) / segCount;

        // تعیین رنگ بر اساس موقعیت سگمنت
        Color segColor;
        if (t < 0.5) {
          segColor = const Color(0xFF22C55E);
        } else if (t < 0.75) {
          segColor = const Color(0xFFEAB308);
        } else if (t < 0.9) {
          segColor = const Color(0xFFF97316);
        } else {
          segColor = const Color(0xFFEF4444);
        }

        if (isVertical) {
          // عمودی: از پایین به بالا
          final double segX = bx + 2;
          final double segY = by + 2 + (barH - 4) - (s + 1) * segSize - s * segGap;
          final segRect = RRect.fromRectAndRadius(
              Rect.fromLTWH(segX, segY, barW - 4, segSize),
              const Radius.circular(2));

          if (isLit) {
            // Glow
            canvas.drawRRect(
                RRect.fromRectAndRadius(
                    Rect.fromLTWH(bx + 1, segY - 1, barW - 2, segSize + 2),
                    const Radius.circular(3)),
                Paint()
                  ..color = segColor.withValues(alpha: 0.15)
                  ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2));
            // Segment fill
            canvas.drawRRect(
                segRect,
                Paint()
                  ..shader = ui.Gradient.linear(
                      Offset(segX, segY), Offset(segX + barW - 4, segY), [
                    segColor.withValues(alpha: 0.6),
                    segColor,
                  ]));
            // Highlight
            if (segSize > 4) {
              canvas.drawRRect(
                  RRect.fromRectAndRadius(
                      Rect.fromLTWH(segX + 2, segY + 1,
                          (barW - 8).clamp(2.0, barW - 8), segSize * 0.3),
                      const Radius.circular(1.5)),
                  Paint()..color = Colors.white.withValues(alpha: 0.15));
            }
          } else {
            // Unlit
            canvas.drawRRect(segRect,
                Paint()..color = const Color(0xFF1E293B));
            canvas.drawRRect(
                segRect,
                Paint()
                  ..color = const Color(0xFF475569).withValues(alpha: 0.15)
                  ..style = PaintingStyle.stroke
                  ..strokeWidth = 0.5);
          }
        } else {
          // افقی: از چپ به راست
          final double segX = bx + 2 + s * (segSize + segGap);
          final double segY = by + 2;
          final segRect = RRect.fromRectAndRadius(
              Rect.fromLTWH(segX, segY, segSize, barH - 4),
              const Radius.circular(2));

          if (isLit) {
            canvas.drawRRect(
                RRect.fromRectAndRadius(
                    Rect.fromLTWH(segX - 1, by + 1, segSize + 2, barH - 2),
                    const Radius.circular(3)),
                Paint()
                  ..color = segColor.withValues(alpha: 0.15)
                  ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2));
            canvas.drawRRect(
                segRect,
                Paint()
                  ..shader = ui.Gradient.linear(
                      Offset(segX, segY), Offset(segX, segY + barH - 4), [
                    segColor.withValues(alpha: 0.6),
                    segColor,
                  ]));
            if (segSize > 4) {
              canvas.drawRRect(
                  RRect.fromRectAndRadius(
                      Rect.fromLTWH(segX + 1, segY + 2,
                          segSize * 0.3, (barH - 8).clamp(2.0, barH - 8)),
                      const Radius.circular(1.5)),
                  Paint()..color = Colors.white.withValues(alpha: 0.15));
            }
          } else {
            canvas.drawRRect(segRect,
                Paint()..color = const Color(0xFF1E293B));
            canvas.drawRRect(
                segRect,
                Paint()
                  ..color = const Color(0xFF475569).withValues(alpha: 0.15)
                  ..style = PaintingStyle.stroke
                  ..strokeWidth = 0.5);
          }
        }
      }

      // === مقدار وسط سگمنت‌ها + عنوان بالا + تگ پایین ===
      final itemLabel = item['label'] as String? ?? '';
      final itemTag = item['tagId'] as String? ?? '';
      final tagShort = itemTag.isNotEmpty ? itemTag.split('.').last : '';
      final displayLabel = itemLabel.isNotEmpty ? itemLabel : tagShort;
      final displayVal = (item['value'] as num?)?.toDouble() ?? widget.value;

      if (isVertical) {
        // عنوان کوچک بالای track
        if (displayLabel.isNotEmpty) {
          _drawText(canvas, bx + barW / 2, by + 10, displayLabel, 7,
              Colors.white.withValues(alpha: 0.8),
              align: TextAlign.center);
        }
        // مقدار بزرگ وسط سگمنت‌ها
        if (barH > 30) {
          final textSize = (barW / 3).clamp(10.0, 20.0);
          // پس‌زمینه تیره پشت متن برای خوانایی
          final pillH = (textSize + 10).clamp(16.0, barH * 0.6);
          final pillW = (barW * 0.7).clamp(26.0, barW - 4);
          final pillRect = RRect.fromRectAndRadius(
              Rect.fromCenter(
                  center: Offset(bx + barW / 2, by + barH / 2),
                  width: pillW,
                  height: pillH),
              Radius.circular(pillH / 3));
          canvas.drawRRect(pillRect,
              Paint()..color = Colors.black.withValues(alpha: 0.45));
          canvas.drawRRect(
              pillRect,
              Paint()
                ..color = Colors.white.withValues(alpha: 0.06)
                ..style = PaintingStyle.stroke
                ..strokeWidth = 0.5);
          _drawTextWithShadow(canvas, bx + barW / 2, by + barH / 2 + 2,
              displayVal.toStringAsFixed(1),
              textSize,
              Colors.white,
              weight: FontWeight.bold);
        }
        // تگ پایین track (فقط اگر با عنوان متفاوت باشد)
        if (barH > 45 && tagShort.isNotEmpty && tagShort != displayLabel) {
          _drawText(canvas, bx + barW / 2, by + barH - 4, tagShort, 6,
              Colors.white.withValues(alpha: 0.6),
              align: TextAlign.center);
        }
      } else {
        // مقدار وسط سگمنت‌های افقی
        if (barW > 30) {
          _drawTextWithShadow(canvas, bx + barW / 2, by + barH / 2 + 2,
              displayVal.toStringAsFixed(1),
              (barH / 2.5).clamp(8.0, 16.0),
              Colors.white,
              weight: FontWeight.bold);
        }
        // عنوان کنار
        if (displayLabel.isNotEmpty) {
          _drawText(canvas, 14, by + barH / 2, displayLabel, 7,
              Colors.white.withValues(alpha: 0.8),
              align: TextAlign.right);
        }
        // تگ در سمت راست
        if (barW > 30 && tagShort.isNotEmpty && tagShort != displayLabel) {
          _drawText(canvas, bx + barW - 4, by + barH / 2, tagShort, 6,
              Colors.white.withValues(alpha: 0.6),
              align: TextAlign.right);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

// ============ SINGLE INDICATOR BAR ============
class SingleIndicatorBarPainter extends CustomPainter {
  final ScadaWidget widget;
  SingleIndicatorBarPainter(this.widget);

  @override
  void paint(Canvas canvas, Size size) {
    final v = widget.scaledValue;
    final pct =
        _clamp((v - widget.minValue) / (widget.maxValue - widget.minValue));
    final isVertical = widget.barOrientation == 'vertical';
    final alarmColor =
        widget.isInAlarm ? colorFromHex(widget.alarm.alarmColor) : null;
    final fillColor = alarmColor ?? colorFromHex(widget.primaryColor);

    _drawBackground(canvas, size, widget);

    final cx = size.width / 2;
    final cy = size.height / 2;
    final useFixedThickness = widget.barThickness > 0;
    final barW = isVertical
        ? (useFixedThickness ? widget.barThickness : math.max(10.0, (size.width - 20) * 0.25))
        : size.width - 60;
    final barH = isVertical
        ? size.height - 50
        : (useFixedThickness ? widget.barThickness : math.max(10.0, size.height * 0.25));
    final bx = cx - barW / 2;
    final by = isVertical ? 14.0 : cy - barH / 2;

    // Track
    final track = RRect.fromRectAndRadius(
        Rect.fromLTWH(bx, by, barW, barH), const Radius.circular(7));
    canvas.drawRRect(track, Paint()..color = const Color(0xFF1A2535));
    canvas.drawRRect(
        track,
        Paint()
          ..color = const Color(0xFF334155).withValues(alpha: 0.5)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1);

    // Fill
    final fillLen = pct * (isVertical ? barH : barW);
    final fillRect = isVertical
        ? RRect.fromRectAndRadius(
            Rect.fromLTWH(bx, by + barH - fillLen, barW, fillLen),
            const Radius.circular(7))
        : RRect.fromRectAndRadius(
            Rect.fromLTWH(bx, by, fillLen, barH), const Radius.circular(7));
    canvas.drawRRect(
        fillRect,
        Paint()
          ..shader = ui.Gradient.linear(Offset(bx, by), Offset(bx + barW, by),
              [fillColor.withValues(alpha: 0.6), fillColor]));

    // Threshold lines
    final thresholds = [0.5, 0.75, 0.9];
    for (final t in thresholds) {
      final ly = isVertical ? by + barH * (1 - t) : bx + barW * t;
      final lx = isVertical ? bx - 4 : ly;
      if (isVertical) {
        canvas.drawLine(
            Offset(lx, ly),
            Offset(bx + barW + 4, ly),
            Paint()
              ..color = Colors.white.withValues(alpha: 0.2)
              ..strokeWidth = 0.5);
      } else {
        canvas.drawLine(
            Offset(ly, by - 4),
            Offset(ly, by + barH + 4),
            Paint()
              ..color = Colors.white.withValues(alpha: 0.2)
              ..strokeWidth = 0.5);
      }
    }

    // Indicator arrow
    final indPos = pct * (isVertical ? barH : barW);
    final indX = isVertical ? bx + barW + 8 : bx + indPos;
    final indY = isVertical ? by + barH - indPos : by - 6;
    final arrowPath = Path()
      ..moveTo(indX, indY - 4)
      ..lineTo(indX + 5, indY)
      ..lineTo(indX, indY + 4)
      ..close();
    canvas.drawPath(arrowPath, Paint()..color = fillColor);

    // Value
    _drawTextWithShadow(canvas, cx, size.height - 12,
        '${v.toStringAsFixed(1)}${widget.unit}', 14, fillColor,
        weight: FontWeight.bold);
    _drawText(canvas, cx, 8, widget.label, 9,
        colorFromHex(widget.textColor).withValues(alpha: 0.6),
        align: TextAlign.center);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

// ============ BATCH INDICATOR BAR ============
class BatchIndicatorBarPainter extends CustomPainter {
  final ScadaWidget widget;
  BatchIndicatorBarPainter(this.widget);

  @override
  void paint(Canvas canvas, Size size) {
    _drawBackground(canvas, size, widget);

    // Generate defaults so something shows
    var items = widget.barItems;
    if (items.isEmpty) {
      items = [
        {'label': 'Flow', 'value': 72, 'unit': 'L/m'},
        {'label': 'Pres', 'value': 45, 'unit': 'Bar'},
        {'label': 'Temp', 'value': 88, 'unit': '°C'},
      ];
    }

    final barCount = items.length.clamp(1, 8);
    final gap = math.max(8.0, size.height * 0.03);
    final useFixedThickness = widget.barThickness > 0;
    final barW = (size.width - 60).clamp(60.0, double.infinity);
    final barH = useFixedThickness
        ? widget.barThickness
        : math.max(12.0, (size.height - 20 - gap * (barCount - 1)) / barCount);

    for (int i = 0; i < barCount; i++) {
      final item = items[i];
      final val = (item['value'] as num?)?.toDouble() ?? widget.value;
      final pct = _clamp((val - widget.zero) / (widget.span > 0 ? widget.span : 100));
      final y = 14.0 + i * (barH + gap);

      final track = RRect.fromRectAndRadius(
          Rect.fromLTWH(20, y, barW, barH), const Radius.circular(4));
      canvas.drawRRect(track, Paint()..color = const Color(0xFF0F172A));
      canvas.drawRRect(
          track,
          Paint()
            ..color = const Color(0xFF475569).withValues(alpha: 0.3)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1);

      // Determine color first (needed for both fill and arrow)
      Color segColor;
      if (pct < 0.5) {
        segColor = const Color(0xFF22C55E);
      } else if (pct < 0.75) {
        segColor = const Color(0xFFEAB308);
      } else if (pct < 0.9) {
        segColor = const Color(0xFFF97316);
      } else {
        segColor = const Color(0xFFEF4444);
      }

      // Fill
      final fillW = barW * pct;
      if (fillW > 2) {
        final fillRect = RRect.fromRectAndRadius(
            Rect.fromLTWH(20, y + 1, fillW - 1, barH - 2),
            const Radius.circular(3));
        canvas.drawRRect(
            fillRect,
            Paint()
              ..shader = ui.Gradient.linear(
                  Offset(20, y), Offset(20 + barW, y), [
                segColor.withValues(alpha: 0.5),
                segColor,
              ]));
      }

      // Indicator arrow
      final indX = 20 + fillW;
      final triPath = Path()
        ..moveTo(indX, y - 3)
        ..lineTo(indX + 5, y + barH / 2)
        ..lineTo(indX, y + barH + 3)
        ..close();
      canvas.drawPath(triPath, Paint()..color = segColor);

      // === عنوان + مقدار وسط بار + تگ ===
      final itemLabel = item['label'] as String? ?? '';
      final itemTag = item['tagId'] as String? ?? '';
      final tagShort = itemTag.isNotEmpty ? itemTag.split('.').last : '';
      final displayLabel = itemLabel.isNotEmpty ? itemLabel : tagShort;
      final itemVal = (item['value'] as num?)?.toDouble() ?? widget.value;

      // عنوان سمت چپ
      if (displayLabel.isNotEmpty) {
        _drawText(canvas, 12, y + barH / 2 - 6, displayLabel, 7,
            Colors.white.withValues(alpha: 0.8),
            align: TextAlign.right);
      }

      // مقدار وسط بار (با پس‌زمینه)
      if (barH > 22) {
        final textSize = (barH / 2.5).clamp(8.0, barH * 0.7);
        final pillH = ((textSize + 6).clamp(12.0, math.max(12.0, barH - 2)) as double);
        final pillW = ((barW * 0.25).clamp(20.0, math.max(20.0, barW * 0.35)) as double);
        final pillRect = RRect.fromRectAndRadius(
            Rect.fromCenter(
                center: Offset(20 + barW * 0.6, y + barH / 2),
                width: pillW,
                height: pillH),
            Radius.circular(pillH / 3));
        canvas.drawRRect(pillRect,
            Paint()..color = Colors.black.withValues(alpha: 0.5));
        canvas.drawRRect(
            pillRect,
            Paint()
              ..color = Colors.white.withValues(alpha: 0.08)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 0.5);
        _drawTextWithShadow(canvas, 20 + barW * 0.6, y + barH / 2 + 1,
            itemVal.toStringAsFixed(1),
            textSize, Colors.white,
            weight: FontWeight.bold);
      }

      // تگ سمت راست
      if (barH > 22 && tagShort.isNotEmpty && tagShort != displayLabel) {
        _drawText(canvas, 20 + barW + 6, y + barH / 2 + 1, tagShort, 6,
            Colors.white.withValues(alpha: 0.6),
            align: TextAlign.left);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

// ============ PUMP ============
class PumpPainter extends CustomPainter {
  final ScadaWidget widget;
  final double rotation;
  PumpPainter(this.widget, [this.rotation = 0]);

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final r = math.min(size.width, size.height) * 0.3;
    final on = widget.boolValue;
    final color =
        on ? colorFromHex(widget.activeColor) : const Color(0xFF475569);
    final bodyColor = on ? const Color(0xFF3B82F6) : const Color(0xFF334155);

    _drawBackground(canvas, size, widget);

    // Body
    canvas.drawCircle(Offset(cx, cy), r, Paint()..color = bodyColor);
    canvas.drawCircle(
        Offset(cx, cy),
        r,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.1)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2);

    // Inlet/outlet pipes
    canvas.drawLine(
        Offset(0, cy),
        Offset(cx - r, cy),
        Paint()
          ..color = const Color(0xFF64748B)
          ..strokeWidth = 6
          ..strokeCap = StrokeCap.round);
    canvas.drawLine(
        Offset(cx + r, cy),
        Offset(size.width, cy),
        Paint()
          ..color = const Color(0xFF64748B)
          ..strokeWidth = 6
          ..strokeCap = StrokeCap.round);

    // Impeller
    canvas.save();
    canvas.translate(cx, cy);
    if (on) canvas.rotate(rotation);
    for (int i = 0; i < 6; i++) {
      final angle = i * math.pi / 3;
      canvas.drawLine(
          const Offset(0, 0),
          Offset(r * 0.6 * math.cos(angle), r * 0.6 * math.sin(angle)),
          Paint()
            ..color = color
            ..strokeWidth = 3
            ..strokeCap = StrokeCap.round);
    }
    canvas.restore();

    // Center hub
    canvas.drawCircle(Offset(cx, cy), r * 0.2,
        Paint()..color = Colors.white.withValues(alpha: 0.3));
    canvas.drawCircle(Offset(cx, cy), r * 0.15, Paint()..color = color);

    // Label
    _drawText(canvas, cx, size.height - 10,
        '${widget.label} ${on ? "ON" : "OFF"}', 9, color,
        align: TextAlign.center);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) {
    if (oldDelegate is PumpPainter && oldDelegate.rotation == rotation) {
      return false;
    }
    return true;
  }
}

// ============ COMPRESSOR ============
class CompressorPainter extends CustomPainter {
  final ScadaWidget widget;
  CompressorPainter(this.widget);

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final on = widget.boolValue;
    final bodyColor = on ? const Color(0xFF3B82F6) : const Color(0xFF334155);
    final accentColor = on ? const Color(0xFF60A5FA) : const Color(0xFF475569);

    _drawBackground(canvas, size, widget);

    // Main cylinder
    final tankW = size.width * 0.5;
    final tankH = size.height * 0.45;
    final tankRect = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx, cy), width: tankW, height: tankH),
        const Radius.circular(12));
    canvas.drawRRect(tankRect, Paint()..color = bodyColor);
    canvas.drawRRect(
        tankRect,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.1)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2);

    // Top dome
    canvas.drawOval(
        Rect.fromCenter(
            center: Offset(cx, cy - tankH / 2),
            width: tankW,
            height: tankH * 0.4),
        Paint()..color = bodyColor.withValues(alpha: 0.8));
    canvas.drawOval(
        Rect.fromCenter(
            center: Offset(cx, cy - tankH / 2),
            width: tankW,
            height: tankH * 0.4),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.1)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1);

    // Outlet pipe
    canvas.drawLine(
        Offset(cx, cy - tankH / 2),
        Offset(cx, 10),
        Paint()
          ..color = const Color(0xFF64748B)
          ..strokeWidth = 4);
    canvas.drawLine(
        Offset(cx, 10),
        Offset(cx + 20, 10),
        Paint()
          ..color = const Color(0xFF64748B)
          ..strokeWidth = 4);

    // Pressure gauge
    canvas.drawCircle(
        Offset(cx, cy), tankW * 0.2, Paint()..color = const Color(0xFF0F172A));
    canvas.drawCircle(
        Offset(cx, cy),
        tankW * 0.2,
        Paint()
          ..color = accentColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2);

    // Gauge needle
    if (on) {
      canvas.save();
      canvas.translate(cx, cy);
      canvas.rotate(0.3 + 0.1 * widget.scaledValue);
      canvas.drawLine(
          const Offset(0, 0),
          Offset(tankW * 0.15, 0),
          Paint()
            ..color = const Color(0xFFEF4444)
            ..strokeWidth = 2);
      canvas.restore();
    }

    // Base
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(cx - tankW * 0.4, cy + tankH / 2, tankW * 0.8, 8),
            const Radius.circular(4)),
        Paint()..color = const Color(0xFF1E293B));

    // Label
    _drawText(canvas, cx, size.height - 10,
        '${widget.label} ${on ? "ON" : "OFF"}', 9, accentColor,
        align: TextAlign.center);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

// ============ FLOW METER ============
class FlowMeterPainter extends CustomPainter {
  final ScadaWidget widget;
  final double flowPhase;
  FlowMeterPainter(this.widget, [this.flowPhase = 0]);

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final v = widget.scaledValue;
    final on = widget.boolValue;
    final color =
        on ? colorFromHex(widget.activeColor) : const Color(0xFF475569);

    _drawBackground(canvas, size, widget);

    // Pipe horizontal
    final pipeW = size.width * 0.8;
    final pipeH = size.height * 0.15;
    final pipeRect = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx, cy), width: pipeW, height: pipeH),
        Radius.circular(pipeH / 2));
    canvas.drawRRect(pipeRect, Paint()..color = const Color(0xFF334155));
    canvas.drawRRect(
        pipeRect,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.08)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1);

    // Flow arrows
    if (on) {
      for (int i = 0; i < 5; i++) {
        final pos = ((i / 5 + flowPhase) % 1.0);
        final x = cx - pipeW * 0.3 + pos * pipeW * 0.6;
        final lastp = _clamp(v / 100);
        final alpha = (lastp * 0.8 + 0.2);
        final arrowPath = Path()
          ..moveTo(x - 4, cy)
          ..lineTo(x + 4, cy - 4)
          ..lineTo(x + 4, cy + 4)
          ..close();
        canvas.drawPath(
            arrowPath, Paint()..color = color.withValues(alpha: alpha));
      }
    }

    // Vertical display section
    final meterW = size.width * 0.25;
    final meterH = size.height * 0.5;
    final meterRect = RRect.fromRectAndRadius(
        Rect.fromCenter(
            center: Offset(cx + pipeW * 0.25, cy),
            width: meterW,
            height: meterH),
        const Radius.circular(8));
    canvas.drawRRect(meterRect,
        Paint()..color = const Color(0xFF0F172A).withValues(alpha: 0.7));
    canvas.drawRRect(
        meterRect,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.1)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1);

    // Flow value
    _drawTextWithShadow(
        canvas, cx + pipeW * 0.25, cy - 6, v.toStringAsFixed(1), 16, color,
        weight: FontWeight.bold);
    _drawText(
        canvas, cx + pipeW * 0.25, cy + 12, widget.unit, 9, Colors.white60);

    // Label
    _drawText(canvas, 12, size.height - 10, widget.label, 9,
        colorFromHex(widget.textColor).withValues(alpha: 0.6),
        align: TextAlign.left);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) {
    if (oldDelegate is FlowMeterPainter && oldDelegate.flowPhase == flowPhase) {
      return false;
    }
    return true;
  }
}

// ============ BATTERY ============
class BatteryPainter extends CustomPainter {
  final ScadaWidget widget;
  BatteryPainter(this.widget);

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final v = widget.scaledValue;
    final pct =
        _clamp((v - widget.minValue) / (widget.maxValue - widget.minValue)) *
            100;
    final alarmColor =
        widget.isInAlarm ? colorFromHex(widget.alarm.alarmColor) : null;

    Color batColor;
    if (alarmColor != null) {
      batColor = alarmColor;
    } else if (pct > 60) {
      batColor = const Color(0xFF22C55E);
    } else if (pct > 30) {
      batColor = const Color(0xFFEAB308);
    } else {
      batColor = const Color(0xFFEF4444);
    }

    _drawBackground(canvas, size, widget);

    // Battery body
    final batW = size.width * 0.5;
    final batH = size.height * 0.45;
    final batRect = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx, cy), width: batW, height: batH),
        const Radius.circular(6));
    canvas.drawRRect(batRect, Paint()..color = const Color(0xFF1E293B));
    canvas.drawRRect(
        batRect,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.15)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2);

    // Battery terminal (top bump)
    final termRect = RRect.fromRectAndRadius(
        Rect.fromCenter(
            center: Offset(cx, cy - batH / 2 - 4),
            width: batW * 0.3,
            height: 8),
        const Radius.circular(3));
    canvas.drawRRect(termRect, Paint()..color = const Color(0xFF334155));
    canvas.drawRRect(
        termRect,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.1)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1);

    // Fill level
    final fillH = batH * (pct / 100) - 6;
    if (fillH > 2) {
      final fillRect = RRect.fromRectAndRadius(
          Rect.fromLTWH(
              cx - batW / 2 + 4, cy + batH / 2 - 4 - fillH, batW - 8, fillH),
          const Radius.circular(3));
      canvas.drawRRect(
          fillRect,
          Paint()
            ..shader = ui.Gradient.linear(
                Offset(cx, cy + batH / 2),
                Offset(cx, cy - batH / 2),
                [batColor.withValues(alpha: 0.7), batColor]));
    }

    // Percentage text
    _drawTextWithShadow(canvas, cx, cy, '${pct.round()}%', 22, Colors.white,
        weight: FontWeight.bold);
    _drawText(canvas, cx, size.height - 10, widget.label, 9,
        colorFromHex(widget.textColor).withValues(alpha: 0.6),
        align: TextAlign.center);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

// ============ MULTI-STATE LED ============
class MultiStateLedPainter extends CustomPainter {
  final ScadaWidget widget;
  final double blinkOpacity;
  MultiStateLedPainter(this.widget, {this.blinkOpacity = 1.0});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final r = math.min(size.width, size.height) * 0.25;

    final statesList = widget.states.values.toList();

    // اگر stateای وجود ندارد (states خالی) یک LED طوسی ساده رسم کن
    if (statesList.isEmpty) {
      _drawBackground(canvas, size, widget);
      canvas.drawCircle(Offset(cx, cy), r + 6,
          Paint()..color = const Color(0xFF475569).withValues(alpha: 0.3));
      canvas.drawCircle(Offset(cx, cy), r,
          Paint()..color = const Color(0xFF334155));
      canvas.drawCircle(
          Offset(cx, cy), r,
          Paint()
            ..color = const Color(0xFF64748B).withValues(alpha: 0.5)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5);
      _drawTextWithShadow(canvas, cx, cy + r + 16, 'No States', 10,
          const Color(0xFF64748B), weight: FontWeight.bold);
      _drawText(canvas, cx, size.height - 8, widget.label, 9,
          colorFromHex(widget.textColor).withValues(alpha: 0.6),
          align: TextAlign.center);
      return;
    }

    // پیدا کردن state فعال: اولویت با currentState (از tag binding)
    StateConfig? currentState;
    if (widget.currentState != null &&
        widget.states.containsKey(widget.currentState)) {
      currentState = widget.states[widget.currentState]!;
    } else {
      final stateIndex = (widget.scaledValue)
          .round()
          .clamp(0, statesList.length - 1);
      if (stateIndex >= 0 && stateIndex < statesList.length) {
        currentState = statesList[stateIndex];
      }
    }

    final label = currentState?.label ?? 'Unknown';
    final colorHex = currentState?.color ?? '#94A3B8';
    final color = colorFromHex(colorHex);

    // آیا این state باید چشمک بزند؟
    final shouldBlink = currentState?.blink == true;
    final effectiveOpacity = shouldBlink ? blinkOpacity : 1.0;

    _drawBackground(canvas, size, widget);

    // Outer glow (با اثر چشمک)
    canvas.drawCircle(
        Offset(cx, cy),
        r + 6,
        Paint()
          ..color = color.withValues(alpha: 0.2 * effectiveOpacity)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12));

    // Main circle (با اثر چشمک)
    final opacity = effectiveOpacity;
    canvas.drawCircle(
        Offset(cx, cy),
        r,
        Paint()
          ..shader = ui.Gradient.radial(
              Offset(cx - r * 0.2, cy - r * 0.2), r,
              [color.withValues(alpha: 0.9 * opacity), color.withValues(alpha: opacity)]));

    // Inner highlight
    canvas.drawCircle(Offset(cx - r * 0.15, cy - r * 0.15), r * 0.35,
        Paint()..color = Colors.white.withValues(alpha: 0.25 * opacity));

    // Border
    canvas.drawCircle(
        Offset(cx, cy),
        r,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.15 * opacity)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2);

    // State label (با اثر چشمک)
    _drawTextWithShadow(canvas, cx, cy + r + 16, label, 11,
        color.withValues(alpha: opacity), weight: FontWeight.bold);
    // Tag hint below state label
    if (currentState?.tagId != null && currentState!.tagId!.isNotEmpty) {
      _drawText(canvas, cx, cy + r + 27, '📡 ${currentState.tagId!.split('.').last}',
          6, Colors.white.withValues(alpha: 0.4 * opacity),
          align: TextAlign.center);
    }
    _drawText(canvas, cx, size.height - 8, widget.label, 9,
        colorFromHex(widget.textColor).withValues(alpha: 0.6),
        align: TextAlign.center);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

// ============ IMAGE STATE LED (چند حالته با تصویر) ============
class ImageStateLedPainter extends CustomPainter {
  final ScadaWidget widget;
  final double blinkOpacity;
  ImageStateLedPainter(this.widget, {this.blinkOpacity = 1.0});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final r = math.min(size.width, size.height) * 0.25;

    final statesList = widget.states.values.toList();

    // اگر stateای وجود ندارد (states خالی) یک LED طوسی ساده رسم کن
    if (statesList.isEmpty) {
      _drawBackground(canvas, size, widget);
      canvas.drawCircle(Offset(cx, cy), r + 6,
          Paint()..color = const Color(0xFF475569).withValues(alpha: 0.3));
      canvas.drawCircle(Offset(cx, cy), r,
          Paint()..color = const Color(0xFF334155));
      canvas.drawCircle(
          Offset(cx, cy), r,
          Paint()
            ..color = const Color(0xFF64748B).withValues(alpha: 0.5)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5);
      _drawTextWithShadow(canvas, cx, cy + r + 16, 'No States', 10,
          const Color(0xFF64748B), weight: FontWeight.bold);
      _drawText(canvas, cx, size.height - 8, widget.label, 9,
          colorFromHex(widget.textColor).withValues(alpha: 0.6),
          align: TextAlign.center);
      return;
    }

    // پیدا کردن state فعال: اولویت با currentState (از tag binding)
    StateConfig? currentState;
    if (widget.currentState != null &&
        widget.states.containsKey(widget.currentState)) {
      currentState = widget.states[widget.currentState]!;
    } else {
      final stateIndex = (widget.scaledValue)
          .round()
          .clamp(0, statesList.length - 1);
      if (stateIndex >= 0 && stateIndex < statesList.length) {
        currentState = statesList[stateIndex];
      }
    }

    final label = currentState?.label ?? 'Unknown';
    final colorHex = currentState?.color ?? '#94A3B8';
    final color = colorFromHex(colorHex);
    final hasImage = currentState?.imageUrl != null && currentState!.imageUrl.isNotEmpty;

    // آیا این state باید چشمک بزند؟
    final shouldBlink = currentState?.blink == true;
    final effectiveOpacity = shouldBlink ? blinkOpacity : 1.0;

    _drawBackground(canvas, size, widget);

    // Outer glow (با اثر چشمک)
    canvas.drawCircle(
        Offset(cx, cy),
        r + 6,
        Paint()
          ..color = color.withValues(alpha: 0.2 * effectiveOpacity)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12));

    // دایره رنگی: همیشه رسم شود (تصویر روی آن قرار می‌گیرد)
    // وقتی hasImage=true دایره با opacity کمتر رسم می‌شود تا تصویر دیده شود
    // وقتی hasImage=false یا تصویر لود نشد، دایره رنگی به عنوان fallback نمایش دارد
    final circleOpacity = hasImage ? 0.3 : 1.0;
    canvas.drawCircle(
        Offset(cx, cy),
        r,
        Paint()
          ..shader = ui.Gradient.radial(
              Offset(cx - r * 0.2, cy - r * 0.2), r,
              [color.withValues(alpha: 0.9 * effectiveOpacity * circleOpacity),
               color.withValues(alpha: effectiveOpacity * circleOpacity)]));

    // Inner highlight
    canvas.drawCircle(Offset(cx - r * 0.15, cy - r * 0.15), r * 0.35,
        Paint()..color = Colors.white.withValues(alpha: 0.25 * effectiveOpacity * circleOpacity));

    // Border ring (همیشه رسم شود)
    canvas.drawCircle(
        Offset(cx, cy),
        r,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.15 * effectiveOpacity)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2);

    // State label (بالاتر از تصویر)
    _drawTextWithShadow(canvas, cx, cy + r + 16, label, 11,
        color.withValues(alpha: effectiveOpacity), weight: FontWeight.bold);

    // Tag hint
    if (currentState?.tagId != null && currentState!.tagId!.isNotEmpty) {
      _drawText(canvas, cx, cy + r + 27, '📡 ${currentState.tagId!.split('.').last}',
          8, Colors.white.withValues(alpha: 0.6 * effectiveOpacity),
          align: TextAlign.center);
    }

    // Widget label در پایین
    _drawText(canvas, cx, size.height - 10, widget.label, 9,
        colorFromHex(widget.textColor).withValues(alpha: 0.6),
        align: TextAlign.center);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

// ============ CYLINDER (تانک عمودی) ============
class CylinderPainter extends CustomPainter {
  final ScadaWidget widget;
  CylinderPainter(this.widget);

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final v = widget.scaledValue;
    final pct =
        _clamp((v - widget.minValue) / (widget.maxValue - widget.minValue));

    final tankW = size.width * 0.5;
    final tankH = size.height * 0.55;
    const topY = 20.0;
    final botY = topY + tankH;

    final alarmColor =
        widget.isInAlarm ? colorFromHex(widget.alarm.alarmColor) : null;
    final color = alarmColor ?? colorFromHex(widget.primaryColor);

    _drawBackground(canvas, size, widget);

    // Body
    final bodyRect = Rect.fromLTWH(cx - tankW / 2, topY, tankW, tankH);
    canvas.drawRRect(RRect.fromRectAndRadius(bodyRect, const Radius.circular(0)),
        Paint()..color = const Color(0xFF1E293B));
    canvas.drawRRect(
        RRect.fromRectAndRadius(bodyRect, const Radius.circular(0)),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.08)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1);

    // Top ellipse
    canvas.drawOval(
        Rect.fromLTWH(cx - tankW / 2, topY - tankW * 0.15, tankW, tankW * 0.3),
        Paint()..color = const Color(0xFF334155));
    canvas.drawOval(
        Rect.fromLTWH(cx - tankW / 2, topY - tankW * 0.15, tankW, tankW * 0.3),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.15)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1);

    // Bottom ellipse
    canvas.drawOval(
        Rect.fromLTWH(cx - tankW / 2, botY - tankW * 0.15, tankW, tankW * 0.3),
        Paint()..color = const Color(0xFF0F172A));

    // Liquid fill
    final fillH = tankH * pct;
    if (fillH > 1) {
      final fillRect =
          Rect.fromLTWH(cx - tankW / 2 + 6, botY - fillH, tankW - 12, fillH);
      canvas.drawRect(
          fillRect,
          Paint()
            ..shader = ui.Gradient.linear(Offset(cx, botY), Offset(cx, topY),
                [color.withValues(alpha: 0.8), color.withValues(alpha: 0.4)]));
    }

    // Liquid surface (wave)
    if (fillH > 2) {
      final waveY = botY - fillH;
      final wavePath = Path();
      wavePath.moveTo(cx - tankW / 2 + 6, waveY);
      for (double x = cx - tankW / 2 + 6; x <= cx + tankW / 2 - 6; x += 4) {
        wavePath.lineTo(
            x,
            waveY +
                math.sin(x * 0.1 +
                        DateTime.now().millisecondsSinceEpoch * 0.001) *
                    2);
      }
      wavePath.lineTo(cx + tankW / 2 - 6, waveY);
      canvas.drawPath(
          wavePath,
          Paint()
            ..color = Colors.white.withValues(alpha: 0.15)
            ..strokeWidth = 1.5);
    }

    // Level lines
    for (final l in [0.0, 0.25, 0.5, 0.75, 1.0]) {
      final y = botY - tankH * l;
      canvas.drawLine(
          Offset(cx - tankW / 2 - 6, y),
          Offset(cx - tankW / 2 - 2, y),
          Paint()
            ..color = Colors.white.withValues(alpha: 0.3)
            ..strokeWidth = 1);
      _drawText(canvas, cx - tankW / 2 - 10, y, '${(l * 100).toInt()}', 7,
          Colors.white.withValues(alpha: 0.35),
          align: TextAlign.right);
    }

    // Label & value
    _drawTextWithShadow(canvas, cx, size.height - 12,
        '${v.toStringAsFixed(1)}${widget.unit}', 14, color,
        weight: FontWeight.bold);
    _drawText(canvas, cx, 10, widget.label, 9,
        colorFromHex(widget.textColor).withValues(alpha: 0.6),
        align: TextAlign.center);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

// ============ SILO / HOPPER ============
class SiloHopperPainter extends CustomPainter {
  final ScadaWidget widget;
  SiloHopperPainter(this.widget);

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final v = widget.scaledValue;
    final pct =
        _clamp((v - widget.minValue) / (widget.maxValue - widget.minValue));
    final alarmColor =
        widget.isInAlarm ? colorFromHex(widget.alarm.alarmColor) : null;
    final color = alarmColor ?? colorFromHex(widget.primaryColor);

    _drawBackground(canvas, size, widget);

    // Silo top (rectangle)
    final siloW = size.width * 0.55;
    final siloH = size.height * 0.4;
    const topY = 16.0;
    final bodyRect = Rect.fromLTWH(cx - siloW / 2, topY, siloW, siloH);
    canvas.drawRRect(RRect.fromRectAndRadius(bodyRect, const Radius.circular(4)),
        Paint()..color = const Color(0xFF1E293B));
    canvas.drawRRect(
        RRect.fromRectAndRadius(bodyRect, const Radius.circular(4)),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.08)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1);

    // Roof
    final roofPath = Path()
      ..moveTo(cx - siloW / 2 - 8, topY)
      ..lineTo(cx, topY - 20)
      ..lineTo(cx + siloW / 2 + 8, topY)
      ..close();
    canvas.drawPath(roofPath, Paint()..color = const Color(0xFF334155));
    canvas.drawPath(
        roofPath,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.1)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1);

    // Hopper cone (bottom)
    final coneH = size.height * 0.2;
    final conePath = Path()
      ..moveTo(cx - siloW / 2, topY + siloH)
      ..lineTo(cx, topY + siloH + coneH)
      ..lineTo(cx + siloW / 2, topY + siloH)
      ..close();
    canvas.drawPath(conePath, Paint()..color = const Color(0xFF1E293B));
    canvas.drawPath(
        conePath,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.06)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1);

    // Fill level
    final fillH = siloH * pct;
    if (fillH > 1) {
      final fillRect = RRect.fromRectAndRadius(
          Rect.fromLTWH(
              cx - siloW / 2 + 4, topY + siloH - fillH, siloW - 8, fillH),
          const Radius.circular(2));
      canvas.drawRRect(
          fillRect,
          Paint()
            ..shader = ui.Gradient.linear(
                Offset(cx, topY + siloH),
                Offset(cx, topY),
                [color.withValues(alpha: 0.7), color.withValues(alpha: 0.4)]));
    }

    // Fill % in cone
    if (pct > 0.3) {
      final coneFillPath = Path()
        ..moveTo(cx - siloW / 2 * pct, topY + siloH)
        ..lineTo(cx, topY + siloH + coneH * pct)
        ..lineTo(cx + siloW / 2 * pct, topY + siloH)
        ..close();
      canvas.drawPath(
          coneFillPath, Paint()..color = color.withValues(alpha: 0.5));
    }

    _drawTextWithShadow(canvas, cx, size.height - 10,
        '${v.toStringAsFixed(1)}${widget.unit}', 13, color,
        weight: FontWeight.bold);
    _drawText(canvas, cx, 8, widget.label, 9,
        colorFromHex(widget.textColor).withValues(alpha: 0.6),
        align: TextAlign.center);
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

// ============ HORIZONTAL THERMOMETER ============
class HorizontalThermometerPainter extends CustomPainter {
  final ScadaWidget widget;
  HorizontalThermometerPainter(this.widget);

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final v = widget.scaledValue;
    final pct =
        _clamp((v - widget.minValue) / (widget.maxValue - widget.minValue));

    final alarmColor =
        widget.isInAlarm ? colorFromHex(widget.alarm.alarmColor) : null;
    Color color;
    if (alarmColor != null) {
      color = alarmColor;
    } else if (pct < 0.4) {
      color = const Color(0xFF3B82F6);
    } else if (pct < 0.7) {
      color = const Color(0xFF22C55E);
    } else if (pct < 0.85) {
      color = const Color(0xFFEAB308);
    } else {
      color = const Color(0xFFEF4444);
    }

    _drawBackground(canvas, size, widget);

    // Bulb (circle on left)
    final bulbR = size.height * 0.22;
    canvas.drawCircle(
        Offset(20 + bulbR, cy),
        bulbR,
        Paint()
          ..shader = ui.Gradient.radial(
              Offset(20 + bulbR - bulbR * 0.2, cy - bulbR * 0.2),
              bulbR,
              [color.withValues(alpha: 0.8), color]));
    canvas.drawCircle(
        Offset(20 + bulbR, cy),
        bulbR,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.15)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5);

    // Inner highlight
    canvas.drawCircle(Offset(20 + bulbR - bulbR * 0.15, cy - bulbR * 0.15),
        bulbR * 0.3, Paint()..color = Colors.white.withValues(alpha: 0.2));

    // Tube (horizontal bar)
    final tubeX = 20 + bulbR * 2 + 4;
    final tubeW = size.width - tubeX - 30;
    final tubeH = size.height * 0.1;
    final tubeY = cy - tubeH / 2;

    final tubeRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(tubeX, tubeY, tubeW, tubeH), Radius.circular(tubeH / 2));
    canvas.drawRRect(tubeRect, Paint()..color = const Color(0xFF1A2535));
    canvas.drawRRect(
        tubeRect,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.1)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1);

    // Fill
    final fillW = tubeW * pct;
    if (fillW > 1) {
      final fillRect = RRect.fromRectAndRadius(
          Rect.fromLTWH(tubeX, tubeY, fillW, tubeH),
          Radius.circular(tubeH / 2));
      canvas.drawRRect(
          fillRect,
          Paint()
            ..shader = ui.Gradient.linear(
                Offset(tubeX, cy),
                Offset(tubeX + tubeW, cy),
                [color.withValues(alpha: 0.6), color]));
    }

    // Scale marks
    for (final l in [0.0, 0.25, 0.5, 0.75, 1.0]) {
      final mx = tubeX + tubeW * l;
      canvas.drawLine(
          Offset(mx, tubeY + tubeH + 2),
          Offset(mx, tubeY + tubeH + 6),
          Paint()
            ..color = Colors.white.withValues(alpha: 0.3)
            ..strokeWidth = 1);
      _drawText(
          canvas,
          mx,
          tubeY + tubeH + 10,
          (l * (widget.maxValue - widget.minValue) + widget.minValue).toStringAsFixed(0),
          7,
          Colors.white.withValues(alpha: 0.35),
          align: TextAlign.center);
    }

    // Value
    _drawTextWithShadow(canvas, cx, cy - tubeH / 2 - 8,
        '${v.toStringAsFixed(1)}°${widget.unit}', 14, color,
        weight: FontWeight.bold);
    _drawText(canvas, 20, 12, widget.label, 9,
        colorFromHex(widget.textColor).withValues(alpha: 0.6),
        align: TextAlign.left);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
