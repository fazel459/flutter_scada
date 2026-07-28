import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/widget_model.dart';
import '../../providers/providers.dart';

const double guideSnapThreshold = 5.0;

SmartGuideLines computeSmartGuides(
    WidgetRef ref, ScadaWidget dragging, double newX, double newY) {
  final page = ref.read(currentPageProvider);
  if (page == null) return const SmartGuideLines();

  final canvasW = page.width;
  final canvasH = page.height;
  final dragL = newX;
  final dragR = newX + dragging.width;
  final dragT = newY;
  final dragB = newY + dragging.height;
  final dragCx = newX + dragging.width / 2;
  final dragCy = newY + dragging.height / 2;

  final vLines = <double>[];
  final hLines = <double>[];
  final cvLines = <double>[];
  final chLines = <double>[];

  if ((dragCx - canvasW / 2).abs() < guideSnapThreshold) {
    cvLines.add(canvasW / 2);
  }
  if ((dragCy - canvasH / 2).abs() < guideSnapThreshold) {
    chLines.add(canvasH / 2);
  }

  for (final other in page.widgets) {
    if (other.id == dragging.id) continue;
    final oL = other.x;
    final oR = other.x + other.width;
    final oT = other.y;
    final oB = other.y + other.height;
    final oCx = other.x + other.width / 2;
    final oCy = other.y + other.height / 2;

    if ((dragL - oL).abs() < guideSnapThreshold) vLines.add(oL);
    if ((dragR - oR).abs() < guideSnapThreshold) vLines.add(oR);
    if ((dragL - oR).abs() < guideSnapThreshold) vLines.add(oR);
    if ((dragR - oL).abs() < guideSnapThreshold) vLines.add(oL);
    if ((dragCx - oCx).abs() < guideSnapThreshold) cvLines.add(oCx);

    if ((dragT - oT).abs() < guideSnapThreshold) hLines.add(oT);
    if ((dragB - oB).abs() < guideSnapThreshold) hLines.add(oB);
    if ((dragT - oB).abs() < guideSnapThreshold) hLines.add(oB);
    if ((dragB - oT).abs() < guideSnapThreshold) hLines.add(oT);
    if ((dragCy - oCy).abs() < guideSnapThreshold) chLines.add(oCy);
  }

  return SmartGuideLines(
    verticalLines: vLines.toSet().toList(),
    horizontalLines: hLines.toSet().toList(),
    centerVertical: cvLines.toSet().toList(),
    centerHorizontal: chLines.toSet().toList(),
  );
}

(double, double) snapToGuides(
    SmartGuideLines guides, ScadaWidget w, double x, double y) {
  var nx = x;
  var ny = y;
  final cx = x + w.width / 2;
  final cy = y + w.height / 2;

  for (final gx in guides.verticalLines) {
    if ((x - gx).abs() < guideSnapThreshold) nx = gx;
    if ((x + w.width - gx).abs() < guideSnapThreshold) nx = gx - w.width;
  }
  for (final gx in guides.centerVertical) {
    if ((cx - gx).abs() < guideSnapThreshold) nx = gx - w.width / 2;
  }
  for (final gy in guides.horizontalLines) {
    if ((y - gy).abs() < guideSnapThreshold) ny = gy;
    if ((y + w.height - gy).abs() < guideSnapThreshold) ny = gy - w.height;
  }
  for (final gy in guides.centerHorizontal) {
    if ((cy - gy).abs() < guideSnapThreshold) ny = gy - w.height / 2;
  }
  return (nx, ny);
}
