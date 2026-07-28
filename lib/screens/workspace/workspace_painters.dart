import 'package:flutter/material.dart';
import '../../providers/providers.dart';

class SmartGuidesPainter extends CustomPainter {
  final SmartGuideLines guides;

  SmartGuidesPainter(this.guides);

  @override
  void paint(Canvas canvas, Size size) {
    final edgePaint = Paint()
      ..color = const Color(0xFFEF4444)
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    final centerPaint = Paint()
      ..color = const Color(0xFF22C55E)
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;

    for (final x in guides.verticalLines) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), edgePaint);
      _drawMiniLabel(
          canvas, x + 2, 10, '${x.toInt()}', const Color(0xFFEF4444));
    }
    for (final y in guides.horizontalLines) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), edgePaint);
      _drawMiniLabel(canvas, 4, y - 2, '${y.toInt()}', const Color(0xFFEF4444));
    }
    for (final x in guides.centerVertical) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), centerPaint);
      _drawMiniLabel(canvas, x + 2, 10, 'C', const Color(0xFF22C55E));
    }
    for (final y in guides.centerHorizontal) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), centerPaint);
      _drawMiniLabel(canvas, 4, y - 2, 'C', const Color(0xFF22C55E));
    }
  }

  void _drawMiniLabel(
      Canvas canvas, double x, double y, String text, Color color) {
    final tp = TextPainter(
      text: TextSpan(
          text: text,
          style: TextStyle(fontSize: 8, color: color.withValues(alpha: 0.7))),
      textDirection: TextDirection.ltr,
    );
    tp.layout();
    tp.paint(canvas, Offset(x, y));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

class GridPainter extends CustomPainter {
  final double gridSize;
  GridPainter(this.gridSize);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.06)
      ..strokeWidth = 0.5;

    for (double x = 0; x < size.width; x += gridSize) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += gridSize) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant GridPainter oldDelegate) =>
      oldDelegate.gridSize != gridSize;
}
