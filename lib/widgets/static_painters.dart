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

/// ============ PIPE FLANGED PAINTER ============
class PipeFlangedPainter extends CustomPainter {
  final ScadaWidget widget;
  PipeFlangedPainter(this.widget);

  @override
  void paint(Canvas canvas, Size size) {
    _drawBackground(canvas, size, widget);

    final color = colorFromHex(widget.pipeFlangedColor);
    final pipeW = widget.pipeFlangedWidth;
    final flangeScale = widget.pipeFlangedFlangeSize;
    final boltCount = widget.pipeFlangedBoltCount;
    final fw = (pipeW * flangeScale).clamp(8.0, 30.0);
    final ft = (fw * 0.3).clamp(3.0, 8.0);
    final subtype = widget.pipeFlangedSubtype;

    switch (subtype) {
      case 'straight':
        _drawStraightH(canvas, size, color, pipeW, fw, ft, boltCount);
        break;
      case 'straight_v':
        _drawStraightV(canvas, size, color, pipeW, fw, ft, boltCount);
        break;
      case 'elbow_90_ur':
        _drawElbow90(canvas, size, color, pipeW, fw, ft, boltCount, fromBottom: true, toRight: true);
        break;
      case 'elbow_90_dl':
        _drawElbow90(canvas, size, color, pipeW, fw, ft, boltCount, fromBottom: false, toRight: false);
        break;
      case 'elbow_90_ul':
        _drawElbow90(canvas, size, color, pipeW, fw, ft, boltCount, fromBottom: false, toRight: true);
        break;
      case 'elbow_90_dr':
        _drawElbow90(canvas, size, color, pipeW, fw, ft, boltCount, fromBottom: true, toRight: false);
        break;
      case 'tee_h':
        _drawTeeH(canvas, size, color, pipeW, fw, ft, boltCount);
        break;
      case 'tee_l':
        _drawTeeL(canvas, size, color, pipeW, fw, ft, boltCount);
        break;
      case 'tee_r':
        _drawTeeR(canvas, size, color, pipeW, fw, ft, boltCount);
        break;
      case 'cross':
        _drawCross(canvas, size, color, pipeW, fw, ft, boltCount);
        break;
      case 'reducing_tee':
        _drawReducingTee(canvas, size, color, pipeW, fw, ft, boltCount);
        break;
    }
  }

  void _drawStraightH(Canvas canvas, Size size, Color color, double pw, double fw, double ft, int bolts) {
    final cy = size.height / 2;
    final pipeTop = cy - pw / 2;
    _drawPipeSegment(canvas, ft, pipeTop, size.width - ft * 2, pw, color, horizontal: true);
    _drawFlange(canvas, 0, pipeTop - (fw - pw) / 2, ft, fw, color, vertical: true, bolts: bolts);
    _drawFlange(canvas, size.width - ft, pipeTop - (fw - pw) / 2, ft, fw, color, vertical: true, bolts: bolts);
  }

  void _drawStraightV(Canvas canvas, Size size, Color color, double pw, double fw, double ft, int bolts) {
    final cx = size.width / 2;
    final pipeLeft = cx - pw / 2;
    _drawPipeSegment(canvas, pipeLeft, ft, pw, size.height - ft * 2, color, horizontal: false);
    _drawFlange(canvas, pipeLeft - (fw - pw) / 2, 0, fw, ft, color, vertical: false, bolts: bolts);
    _drawFlange(canvas, pipeLeft - (fw - pw) / 2, size.height - ft, fw, ft, color, vertical: false, bolts: bolts);
  }

  void _drawElbow90(Canvas canvas, Size size, Color color, double pw, double fw, double ft, int bolts,
      {required bool fromBottom, required bool toRight}) {
    final w = size.width;
    final h = size.height;
    final jx = toRight ? ft : w - ft - pw;
    final jy = fromBottom ? h - ft - pw : ft;

    // Junction
    canvas.drawRect(Rect.fromLTWH(jx, jy, pw, pw), Paint()..color = _pipeBody(color));
    canvas.drawRect(Rect.fromLTWH(jx, jy, pw, pw), Paint()..color = _pipeBorder(color)..style = PaintingStyle.stroke..strokeWidth = 1);

    // Horizontal arm
    if (toRight) {
      _drawPipeSegment(canvas, jx + pw, jy, w - ft - jx - pw, pw, color, horizontal: true);
      _drawFlange(canvas, w - ft, jy - (fw - pw) / 2, ft, fw, color, vertical: true, bolts: bolts);
    } else {
      _drawPipeSegment(canvas, ft, jy, jx - ft, pw, color, horizontal: true);
      _drawFlange(canvas, 0, jy - (fw - pw) / 2, ft, fw, color, vertical: true, bolts: bolts);
    }

    // Vertical arm
    if (fromBottom) {
      _drawPipeSegment(canvas, jx, ft, pw, jy - ft, color, horizontal: false);
      _drawFlange(canvas, jx - (fw - pw) / 2, 0, fw, ft, color, vertical: false, bolts: bolts);
    } else {
      _drawPipeSegment(canvas, jx, jy + pw, pw, h - ft - jy - pw, color, horizontal: false);
      _drawFlange(canvas, jx - (fw - pw) / 2, h - ft, fw, ft, color, vertical: false, bolts: bolts);
    }
  }

