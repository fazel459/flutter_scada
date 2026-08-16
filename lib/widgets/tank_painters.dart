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

/// ============ HORIZONTAL TANK WITH SCALE & DISPLAY PAINTER ============
/// یک قاب فلزی مستطیلی با گوشه‌های گرد:
/// - سمت راست: میله عمودی با مقیاس (VerticalBar)
/// - وسط: نمایشگر دیجیتال
/// - بدنه تانک فقط قاب هست، پر شدن توسط میله داخلی انجام می‌شود
class HorizontalTankDisplayPainter extends CustomPainter {
  final ScadaWidget widget;
  final double blinkOpacity;
  HorizontalTankDisplayPainter(this.widget, {this.blinkOpacity = 1.0});

  @override
  void paint(Canvas canvas, Size size) {
    _drawBackground(canvas, size, widget);

    final v = widget.scaledValue;
    final pct = _clamp((v - widget.minValue) / (widget.maxValue - widget.minValue));
    final alarmColor = _getAlarmColor();
    final primary = colorFromHex(widget.primaryColor);
    final color = alarmColor ?? primary;

    // Layout
    const barSlotW = 36.0;
    const pad = 8.0;
    final barX = size.width - barSlotW - pad;
    final barY = pad + 4.0;
    final barW = barSlotW - 4.0;
    final barH = size.height - pad * 2 - 8.0;

    final tankX = pad;
    final tankY = pad + 4.0;
    final tankW = size.width - pad * 2;
    final tankH = size.height - pad * 2 - 8.0;
    final cornerR = 10.0;

    // --- Metallic tank body (frame only) ---
    final tankRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(tankX, tankY, tankW, tankH),
      Radius.circular(cornerR),
    );

    // Tank fill (dark interior)
    canvas.drawRRect(tankRect, Paint()..color = const Color(0xFF1A2535));

