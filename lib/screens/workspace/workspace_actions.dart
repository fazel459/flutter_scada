import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../models/widget_model.dart';
import '../../models/enums.dart';
import '../../providers/providers.dart';
import 'workspace_toolbar_helpers.dart';

mixin WorkspaceActions {
  bool get mounted;

  static void pushUndoStatic(WidgetRef ref) {
    final p = ref.read(currentPageProvider);
    if (p != null) {
      ref
          .read(undoRedoProvider.notifier)
          .pushState(p.widgets.map((w) => w.toJson()).toList());
    }
  }

  void pushUndo(WidgetRef ref) {
    final p = ref.read(currentPageProvider);
    if (p != null) {
      ref
          .read(undoRedoProvider.notifier)
          .pushState(p.widgets.map((w) => w.toJson()).toList());
    }
  }

  void addWidget(WidgetRef ref, WidgetType type, double x, double y) {
    final snap = ref.read(snapToGridProvider);
    final grid = ref.read(gridSizeProvider);
    final sx = snapToGrid(x, grid, snap && ref.read(gridEnabledProvider));
    final sy = snapToGrid(y, grid, snap && ref.read(gridEnabledProvider));

    final id = const Uuid().v4();
    final widget = createWidget(id, type, sx, sy);
    ref.read(currentPageProvider.notifier).addWidget(widget);
    ref.read(selectedWidgetIdProvider.notifier).state = id;

    final page = ref.read(currentPageProvider);
    if (page != null) {
      ref
          .read(undoRedoProvider.notifier)
          .pushState(page.widgets.map((w) => w.toJson()).toList());
    }
  }

  ScadaWidget createWidget(String id, WidgetType type, double x, double y) {
    final Map<WidgetType, Map<String, double>> sizes = {
      WidgetType.gauge: {'w': 200, 'h': 200},
      WidgetType.analogGauge: {'w': 200, 'h': 200},
      WidgetType.verticalTank: {'w': 120, 'h': 250},
      WidgetType.horizontalTank: {'w': 250, 'h': 120},
      WidgetType.temperature: {'w': 80, 'h': 220},
      WidgetType.pressure: {'w': 200, 'h': 200},
      WidgetType.led: {'w': 60, 'h': 60},
      WidgetType.ledDual: {'w': 70, 'h': 80},
      WidgetType.switchWidget: {'w': 100, 'h': 60},
      WidgetType.graph: {'w': 400, 'h': 250},
      WidgetType.chart: {'w': 400, 'h': 250},
      WidgetType.fan: {'w': 150, 'h': 150},
      WidgetType.motor: {'w': 160, 'h': 100},
      WidgetType.gateValve: {'w': 100, 'h': 100},
      WidgetType.controlValve: {'w': 100, 'h': 100},
      WidgetType.digitalDisplay: {'w': 200, 'h': 80},
      WidgetType.textDisplay: {'w': 200, 'h': 60},
      WidgetType.verticalBar: {'w': 60, 'h': 200},
      WidgetType.horizontalBar: {'w': 200, 'h': 60},
      WidgetType.relay: {'w': 80, 'h': 80},
      WidgetType.slider: {'w': 200, 'h': 60},
      WidgetType.statusIndicator: {'w': 120, 'h': 120},
      WidgetType.level: {'w': 80, 'h': 200},
      WidgetType.staticLabel: {'w': 160, 'h': 40},
      WidgetType.staticImage: {'w': 200, 'h': 150},
      WidgetType.staticShape: {'w': 100, 'h': 100},
      WidgetType.staticPipe: {'w': 200, 'h': 40},
      WidgetType.pipeFlanged: {'w': 200, 'h': 40},
      WidgetType.staticPanel: {'w': 300, 'h': 200},
      WidgetType.staticIcon: {'w': 60, 'h': 60},
      WidgetType.staticLine: {'w': 200, 'h': 10},
      WidgetType.staticArrow: {'w': 120, 'h': 40},
      WidgetType.calculated: {'w': 200, 'h': 100},
      WidgetType.trendChart: {'w': 350, 'h': 200},
      WidgetType.spcChart: {'w': 400, 'h': 250},
      WidgetType.animatedPath: {'w': 250, 'h': 50},
      WidgetType.dataTable: {'w': 400, 'h': 250},
      WidgetType.singleSegmentBar: {'w': 80, 'h': 200},
      WidgetType.batchSegmentBar: {'w': 250, 'h': 200},
      WidgetType.singleIndicatorBar: {'w': 60, 'h': 200},
      WidgetType.batchIndicatorBar: {'w': 80, 'h': 250},
      WidgetType.pump: {'w': 120, 'h': 120},
      WidgetType.compressor: {'w': 140, 'h': 120},
      WidgetType.flowMeter: {'w': 160, 'h': 60},
      WidgetType.battery: {'w': 60, 'h': 100},
      WidgetType.multiStateLed: {'w': 70, 'h': 80},
      WidgetType.imageStateLed: {'w': 90, 'h': 110},
      WidgetType.cylinder: {'w': 100, 'h': 160},
      WidgetType.siloHopper: {'w': 140, 'h': 180},
      WidgetType.pieChart: {'w': 200, 'h': 200},
      WidgetType.horizontalThermo: {'w': 200, 'h': 60},
      WidgetType.animatedTank: {'w': 120, 'h': 160},
      WidgetType.horizontalTankDisplay: {'w': 300, 'h': 180},
      WidgetType.verticalTankDisplay: {'w': 180, 'h': 280},
      WidgetType.verticalBarDisplay: {'w': 80, 'h': 220},
      WidgetType.stackLight: {'w': 60, 'h': 200},
      WidgetType.alarmBanner: {'w': 300, 'h': 50},
      WidgetType.radialGauge: {'w': 200, 'h': 200},
      WidgetType.angularGauge: {'w': 220, 'h': 180},
    };
    final size = sizes[type]!;
    final unit = type == WidgetType.temperature
        ? '°C'
        : type == WidgetType.pressure
            ? 'kPa'
            : '';
    final double initialValue = getPreviewValue(type);
    final bool initialBool = getPreviewBool(type);
    return ScadaWidget(
      id: id,
      type: type,
      label: type.label,
      x: x,
      y: y,
      width: size['w']!,
      height: size['h']!,
      unit: unit,
      value: initialValue,
      boolValue: initialBool,
    );
  }

  void copyWidget(WidgetRef ref, {String? copiedWidgetId}) {
    final id = copiedWidgetId ?? ref.read(selectedWidgetIdProvider);
    final page = ref.read(currentPageProvider);
    if (id == null || page == null) return;
    final original = page.widgets.firstWhere((w) => w.id == id);
    final newId = const Uuid().v4();
    final json = Map<String, dynamic>.from(original.toJson());
    json['id'] = newId;
    json['label'] = '${original.label} Copy';
    json['x'] = original.x + 30;
    json['y'] = original.y + 30;
    final copied = ScadaWidget.fromJson(json);
    ref.read(currentPageProvider.notifier).addWidget(copied);
    ref.read(selectedWidgetIdProvider.notifier).state = newId;
    pushUndo(ref);
  }

  void deleteWidget(WidgetRef ref) {
    final id = ref.read(selectedWidgetIdProvider);
    if (id == null) return;
    ref.read(currentPageProvider.notifier).removeWidget(id);
    ref.read(selectedWidgetIdProvider.notifier).state = null;
    pushUndo(ref);
  }

  void duplicateWidget(WidgetRef ref) {
    copyWidget(ref);
  }

  void pasteWidget(WidgetRef ref, Map<String, dynamic>? copiedWidgetJson) {
    if (copiedWidgetJson == null) return;
    final page = ref.read(currentPageProvider);
    if (page == null) return;
    final newId = const Uuid().v4();
    final json = Map<String, dynamic>.from(copiedWidgetJson);
    json['id'] = newId;
    final widget = ScadaWidget.fromJson(json);
    ref.read(currentPageProvider.notifier).addWidget(widget.copyWith(
      x: widget.x + 30,
      y: widget.y + 30,
      label: '${widget.label} (pasted)',
    ));
    ref.read(selectedWidgetIdProvider.notifier).state = newId;
    pushUndo(ref);
  }

  void selectAllWidgets(WidgetRef ref) {
    final page = ref.read(currentPageProvider);
    if (page == null || page.widgets.isEmpty) return;
    ref.read(multiSelectModeProvider.notifier).state = true;
    ref.read(multiSelectedIdsProvider.notifier).state =
        page.widgets.map((w) => w.id).toSet();
  }

  void alignWidgets(WidgetRef ref, String axis, String side) {
    final page = ref.read(currentPageProvider);
    final ids = ref.read(multiSelectedIdsProvider);
    if (page == null || ids.length < 2) return;
    final sel = page.widgets.where((w) => ids.contains(w.id)).toList();
    if (sel.isEmpty) return;

    double target;
    if (axis == 'horizontal') {
      if (side == 'start') {
        target = sel.map((w) => w.x).reduce(math.min);
      } else if (side == 'end') {
        target = sel.map((w) => w.x + w.width).reduce(math.max) -
            (sel.length == 1 ? sel.first.width : 0);
        for (final w in sel) {
          ref.read(currentPageProvider.notifier).updateWidget(
            w.copyWith(x: target - w.width),
          );
        }
        pushUndo(ref);
        return;
      } else {
        final center =
            sel.map((w) => w.x + w.width / 2).reduce((a, b) => a + b) /
                sel.length;
        for (final w in sel) {
          ref.read(currentPageProvider.notifier).updateWidget(
            w.copyWith(x: center - w.width / 2),
          );
        }
        pushUndo(ref);
        return;
      }
    } else {
      if (side == 'start') {
        target = sel.map((w) => w.y).reduce(math.min);
      } else if (side == 'end') {
        target = sel.map((w) => w.y + w.height).reduce(math.max);
        for (final w in sel) {
          ref.read(currentPageProvider.notifier).updateWidget(
            w.copyWith(y: target - w.height),
          );
        }
        pushUndo(ref);
        return;
      } else {
        final center =
            sel.map((w) => w.y + w.height / 2).reduce((a, b) => a + b) /
                sel.length;
        for (final w in sel) {
          ref.read(currentPageProvider.notifier).updateWidget(
            w.copyWith(y: center - w.height / 2),
          );
        }
        pushUndo(ref);
        return;
      }
    }

    for (final w in sel) {
      if (axis == 'horizontal') {
        ref.read(currentPageProvider.notifier).updateWidget(
          w.copyWith(x: target),
        );
      } else {
        ref.read(currentPageProvider.notifier).updateWidget(
          w.copyWith(y: target),
        );
      }
    }
    pushUndo(ref);
  }

  void distributeWidgets(WidgetRef ref, String axis) {
    final page = ref.read(currentPageProvider);
    final ids = ref.read(multiSelectedIdsProvider);
    if (page == null || ids.length < 3) return;
    final sel = page.widgets.where((w) => ids.contains(w.id)).toList();
    if (sel.length < 3) return;

    if (axis == 'horizontal') {
      sel.sort((a, b) => a.x.compareTo(b.x));
      final minX = sel.first.x;
      final maxX = sel.last.x + sel.last.width;
      final totalSpace = maxX - minX;
      final totalWidth = sel.fold(0.0, (sum, w) => sum + w.width);
      final gap = (totalSpace - totalWidth) / (sel.length - 1);
      var cx = sel.first.x + sel.first.width;
      for (final w in sel.skip(1).take(sel.length - 2)) {
        cx += gap;
        ref.read(currentPageProvider.notifier).updateWidget(
          w.copyWith(x: cx),
        );
        cx += w.width;
      }
    } else {
      sel.sort((a, b) => a.y.compareTo(b.y));
      final minY = sel.first.y;
      final maxY = sel.last.y + sel.last.height;
      final totalSpace = maxY - minY;
      final totalHeight = sel.fold(0.0, (sum, w) => sum + w.height);
      final gap = (totalSpace - totalHeight) / (sel.length - 1);
      var cy = sel.first.y + sel.first.height;
      for (final w in sel.skip(1).take(sel.length - 2)) {
        cy += gap;
        ref.read(currentPageProvider.notifier).updateWidget(
          w.copyWith(y: cy),
        );
        cy += w.height;
        cy += gap;
      }
    }
    pushUndo(ref);
  }

  Future<void> savePage(WidgetRef ref, BuildContext context) async {
    try {
      await ref.read(currentPageProvider.notifier).save();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Page saved successfully')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Failed to save: $e'),
              backgroundColor: Colors.red),
        );
      }
    }
  }
}

