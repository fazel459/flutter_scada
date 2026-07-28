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
      canvas.drawCircle(
          Offset(cx, cy), r, Paint()..color = const Color(0xFF334155));
      canvas.drawCircle(
          Offset(cx, cy),
          r,
          Paint()
            ..color = const Color(0xFF64748B).withValues(alpha: 0.5)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5);
      _drawTextWithShadow(
          canvas, cx, cy + r + 16, 'No States', 10, const Color(0xFF64748B),
          weight: FontWeight.bold);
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
      final stateIndex =
          (widget.scaledValue).round().clamp(0, statesList.length - 1);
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
          ..shader = ui.Gradient.radial(Offset(cx - r * 0.2, cy - r * 0.2), r, [
            color.withValues(alpha: 0.9 * opacity),
            color.withValues(alpha: opacity)
          ]));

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
    _drawTextWithShadow(
        canvas, cx, cy + r + 16, label, 11, color.withValues(alpha: opacity),
        weight: FontWeight.bold);
    // Tag hint below state label
    if (currentState?.tagId != null && currentState!.tagId!.isNotEmpty) {
      _drawText(
          canvas,
          cx,
          cy + r + 27,
          '📡 ${currentState.tagId!.split('.').last}',
          6,
          Colors.white.withValues(alpha: 0.4 * opacity),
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
      canvas.drawCircle(
          Offset(cx, cy), r, Paint()..color = const Color(0xFF334155));
      canvas.drawCircle(
          Offset(cx, cy),
          r,
          Paint()
            ..color = const Color(0xFF64748B).withValues(alpha: 0.5)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5);
      _drawTextWithShadow(
          canvas, cx, cy + r + 16, 'No States', 10, const Color(0xFF64748B),
          weight: FontWeight.bold);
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
      final stateIndex =
          (widget.scaledValue).round().clamp(0, statesList.length - 1);
      if (stateIndex >= 0 && stateIndex < statesList.length) {
        currentState = statesList[stateIndex];
      }
    }

    final label = currentState?.label ?? 'Unknown';
    final colorHex = currentState?.color ?? '#94A3B8';
    final color = colorFromHex(colorHex);
    final hasImage =
        currentState?.imageUrl != null && currentState!.imageUrl.isNotEmpty;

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
          ..shader = ui.Gradient.radial(Offset(cx - r * 0.2, cy - r * 0.2), r, [
            color.withValues(alpha: 0.9 * effectiveOpacity * circleOpacity),
            color.withValues(alpha: effectiveOpacity * circleOpacity)
          ]));

    // Inner highlight
    canvas.drawCircle(
        Offset(cx - r * 0.15, cy - r * 0.15),
        r * 0.35,
        Paint()
          ..color = Colors.white
              .withValues(alpha: 0.25 * effectiveOpacity * circleOpacity));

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
        color.withValues(alpha: effectiveOpacity),
        weight: FontWeight.bold);

    // Tag hint
    if (currentState?.tagId != null && currentState!.tagId!.isNotEmpty) {
      _drawText(
          canvas,
          cx,
          cy + r + 27,
          '📡 ${currentState.tagId!.split('.').last}',
          8,
          Colors.white.withValues(alpha: 0.6 * effectiveOpacity),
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