  void _drawTeeH(Canvas canvas, Size size, Color color, double pw, double fw, double ft, int bolts) {
    final cy = size.height / 2;
    final branchX = size.width / 2 - pw / 2;
    final pipeTop = cy - pw / 2;

    // Main horizontal pipe
    _drawPipeSegment(canvas, ft, pipeTop, size.width - ft * 2, pw, color, horizontal: true);
    // Branch up
    _drawPipeSegment(canvas, branchX, ft, pw, cy + pw / 2 - ft, color, horizontal: false);
    // Junction
    canvas.drawRect(Rect.fromLTWH(branchX, pipeTop, pw, pw), Paint()..color = _pipeBody(color));

    // Flanges
    _drawFlange(canvas, 0, pipeTop - (fw - pw) / 2, ft, fw, color, vertical: true, bolts: bolts);
    _drawFlange(canvas, size.width - ft, pipeTop - (fw - pw) / 2, ft, fw, color, vertical: true, bolts: bolts);
    _drawFlange(canvas, branchX - (fw - pw) / 2, 0, fw, ft, color, vertical: false, bolts: bolts);
  }

  void _drawTeeL(Canvas canvas, Size size, Color color, double pw, double fw, double ft, int bolts) {
    final cx = size.width / 2;
    final branchY = size.height / 2 - pw / 2;
    final pipeLeft = cx - pw / 2;

    _drawPipeSegment(canvas, pipeLeft, ft, pw, size.height - ft * 2, color, horizontal: false);
    _drawPipeSegment(canvas, ft, branchY, cx + pw / 2 - ft, pw, color, horizontal: true);
    canvas.drawRect(Rect.fromLTWH(pipeLeft, branchY, pw, pw), Paint()..color = _pipeBody(color));

    _drawFlange(canvas, pipeLeft - (fw - pw) / 2, 0, fw, ft, color, vertical: false, bolts: bolts);
    _drawFlange(canvas, pipeLeft - (fw - pw) / 2, size.height - ft, fw, ft, color, vertical: false, bolts: bolts);
    _drawFlange(canvas, 0, branchY - (fw - pw) / 2, ft, fw, color, vertical: true, bolts: bolts);
  }

  void _drawTeeR(Canvas canvas, Size size, Color color, double pw, double fw, double ft, int bolts) {
    final cx = size.width / 2;
    final branchY = size.height / 2 - pw / 2;
    final pipeLeft = cx - pw / 2;

    _drawPipeSegment(canvas, pipeLeft, ft, pw, size.height - ft * 2, color, horizontal: false);
    _drawPipeSegment(canvas, cx - pw / 2, branchY, size.width - ft - cx + pw / 2, pw, color, horizontal: true);
    canvas.drawRect(Rect.fromLTWH(pipeLeft, branchY, pw, pw), Paint()..color = _pipeBody(color));

    _drawFlange(canvas, pipeLeft - (fw - pw) / 2, 0, fw, ft, color, vertical: false, bolts: bolts);
    _drawFlange(canvas, pipeLeft - (fw - pw) / 2, size.height - ft, fw, ft, color, vertical: false, bolts: bolts);
    _drawFlange(canvas, size.width - ft, branchY - (fw - pw) / 2, ft, fw, color, vertical: true, bolts: bolts);
  }

  void _drawCross(Canvas canvas, Size size, Color color, double pw, double fw, double ft, int bolts) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final pipeTop = cy - pw / 2;
    final pipeLeft = cx - pw / 2;

    _drawPipeSegment(canvas, ft, pipeTop, size.width - ft * 2, pw, color, horizontal: true);
    _drawPipeSegment(canvas, pipeLeft, ft, pw, size.height - ft * 2, color, horizontal: false);
    canvas.drawRect(Rect.fromLTWH(pipeLeft, pipeTop, pw, pw), Paint()..color = _pipeBody(color));

