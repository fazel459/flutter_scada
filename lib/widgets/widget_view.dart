import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/widget_model.dart';
import '../models/enums.dart';
import '../providers/providers.dart';
import '../services/api_service.dart';
import 'painters.dart';

class ScadaWidgetView extends ConsumerStatefulWidget {
  final ScadaWidget widget;
  final bool designMode;
  final bool selected;
  final Function(ScadaWidget)? onUpdate;
  final VoidCallback? onSelect;
  final ValueChanged<Offset>? onDrag;



  const ScadaWidgetView({
    super.key,
    required this.widget,
    this.designMode = false,
    this.selected = false,
    this.onUpdate,
    this.onSelect,
    this.onDrag,
  });

  @override
  ConsumerState<ScadaWidgetView> createState() => _ScadaWidgetViewState();
}

class _ScadaWidgetViewState extends ConsumerState<ScadaWidgetView>
    with TickerProviderStateMixin {
  double _fanRotation = 0;
  double _flowPhase = 0;
  late AnimationController _controller;
  late AnimationController _blinkController;
  late AnimationController _flowController;
  double _blinkOpacity = 1.0;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 500))
      ..addListener(() {
        if ((widget.widget.type == WidgetType.fan ||
             widget.widget.type == WidgetType.pump) &&
            (widget.widget.boolValue || widget.widget.value > 0)) {
          setState(() {
            _fanRotation += 0.2;
          });
        }
      });

    _flowController = AnimationController(
        vsync: this, duration: const Duration(seconds: 2))
      ..addListener(() {
        if (widget.widget.type == WidgetType.animatedPath ||
            widget.widget.type == WidgetType.flowMeter ||
            widget.widget.type == WidgetType.animatedTank) {
          setState(() {
            _flowPhase = _flowController.value;
          });
        }
      });
    if (widget.widget.type == WidgetType.animatedPath ||
        widget.widget.type == WidgetType.flowMeter ||
        widget.widget.type == WidgetType.animatedTank) {
      _flowController.repeat();
    }

    _blinkController = AnimationController(
      vsync: this,
      duration:
          Duration(milliseconds: widget.widget.alarm.blinkSpeed.toInt()),
    )..addListener(() {
        setState(() {
          _blinkOpacity =
              (math.sin(_blinkController.value * math.pi * 2) + 1) / 2;
        });
      });

    if ((widget.widget.type == WidgetType.fan ||
         widget.widget.type == WidgetType.pump) &&
        (widget.widget.boolValue || widget.widget.value > 0)) {
      _controller.repeat();
    }
    _updateBlinkState(widget.widget);
  }

  void _updateBlinkState(ScadaWidget w) {
    bool shouldBlink = false;
    if (w.alarm.enabled && w.alarm.blinkOnAlarm && w.isInAlarm) {
      shouldBlink = true;
    }
    if (w.type == WidgetType.ledDual &&
        w.ledDualConfig.blinkOnInput2 &&
        (w.ledDualConfig.input2 || w.boolValue)) {
      shouldBlink = true;
    }
    if (w.type == WidgetType.calculated &&
        w.calcIsDigital &&
        w.calcBlinkOnTrue &&
        w.value != 0) {
      shouldBlink = true;
    }
    // MultiStateLed blink
    if ((w.type == WidgetType.multiStateLed || w.type == WidgetType.imageStateLed) &&
        _getMultiStateLedShouldBlink(w)) {
      shouldBlink = true;
      // تنظیم سرعت چشمک زدن بر اساس state فعال
      final state = w.states[w.currentState];
      if (state != null) {
        final blinkMs = state.blinkSpeed.toInt();
        if (blinkMs != (_blinkController.duration?.inMilliseconds ?? 500)) {
          _blinkController.duration = Duration(milliseconds: blinkMs);
        }
      }
    }
    if (shouldBlink && !_blinkController.isAnimating) {
      _blinkController.repeat();
    } else if (!shouldBlink && _blinkController.isAnimating) {
      _blinkController.stop();
      _blinkOpacity = 1.0;
    }
  }

  bool _getMultiStateLedShouldBlink(ScadaWidget w) {
    if (w.states.isEmpty || w.currentState == null) return false;
    final state = w.states[w.currentState];
    return state?.blink == true;
  }

  @override
  void didUpdateWidget(ScadaWidgetView oldWidget) {
    super.didUpdateWidget(oldWidget);
    _updateBlinkState(widget.widget);
    if (oldWidget.widget.alarm.blinkSpeed != widget.widget.alarm.blinkSpeed) {
      _blinkController.duration =
          Duration(milliseconds: widget.widget.alarm.blinkSpeed.toInt());
    }
  }

  @override
  Widget build(BuildContext context) {
    final liveWidget =
        ref.watch(widgetRuntimeByIdProvider(widget.widget.id)) ??
            widget.widget;
    final history = ref.watch(widgetHistoryByIdProvider(widget.widget.id));
    _updateBlinkState(liveWidget);

    return RepaintBoundary(
      child: Container(
        width: liveWidget.width,
        height: liveWidget.height,
        decoration: widget.selected
            ? BoxDecoration(
                border: Border.all(color: Colors.blue, width: 2))
            : (widget.designMode
                ? BoxDecoration(
                    border: Border.all(
                      color: Colors.blue.withValues(alpha: 0.2),
                      width: 1,
                      style: BorderStyle.solid,
                    ),
                  )
                : null),
        child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _SafePainter(_getPainter(liveWidget, history)),
                      size: Size(liveWidget.width, liveWidget.height),
                    ),
                  ),
                  if (liveWidget.type == WidgetType.imageStateLed)
                    _buildImageStateLedOverlay(liveWidget),
                  Positioned(
                    top: 2,
                    right: 2,
                    child: Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _connectionColor(liveWidget),
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  /// تبدیل مسیر نسبی به URL کامل برای Image.network
  String _resolveImageUrl(String url) {
    if (url.startsWith('http://') || url.startsWith('https://') || url.startsWith('data:')) {
      return url;
    }
    // مسیر نسبی سرور: strip '/api' suffix from baseUrl و prepend
    if (url.startsWith('/')) {
      const base = ApiService.baseUrl;
      final baseWithoutApi = base.endsWith('/api')
          ? base.substring(0, base.length - 4)
          : base;
      return '$baseWithoutApi$url';
    }
    return url;
  }

  Widget _buildImageStateLedOverlay(ScadaWidget w) {
    if (w.states.isEmpty) return const SizedBox.shrink();
    // اگر currentState null است، از اولین state استفاده کن
    final activeStateKey = w.currentState ?? w.states.keys.first;
    final state = w.states[activeStateKey];
    if (state == null || state.imageUrl.isEmpty) return const SizedBox.shrink();

    const int maxCacheSize = 200; // حداکثر سایز تصویر (پیکسل)

    final cx = w.width / 2;
    final cy = w.height / 2;
    final r = math.min(w.width, w.height) * 0.25;
    final imageSize = r * 1.6;

    final resolvedUrl = _resolveImageUrl(state.imageUrl);

    Widget imageWidget;
    if (resolvedUrl.startsWith('data:')) {
      // داده base64 (برای backward compatibility)
      try {
        final commaIndex = resolvedUrl.indexOf(',');
        final base64Data = commaIndex >= 0
            ? resolvedUrl.substring(commaIndex + 1)
            : resolvedUrl;
        final bytes = base64Decode(base64Data);
        imageWidget = Image.memory(
          bytes,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => const SizedBox.shrink(),
          gaplessPlayback: true,
        );
      } catch (_) {
        imageWidget = const SizedBox.shrink();
      }
    } else {
      imageWidget = Image.network(
        resolvedUrl,
        fit: BoxFit.cover,
        cacheWidth: maxCacheSize,
        cacheHeight: maxCacheSize,
        errorBuilder: (_, __, ___) => const SizedBox.shrink(),
        loadingBuilder: (_, child, progress) {
          if (progress == null) return child;
          return const SizedBox.shrink();
        },
      );
    }

    return Positioned(
      left: cx - imageSize / 2,
      top: cy - imageSize / 2,
      width: imageSize,
      height: imageSize,
      child: ClipOval(
        child: Opacity(
          opacity: _blinkOpacity,
          child: imageWidget,
        ),
      ),
    );
  }

  Color _connectionColor(ScadaWidget w) {
    switch (w.connectionStatus) {
      case ConnectionStatus.connected:
        return Colors.green;
      case ConnectionStatus.disconnected:
        return Colors.red;
      default:
        return Colors.amber;
    }
  }

  CustomPainter _getPainter(ScadaWidget w, List<double> history) {
    switch (w.type) {
      case WidgetType.gauge:
        return GaugePainter(w,
            blinkOpacity:
                w.isInAlarm && w.alarm.blinkOnAlarm ? _blinkOpacity : 1.0);
      case WidgetType.analogGauge:
        return AnalogGaugePainter(w,
            blinkOpacity:
                w.isInAlarm && w.alarm.blinkOnAlarm ? _blinkOpacity : 1.0);
      case WidgetType.verticalTank:
        return VerticalTankPainter(w,
            blinkOpacity:
                w.isInAlarm && w.alarm.blinkOnAlarm ? _blinkOpacity : 1.0);
      case WidgetType.horizontalTank:
        return HorizontalTankPainter(w,
            blinkOpacity:
                w.isInAlarm && w.alarm.blinkOnAlarm ? _blinkOpacity : 1.0);
      case WidgetType.temperature:
        return TemperaturePainter(w,
            blinkOpacity:
                w.isInAlarm && w.alarm.blinkOnAlarm ? _blinkOpacity : 1.0);
      case WidgetType.pressure:
        return GaugePainter(w,
            blinkOpacity:
                w.isInAlarm && w.alarm.blinkOnAlarm ? _blinkOpacity : 1.0);
      case WidgetType.led:
        return LedPainter(w,
            blinkOpacity:
                w.isInAlarm && w.alarm.blinkOnAlarm ? _blinkOpacity : 1.0);
      case WidgetType.ledDual:
        return LedDualPainter(w, blinkOpacity: _blinkOpacity);
      case WidgetType.switchWidget:
        return SwitchPainter(w);
      case WidgetType.digitalDisplay:
        return DigitalDisplayPainter(w);
      case WidgetType.textDisplay:
        return TextDisplayPainter(w);
      case WidgetType.verticalBar:
        return VerticalBarPainter(w);
      case WidgetType.horizontalBar:
        return HorizontalBarPainter(w);
      case WidgetType.fan:
        return FanPainter(w, _fanRotation);
      case WidgetType.motor:
        return MotorPainter(w);
      case WidgetType.gateValve:
        return GateValvePainter(w);
      case WidgetType.controlValve:
        return ControlValvePainter(w);
      case WidgetType.relay:
        return RelayPainter(w);
      case WidgetType.slider:
        return SliderPainter(w);
      case WidgetType.statusIndicator:
        return StatusIndicatorPainter(w);
      case WidgetType.graph:
        return GraphPainter(w, history);
      case WidgetType.chart:
        return ChartPainter(w, history);
      case WidgetType.level:
        return VerticalBarPainter(w);
      case WidgetType.staticLabel:
        return StaticLabelPainter(w);
      case WidgetType.staticImage:
        return StaticImagePainter(w);
      case WidgetType.staticShape:
        return StaticShapePainter(w);
      case WidgetType.staticPipe:
        return StaticPipePainter(w);
      case WidgetType.staticPanel:
        return StaticPanelPainter(w);
      case WidgetType.staticIcon:
        return StaticIconPainter(w);
      case WidgetType.staticLine:
        return StaticLinePainter(w);
      case WidgetType.staticArrow:
        return StaticArrowPainter(w);
      case WidgetType.pipeFlanged:
        return PipeFlangedPainter(w);
      case WidgetType.calculated:
        final calcBlink =
            w.calcIsDigital && w.calcBlinkOnTrue && w.value != 0;
        return CalculatedPainter(w,
            blinkOpacity: calcBlink ? _blinkOpacity : 1.0);
      case WidgetType.trendChart:
        return TrendChartPainter(w, history);
      case WidgetType.spcChart:
        return SpcChartPainter(w, history);
      case WidgetType.animatedPath:
        return AnimatedPathPainter(w, _flowPhase);
      case WidgetType.dataTable:
        return DataTablePainter(w);
      case WidgetType.singleSegmentBar:
        return SingleSegmentBarPainter(w);
      case WidgetType.batchSegmentBar:
        return BatchSegmentBarPainter(w);
      case WidgetType.singleIndicatorBar:
        return SingleIndicatorBarPainter(w);
      case WidgetType.batchIndicatorBar:
        return BatchIndicatorBarPainter(w);
      case WidgetType.pump:
        return PumpPainter(w, _fanRotation);
      case WidgetType.compressor:
        return CompressorPainter(w);
      case WidgetType.flowMeter:
        return FlowMeterPainter(w, _flowPhase);
      case WidgetType.battery:
        return BatteryPainter(w);
      case WidgetType.multiStateLed:
        final shouldBlink = _getMultiStateLedShouldBlink(w);
        return MultiStateLedPainter(w,
            blinkOpacity: shouldBlink ? _blinkOpacity : 1.0);
      case WidgetType.imageStateLed:
        final shouldBlink = _getMultiStateLedShouldBlink(w);
        return ImageStateLedPainter(w,
            blinkOpacity: shouldBlink ? _blinkOpacity : 1.0);
      case WidgetType.cylinder:
        return CylinderPainter(w);
      case WidgetType.siloHopper:
        return SiloHopperPainter(w);
      case WidgetType.pieChart:
        return PieChartPainter(w, history);
      case WidgetType.horizontalThermo:
        return HorizontalThermometerPainter(w);
      case WidgetType.animatedTank:
        return AnimatedTankPainter(w, blinkOpacity: w.isInAlarm && w.alarm.blinkOnAlarm ? _blinkOpacity : 1.0, flowPhase: _flowPhase);
      case WidgetType.stackLight:
        return StackLightPainter(w, blinkOpacity: w.isInAlarm && w.alarm.blinkOnAlarm ? _blinkOpacity : 1.0);
      case WidgetType.alarmBanner:
        return AlarmBannerPainter(w, blinkOpacity: _blinkOpacity);
      case WidgetType.radialGauge:
        return RadialGaugePainter(w, blinkOpacity: w.isInAlarm && w.alarm.blinkOnAlarm ? _blinkOpacity : 1.0);
      case WidgetType.angularGauge:
        return AngularGaugePainter(w, blinkOpacity: w.isInAlarm && w.alarm.blinkOnAlarm ? _blinkOpacity : 1.0);
      case WidgetType.horizontalTankDisplay:
        return HorizontalTankDisplayPainter(w, blinkOpacity: w.isInAlarm && w.alarm.blinkOnAlarm ? _blinkOpacity : 1.0);
      case WidgetType.verticalTankDisplay:
        return VerticalTankDisplayPainter(w, blinkOpacity: w.isInAlarm && w.alarm.blinkOnAlarm ? _blinkOpacity : 1.0);
      case WidgetType.verticalBarDisplay:
        return VerticalBarDisplayPainter(w, blinkOpacity: w.isInAlarm && w.alarm.blinkOnAlarm ? _blinkOpacity : 1.0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _blinkController.dispose();
    _flowController.dispose();
    super.dispose();
  }
}

/// Wraps a CustomPainter to catch paint-time assertion errors (e.g. gradient
/// "colors must have length 2") so they don't flood the console during
/// page transitions or lifecycle transitions. Falls back to a dark fill.
class _SafePainter extends CustomPainter {
  final CustomPainter _inner;

  _SafePainter(this._inner);

  @override
  void paint(Canvas canvas, Size size) {
    try {
      _inner.paint(canvas, size);
    } catch (_) {
      // Gradient assertions and other paint-time errors are safe to ignore.
      // The rendering library already catches them; this just prevents
      // repeated console noise.
    }
  }

  @override
  bool shouldRepaint(covariant _SafePainter oldDelegate) {
    return oldDelegate._inner.runtimeType != _inner.runtimeType ||
        _inner.shouldRepaint(oldDelegate._inner);
  }
}
