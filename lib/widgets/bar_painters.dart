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
          Rect.fromLTWH(bx + 3, segY, barW - 6, segH),
          const Radius.circular(3));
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
        canvas.drawRRect(segRect, Paint()..color = const Color(0xFF1E293B));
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
          Rect.fromLTWH(segX, by + 3, segW, barH - 6),
          const Radius.circular(3));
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
        canvas.drawRRect(segRect, Paint()..color = const Color(0xFF1E293B));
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

    const int segCount = 10; // ← 10 سگمنت دقيقاً مثل SingleSegmentBar
    const double barGap = 6.0;
    final int barCount = items.length.clamp(1, 8);
    final double totalBarGap = barGap * (barCount - 1);

    final double trackW = size.width - 32;
    final double trackH = size.height - 32;

    // محاسبه ابعاد هر نوار بر اساس جهت
    final double barW = isVertical ? (trackW - totalBarGap) / barCount : trackW;
    final double barH = isVertical ? trackH : (trackH - totalBarGap) / barCount;

    if (barW < 6 || barH < 20) return;

    for (int i = 0; i < barCount; i++) {
      final item = items[i];
      final double val = (item['value'] as num?)?.toDouble() ?? widget.value;
      final double pct =
          _clamp((val - widget.zero) / (widget.span > 0 ? widget.span : 100));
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
          final double segY =
              by + 2 + (barH - 4) - (s + 1) * segSize - s * segGap;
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
            canvas.drawRRect(segRect, Paint()..color = const Color(0xFF1E293B));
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
                      Rect.fromLTWH(segX + 1, segY + 2, segSize * 0.3,
                          (barH - 8).clamp(2.0, barH - 8)),
                      const Radius.circular(1.5)),
                  Paint()..color = Colors.white.withValues(alpha: 0.15));
            }
          } else {
            canvas.drawRRect(segRect, Paint()..color = const Color(0xFF1E293B));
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
          canvas.drawRRect(
              pillRect, Paint()..color = Colors.black.withValues(alpha: 0.45));
          canvas.drawRRect(
              pillRect,
              Paint()
                ..color = Colors.white.withValues(alpha: 0.06)
                ..style = PaintingStyle.stroke
                ..strokeWidth = 0.5);
          _drawTextWithShadow(canvas, bx + barW / 2, by + barH / 2 + 2,
              displayVal.toStringAsFixed(1), textSize, Colors.white,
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
          _drawTextWithShadow(
              canvas,
              bx + barW / 2,
              by + barH / 2 + 2,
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
        ? (useFixedThickness
            ? widget.barThickness
            : math.max(10.0, (size.width - 20) * 0.25))
        : size.width - 60;
    final barH = isVertical
        ? size.height - 50
        : (useFixedThickness
            ? widget.barThickness
            : math.max(10.0, size.height * 0.25));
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
      final pct =
          _clamp((val - widget.zero) / (widget.span > 0 ? widget.span : 100));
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
              ..shader =
                  ui.Gradient.linear(Offset(20, y), Offset(20 + barW, y), [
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
        final pillH =
            ((textSize + 6).clamp(12.0, math.max(12.0, barH - 2)) as double);
        final pillW =
            ((barW * 0.25).clamp(20.0, math.max(20.0, barW * 0.35)) as double);
        final pillRect = RRect.fromRectAndRadius(
            Rect.fromCenter(
                center: Offset(20 + barW * 0.6, y + barH / 2),
                width: pillW,
                height: pillH),
            Radius.circular(pillH / 3));
        canvas.drawRRect(
            pillRect, Paint()..color = Colors.black.withValues(alpha: 0.5));
        canvas.drawRRect(
            pillRect,
            Paint()
              ..color = Colors.white.withValues(alpha: 0.08)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 0.5);
        _drawTextWithShadow(canvas, 20 + barW * 0.6, y + barH / 2 + 1,
            itemVal.toStringAsFixed(1), textSize, Colors.white,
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

/// ============ VERTICAL BAR WITH SCALE & DISPLAY PAINTER ============
class VerticalBarDisplayPainter extends CustomPainter {
  final ScadaWidget widget;
  final double blinkOpacity;
  VerticalBarDisplayPainter(this.widget, {this.blinkOpacity = 1.0});

  @override
  void paint(Canvas canvas, Size size) {
    _drawBackground(canvas, size, widget);

    final v = widget.scaledValue;
    final pct = _clamp((v - widget.minValue) / (widget.maxValue - widget.minValue));
    final alarmColor =
        widget.isInAlarm ? colorFromHex(widget.alarm.alarmColor) : null;
    final primary = colorFromHex(widget.primaryColor);
    final color = alarmColor ?? primary;

    const scaleW = 24.0;
    final barX = scaleW + 6.0;
    final barW = size.width - barX - 8.0;
    final barTop = 36.0;
    final barH = size.height - barTop - 12.0;
    final cx = barX + barW / 2;

    // --- Digital Display at top ---
    final displayW = barW.clamp(50.0, 100.0);
    final displayH = 22.0;
    final displayBg = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(cx, barTop - displayH / 2 - 2), width: displayW, height: displayH),
      const Radius.circular(5),
    );
    canvas.drawRRect(displayBg, Paint()..color = const Color(0xFF1F2937).withValues(alpha: 0.85));
    canvas.drawRRect(displayBg, Paint()..color = const Color(0xFF4B5563)..style = PaintingStyle.stroke..strokeWidth = 1);

    final displayText = '${v.toStringAsFixed(0)} ${widget.unit}';
    _drawTextWithShadow(canvas, cx, barTop - displayH / 2 - 2, displayText, 11, Colors.white, weight: FontWeight.bold);

    // --- Scale on the left side ---
    final scaleX = 2.0;
    final scaleTop = barTop;
    final scaleBottom = barTop + barH;

    canvas.drawLine(
      Offset(scaleX + 8, scaleTop),
      Offset(scaleX + 8, scaleBottom),
      Paint()..color = const Color(0xFF6B7280)..strokeWidth = 1,
    );

    for (var i = 0; i <= 10; i++) {
      final ratio = i / 10.0;
      final tickY = scaleBottom - (scaleBottom - scaleTop) * ratio;
      final isMajor = i % 2 == 0;
      final tickLen = isMajor ? 6.0 : 3.0;

      canvas.drawLine(
        Offset(scaleX + 8 - tickLen, tickY),
        Offset(scaleX + 8, tickY),
        Paint()..color = const Color(0xFF9CA3AF)..strokeWidth = isMajor ? 1.2 : 0.8,
      );

      if (isMajor) {
        final labelVal = widget.minValue + (widget.maxValue - widget.minValue) * ratio;
        _drawText(canvas, scaleX + 14, tickY, labelVal.toStringAsFixed(0),
            7, const Color(0xFF9CA3AF), align: TextAlign.left);
      }
    }

    // --- Bar body ---
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(barX, barTop, barW, barH),
        const Radius.circular(4),
      ),
      Paint()..shader = ui.Gradient.linear(
        Offset(barX, barTop), Offset(barX + barW, barTop),
        [const Color(0xFF4B5563), const Color(0xFF374151), const Color(0xFF4B5563)],
        [0.0, 0.5, 1.0],
      ),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(barX, barTop, barW, barH),
        const Radius.circular(4),
      ),
      Paint()..color = const Color(0xFF6B7280)..style = PaintingStyle.stroke..strokeWidth = 1.5,
    );

    // --- Fill ---
    final fillH = (barH - 4) * pct;
    if (fillH > 0) {
      final fillRect = Rect.fromLTWH(barX + 2, barTop + barH - 2 - fillH, barW - 4, fillH);

      // Glow
      canvas.drawRRect(
        RRect.fromRectAndRadius(fillRect.inflate(3), const Radius.circular(5)),
        Paint()..color = color.withValues(alpha: 0.25)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );

      canvas.drawRRect(
        RRect.fromRectAndRadius(fillRect, const Radius.circular(3)),
        Paint()
          ..shader = ui.Gradient.linear(
            Offset(barX, barTop), Offset(barX + barW, barTop),
            [color.withValues(alpha: 0.6), color, color.withValues(alpha: 0.4)],
            [0.0, 0.5, 1.0],
          ),
      );

      // Surface line
      canvas.drawLine(
        Offset(barX + 4, barTop + barH - 2 - fillH),
        Offset(barX + barW - 4, barTop + barH - 2 - fillH),
        Paint()..color = Colors.white.withValues(alpha: 0.3)..strokeWidth = 2..strokeCap = StrokeCap.round,
      );
    }

    // Label
    _drawText(canvas, cx, size.height - 6, widget.label, 8,
        colorFromHex(widget.textColor).withValues(alpha: 0.7), align: TextAlign.center);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}


