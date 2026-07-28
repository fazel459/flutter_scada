import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../models/widget_model.dart';
import '../utils/constants.dart';

// double _degToRad(double deg) => deg * math.pi / 180;

// =================== HELPER FUNCTIONS ===================
// double _clamp(double v) => v.clamp(0.0, 1.0);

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