    _drawFlange(canvas, 0, pipeTop - (fw - pw) / 2, ft, fw, color, vertical: true, bolts: bolts);
    _drawFlange(canvas, size.width - ft, pipeTop - (fw - pw) / 2, ft, fw, color, vertical: true, bolts: bolts);
    _drawFlange(canvas, pipeLeft - (fw - pw) / 2, 0, fw, ft, color, vertical: false, bolts: bolts);
    _drawFlange(canvas, pipeLeft - (fw - pw) / 2, size.height - ft, fw, ft, color, vertical: false, bolts: bolts);
  }

  void _drawReducingTee(Canvas canvas, Size size, Color color, double pw, double fw, double ft, int bolts) {
    final cy = size.height / 2;
    final branchX = size.width / 2 - pw / 2;
    final pipeTop = cy - pw / 2;
    final smallPw = pw * 0.6;
    final smallFw = fw * 0.7;

    _drawPipeSegment(canvas, ft, pipeTop, size.width - ft * 2, pw, color, horizontal: true);
    _drawPipeSegment(canvas, branchX + (pw - smallPw) / 2, ft, smallPw, cy + pw / 2 - ft - smallPw / 2, color, horizontal: false);
    canvas.drawRect(Rect.fromLTWH(branchX, pipeTop, pw, pw), Paint()..color = _pipeBody(color));

    _drawFlange(canvas, 0, pipeTop - (fw - pw) / 2, ft, fw, color, vertical: true, bolts: bolts);
    _drawFlange(canvas, size.width - ft, pipeTop - (fw - pw) / 2, ft, fw, color, vertical: true, bolts: bolts);
    _drawFlange(canvas, branchX + (pw - smallFw) / 2, 0, smallFw, ft, color, vertical: false, bolts: (bolts * 0.7).round().clamp(2, 6));
  }

  void _drawPipeSegment(Canvas canvas, double x, double y, double w, double h, Color color, {required bool horizontal}) {
    final rect = Rect.fromLTWH(x, y, w, h);
    canvas.drawRect(rect, Paint()..color = _pipeBody(color));
    canvas.drawRect(
      rect,
      Paint()
        ..shader = ui.Gradient.linear(
          horizontal ? Offset(x, y) : Offset(x, y),
          horizontal ? Offset(x, y + h) : Offset(x + w, y),
          [color.withValues(alpha: 0.4), color.withValues(alpha: 0.15), color.withValues(alpha: 0.4)],
          [0.0, 0.5, 1.0],
        ),
    );
    canvas.drawRect(rect, Paint()..color = _pipeBorder(color)..style = PaintingStyle.stroke..strokeWidth = 1);
  }

  void _drawFlange(Canvas canvas, double x, double y, double w, double h, Color color,
      {required bool vertical, required int bolts}) {
    final rect = RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), const Radius.circular(2));

    // Flange body with metallic gradient
    canvas.drawRRect(rect, Paint()..color = _flangeBody(color));
    canvas.drawRRect(
      rect,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(x, y), vertical ? Offset(x, y + h) : Offset(x + w, y),
          [color.withValues(alpha: 0.5), color.withValues(alpha: 0.2), color.withValues(alpha: 0.5)],
          [0.0, 0.3, 1.0],
        ),
    );
    canvas.drawRRect(rect, Paint()..color = _pipeBorder(color)..style = PaintingStyle.stroke..strokeWidth = 1.2);

    // Bolts
    final boltColor = _boltColor(color);
    final boltHighlight = color.withValues(alpha: 0.4);
    final margin = 3.0;
    if (vertical) {
      final bx = x + w / 2;
      for (var i = 0; i < bolts; i++) {
        final by = y + margin + (h - margin * 2) * i / (bolts - 1).clamp(1, bolts - 1);
        canvas.drawCircle(Offset(bx, by), 2.0, Paint()..color = boltColor);
        canvas.drawCircle(Offset(bx - 0.5, by - 0.5), 0.8, Paint()..color = boltHighlight);
      }
    } else {
      final by = y + h / 2;
      for (var i = 0; i < bolts; i++) {
        final bx = x + margin + (w - margin * 2) * i / (bolts - 1).clamp(1, bolts - 1);
        canvas.drawCircle(Offset(bx, by), 2.0, Paint()..color = boltColor);
        canvas.drawCircle(Offset(bx - 0.5, by - 0.5), 0.8, Paint()..color = boltHighlight);
      }
    }
  }

  Color _pipeBody(Color base) => Color.lerp(base, const Color(0xFF1A1A2E), 0.3)!;
  Color _flangeBody(Color base) => Color.lerp(base, const Color(0xFF4A5568), 0.15)!;
  Color _pipeBorder(Color base) => Color.lerp(base, const Color(0xFF2D3748), 0.4)!;
  Color _boltColor(Color base) => Color.lerp(base, const Color(0xFF0F172A), 0.5)!;

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