    // Tank metallic gradient overlay
    canvas.drawRRect(
      tankRect,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(tankX, tankY), Offset(tankX, tankY + tankH),
          [const Color(0xFFD1D5DB).withValues(alpha: 0.15), Colors.transparent, const Color(0xFFD1D5DB).withValues(alpha: 0.1)],
          [0.0, 0.5, 1.0],
        ),
    );

    // Tank border
    canvas.drawRRect(
      tankRect,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(tankX, tankY), Offset(tankX, tankY + tankH),
          [const Color(0xFF9CA3AF), const Color(0xFF6B7280), const Color(0xFF9CA3AF)],
          [0.0, 0.5, 1.0],
        )
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    // --- Vertical bar inside the tank (right side) ---
    // Bar background
    final barBg = RRect.fromRectAndRadius(
      Rect.fromLTWH(barX, barY, barW, barH),
      const Radius.circular(4),
    );
    canvas.drawRRect(barBg, Paint()..color = const Color(0xFF0F172A));

    // Fill
    final fillH = (barH - 4) * pct;
    if (fillH > 0) {
      final fillRect = Rect.fromLTWH(barX + 2, barY + barH - 2 - fillH, barW - 4, fillH);

      canvas.drawRRect(
        RRect.fromRectAndRadius(fillRect.inflate(2), const Radius.circular(5)),
        Paint()..color = color.withValues(alpha: 0.2)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
      );

      canvas.drawRRect(
        RRect.fromRectAndRadius(fillRect, const Radius.circular(3)),
        Paint()
          ..shader = ui.Gradient.linear(
            Offset(barX, barY), Offset(barX + barW, barY),
            [color.withValues(alpha: 0.6), color, color.withValues(alpha: 0.4)],
            [0.0, 0.5, 1.0],
          ),
      );
    }

    // Bar border
    canvas.drawRRect(barBg, Paint()..color = const Color(0xFF4B5563)..style = PaintingStyle.stroke..strokeWidth = 1);

    // Scale on the left of bar
    final scaleLeft = barX - 2;
    for (var i = 0; i <= 10; i++) {
      final ratio = i / 10.0;
      final tickY = barY + barH - (barH * ratio);
      final isMajor = i % 2 == 0;
      final tickLen = isMajor ? 6.0 : 3.0;

      canvas.drawLine(
        Offset(scaleLeft - tickLen, tickY),
        Offset(scaleLeft, tickY),
        Paint()..color = const Color(0xFF6B7280)..strokeWidth = isMajor ? 1.0 : 0.6,
      );

      if (isMajor) {
        final labelVal = widget.minValue + (widget.maxValue - widget.minValue) * ratio;
        _drawText(canvas, scaleLeft - tickLen - 2, tickY, labelVal.toStringAsFixed(0),
            6, const Color(0xFF6B7280), align: TextAlign.right);
      }
    }

    // --- Digital Display in center ---
    final displayAreaW = barX - pad - 8;
    final cx = tankX + displayAreaW / 2 + 4;
    final cy = tankY + tankH / 2;

    final displayW = (displayAreaW * 0.65).clamp(50.0, 110.0);
    final displayH = (tankH * 0.45).clamp(22.0, 38.0);
    final displayBg = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(cx, cy), width: displayW, height: displayH),
      const Radius.circular(6),
    );
    canvas.drawRRect(displayBg, Paint()..color = const Color(0xFF111827).withValues(alpha: 0.9));
    canvas.drawRRect(displayBg, Paint()..color = const Color(0xFF374151)..style = PaintingStyle.stroke..strokeWidth = 1);

    final displayText = '${v.toStringAsFixed(0)} ${widget.unit}';
    _drawTextWithShadow(canvas, cx, cy - 1, displayText, 12, Colors.white, weight: FontWeight.bold);

    _drawText(canvas, cx, cy + 14, widget.label, 7,
        colorFromHex(widget.textColor).withValues(alpha: 0.6), align: TextAlign.center);
  }

  Color? _getAlarmColor() {
    if (!widget.alarm.enabled) return null;
    if (widget.isInAlarm) return colorFromHex(widget.alarm.alarmColor);
    return null;
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

/// ============ VERTICAL TANK WITH SCALE & DISPLAY PAINTER ============
/// قاب فلزی عمودی با گوشه‌های گرد:
/// - سمت راست: میله عمودی با مقیاس
/// - وسط: نمایشگر دیجیتال
class VerticalTankDisplayPainter extends CustomPainter {
  final ScadaWidget widget;
  final double blinkOpacity;
  VerticalTankDisplayPainter(this.widget, {this.blinkOpacity = 1.0});

  @override
  void paint(Canvas canvas, Size size) {
    _drawBackground(canvas, size, widget);

    final v = widget.scaledValue;
    final pct = _clamp((v - widget.minValue) / (widget.maxValue - widget.minValue));
    final alarmColor = _getAlarmColor();
    final primary = colorFromHex(widget.primaryColor);
    final color = alarmColor ?? primary;

    const barSlotW = 30.0;
    const pad = 6.0;
    final tankX = pad;
    final tankY = pad + 4.0;
    final tankW = size.width - pad * 2;
    final tankH = size.height - pad * 2 - 8.0;
    final cornerR = 10.0;

    final barX = tankX + tankW - barSlotW - 4;
    final barY = tankY + 8;
    final barW = barSlotW - 6;
    final barH = tankH - 16;

    // --- Tank body (vertical frame) ---
    final tankRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(tankX, tankY, tankW, tankH),
      Radius.circular(cornerR),
    );

    canvas.drawRRect(tankRect, Paint()..color = const Color(0xFF1A2535));

    canvas.drawRRect(
      tankRect,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(tankX, tankY), Offset(tankX + tankW, tankY),
          [const Color(0xFFD1D5DB).withValues(alpha: 0.15), Colors.transparent, const Color(0xFFD1D5DB).withValues(alpha: 0.1)],
          [0.0, 0.5, 1.0],
        ),
    );

    canvas.drawRRect(
      tankRect,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(tankX, tankY), Offset(tankX + tankW, tankY),
          [const Color(0xFF9CA3AF), const Color(0xFF6B7280), const Color(0xFF9CA3AF)],
          [0.0, 0.5, 1.0],
        )
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    // --- Vertical bar inside (right side) ---
    final barBg = RRect.fromRectAndRadius(
      Rect.fromLTWH(barX, barY, barW, barH),
      const Radius.circular(4),
    );
    canvas.drawRRect(barBg, Paint()..color = const Color(0xFF0F172A));

    final fillH = (barH - 4) * pct;
    if (fillH > 0) {
      final fillRect = Rect.fromLTWH(barX + 2, barY + barH - 2 - fillH, barW - 4, fillH);

      canvas.drawRRect(
        RRect.fromRectAndRadius(fillRect.inflate(2), const Radius.circular(5)),
        Paint()..color = color.withValues(alpha: 0.2)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
      );

      canvas.drawRRect(
        RRect.fromRectAndRadius(fillRect, const Radius.circular(3)),
        Paint()
          ..shader = ui.Gradient.linear(
            Offset(barX, barY), Offset(barX + barW, barY),
            [color.withValues(alpha: 0.6), color, color.withValues(alpha: 0.4)],
            [0.0, 0.5, 1.0],
          ),
      );
    }

    canvas.drawRRect(barBg, Paint()..color = const Color(0xFF4B5563)..style = PaintingStyle.stroke..strokeWidth = 1);

    // Scale on left of bar
    final scaleLeft = barX - 2;
    for (var i = 0; i <= 10; i++) {
      final ratio = i / 10.0;
      final tickY = barY + barH - (barH * ratio);
      final isMajor = i % 2 == 0;
      final tickLen = isMajor ? 5.0 : 3.0;

      canvas.drawLine(
        Offset(scaleLeft - tickLen, tickY),
        Offset(scaleLeft, tickY),
        Paint()..color = const Color(0xFF6B7280)..strokeWidth = isMajor ? 1.0 : 0.6,
      );

      if (isMajor) {
        final labelVal = widget.minValue + (widget.maxValue - widget.minValue) * ratio;
        _drawText(canvas, scaleLeft - tickLen - 2, tickY, labelVal.toStringAsFixed(0),
            6, const Color(0xFF6B7280), align: TextAlign.right);
      }
    }

    // --- Digital Display in center ---
    final displayAreaW = barX - tankX - 8;
    final cx = tankX + displayAreaW / 2 + 4;
    final cy = tankY + tankH / 2;

    final displayW = (displayAreaW * 0.7).clamp(40.0, 90.0);
    final displayH = (tankH * 0.35).clamp(20.0, 36.0);
    final displayBg = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(cx, cy), width: displayW, height: displayH),
      const Radius.circular(6),
    );
    canvas.drawRRect(displayBg, Paint()..color = const Color(0xFF111827).withValues(alpha: 0.9));
    canvas.drawRRect(displayBg, Paint()..color = const Color(0xFF374151)..style = PaintingStyle.stroke..strokeWidth = 1);

    final displayText = '${v.toStringAsFixed(0)} ${widget.unit}';
    _drawTextWithShadow(canvas, cx, cy - 1, displayText, 11, Colors.white, weight: FontWeight.bold);

    _drawText(canvas, cx, cy + 14, widget.label, 7,
        colorFromHex(widget.textColor).withValues(alpha: 0.6), align: TextAlign.center);
  }

  Color? _getAlarmColor() {
    if (!widget.alarm.enabled) return null;
    if (widget.isInAlarm) return colorFromHex(widget.alarm.alarmColor);
    return null;
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}


