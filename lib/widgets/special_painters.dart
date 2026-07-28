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
          (l * (widget.maxValue - widget.minValue) + widget.minValue)
              .toStringAsFixed(0),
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