double getPreviewValue(WidgetType type) {
  switch (type) {
    case WidgetType.gauge:
    case WidgetType.analogGauge:
    case WidgetType.pressure:
    case WidgetType.digitalDisplay:
    case WidgetType.slider:
    case WidgetType.statusIndicator:
    case WidgetType.calculated:
      return 50;
    case WidgetType.verticalTank:
    case WidgetType.horizontalTank:
    case WidgetType.verticalBar:
    case WidgetType.horizontalBar:
    case WidgetType.level:
      return 65;
    case WidgetType.temperature:
      return 45;
    case WidgetType.fan:
      return 1500;
    case WidgetType.motor:
      return 1;
    case WidgetType.gateValve:
    case WidgetType.controlValve:
      return 100;
    case WidgetType.switchWidget:
    case WidgetType.led:
    case WidgetType.ledDual:
    case WidgetType.relay:
      return 1;
    case WidgetType.textDisplay:
      return 42;
    case WidgetType.graph:
    case WidgetType.chart:
    case WidgetType.trendChart:
    case WidgetType.spcChart:
      return 50;
    case WidgetType.animatedPath:
      return 1;
    case WidgetType.singleSegmentBar:
      return 65;
    case WidgetType.batchSegmentBar:
      return 60;
    case WidgetType.singleIndicatorBar:
      return 70;
    case WidgetType.batchIndicatorBar:
      return 65;
    case WidgetType.pump:
    case WidgetType.compressor:
      return 1;
    case WidgetType.flowMeter:
      return 50;
    case WidgetType.battery:
      return 75;
    case WidgetType.multiStateLed:
    case WidgetType.imageStateLed:
      return 1;
    case WidgetType.cylinder:
      return 60;
    case WidgetType.siloHopper:
      return 55;
    case WidgetType.pieChart:
      return 50;
    case WidgetType.horizontalThermo:
      return 45;
    case WidgetType.animatedTank:
      return 65;
    case WidgetType.horizontalTankDisplay:
      return 65;
    case WidgetType.verticalTankDisplay:
      return 65;
    case WidgetType.verticalBarDisplay:
      return 65;
    case WidgetType.stackLight:
      return 2;
    case WidgetType.alarmBanner:
      return 1;
    case WidgetType.radialGauge:
      return 50;
    case WidgetType.angularGauge:
      return 60;
    default:
      return 0;
  }
}

bool getPreviewBool(WidgetType type) {
  switch (type) {
    case WidgetType.switchWidget:
    case WidgetType.led:
    case WidgetType.ledDual:
    case WidgetType.relay:
    case WidgetType.motor:
    case WidgetType.fan:
    case WidgetType.animatedPath:
    case WidgetType.pump:
    case WidgetType.compressor:
    case WidgetType.multiStateLed:
    case WidgetType.imageStateLed:
    case WidgetType.flowMeter:
      return true;
    default:
      return false;
  }
}
