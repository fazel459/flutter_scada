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
    canvas.drawRRect(
        RRect.fromRectAndRadius(bodyRect, const Radius.circular(0)),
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
    canvas.drawRRect(
        RRect.fromRectAndRadius(bodyRect, const Radius.circular(4)),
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

