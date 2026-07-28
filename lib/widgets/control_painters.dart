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

// void _drawTextWithShadow(Canvas canvas, double x, double y, String text,
//     double fontSize, Color color,
//     {FontWeight weight = FontWeight.normal, bool alignLeft = false}) {
//   // Shadow
//   final shadowPainter = TextPainter(
//     text: TextSpan(
//       text: text,
//       style: TextStyle(
//         fontSize: fontSize,
//         fontWeight: weight,
//         color: Colors.black.withValues(alpha: 0.5),
//       ),
//     ),
//     textDirection: TextDirection.ltr,
//   );
//   shadowPainter.layout();
//   final dx = alignLeft ? x : x - shadowPainter.width / 2;
//   shadowPainter.paint(canvas, Offset(dx + 1, y - shadowPainter.height / 2 + 1));

//   // Main text
//   final textPainter = TextPainter(
//     text: TextSpan(
//       text: text,
//       style: TextStyle(
//         fontSize: fontSize,
//         fontWeight: weight,
//         color: color,
//       ),
//     ),
//     textDirection: TextDirection.ltr,
//   );
//   textPainter.layout();
//   textPainter.paint(canvas, Offset(dx, y - textPainter.height / 2));
// }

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

