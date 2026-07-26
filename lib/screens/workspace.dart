// ignore_for_file: unused_element, deprecated_member_use, unused_field, unused_local_variable

import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_scada/models/alarm_model.dart';
import 'package:flutter_scada/models/page_model.dart';
import 'package:flutter_scada/models/user_model.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:uuid/uuid.dart';
import '../providers/providers.dart';
import '../models/widget_model.dart';
import '../models/enums.dart';
import '../services/websocket_service.dart';
import '../services/formula_engine.dart';
import '../widgets/widget_view.dart';
import '../screens/widget_palette.dart';
import '../screens/property_panel.dart';
import '../screens/alarm_panel.dart';
import '../screens/report_screen.dart';
import '../utils/constants.dart';
import '../utils/file_saver_stub.dart'
    if (dart.library.io) '../utils/file_saver_io.dart';

class ScadaWorkspace extends ConsumerStatefulWidget {
  const ScadaWorkspace({super.key});

  @override
  ConsumerState<ScadaWorkspace> createState() => _ScadaWorkspaceState();
}

class _ScadaWorkspaceState extends ConsumerState<ScadaWorkspace> {
  final GlobalKey _canvasKey = GlobalKey();
  WebSocketService? _webSocketService;
  Timer? _connectionTimer;
  // @codebuff-ignore prefer_final_fields
  String? _simulationPageId;

  DragData? _dragData;
  ResizeData? _resizeData;

  // 🎯 Zoom State
  double _canvasScale = 1.0;
  final TransformationController _transformController = TransformationController();

  // 🎯 Connection Status (Heartbeat)
  bool _wsConnected = false;
  bool _wsConnecting = false;
  String? _wsError;

  // 🎯 Alarm Notification
  List<AlarmLog> _previousAlarms = [];
  bool _showAlarmBanner = false;
  String _lastAlarmMessage = '';
  String _lastAlarmType = '';
  Timer? _alarmBannerTimer;

  // 🎯 Layer Panel
  bool _showLayerPanel = false;

  // 🎯 Space+Drag Pan in Design Mode
  final FocusNode _panFocusNode = FocusNode();
  bool _spaceHeld = false;
  bool _previousDesignMode = false;

  // 🎯 Zoom to Cursor
  Offset? _lastCanvasMousePos;

  // 🎯 Export
  final GlobalKey _repaintBoundaryKey = GlobalKey();
  final GlobalKey _fullCanvasRepaintKey = GlobalKey();
  bool _isExporting = false;
  Map<String, dynamic>? _copiedWidgetJson;
  // 🎯 Context menu position
  Offset? _contextMenuPosition;
  String? _contextMenuWidgetId;

  // ✅ State درگ فوری (تکی و گروهی)
  String? _draggingWidgetId;
  Offset? _pointerStartGlobal;
  double _widgetStartX = 0;
  double _widgetStartY = 0;
  Map<String, ({double x, double y})> _multiDragStarts = {};

  // ✅ فلگ برای جلوگیری از درگ هنگام resize
  bool _isResizing = false;

  // ✅ موقعیت شروع pointer هنگام resize
  Offset? _resizePointerStart;

  // 🕐 تایمر محلی برای آپدیت ساعت تولبار (جایگزین StreamProvider)
  Timer? _clockTimer;

  @override
  void initState() {
    super.initState();
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    _clockTimer = null;
    _disconnectWebSocket();
    _connectionTimer?.cancel();
    _alarmBannerTimer?.cancel();
    _transformController.dispose();
    _panFocusNode.dispose();
    super.dispose();
  }

  AlarmLog _createAlarm(ScadaWidget w, String type, double value) {
    return AlarmLog(
      widgetId: w.id,
      widgetLabel: w.label,
      alarmType: type,
      value: value,
      threshold: type.contains('high')
          ? (type == 'highHigh'
              ? w.alarm.highHighThreshold
              : w.alarm.highThreshold)
          : (type == 'lowLow' ? w.alarm.lowLowThreshold : w.alarm.lowThreshold),
      message: '${w.label} $type alarm: ${value.toStringAsFixed(1)}',
      createdAt: DateTime.now(),
    );
  }

  void _loadHistoryForTrendWidget(ScadaWidget w) {
    final tagName = (w.boundTagId != null && w.boundTagId!.isNotEmpty)
        ? w.boundTagId!
        : w.label;
    ref.read(dataHistoryProvider.notifier).fetchHistory(
      widgetId: w.id,
      tagName: tagName,
      limit: w.trendPoints,
    );
  }

  void _handleLiveUpdate(ScadaWidget updated) {
    try {
      // 1) update widget runtime only for changed widget
      ref.read(widgetRuntimeMapProvider.notifier).updateLive(updated);

      // 2) update tag value map (by boundTagId or label fallback)
      final tagName =
          (updated.boundTagId != null && updated.boundTagId!.isNotEmpty)
              ? updated.boundTagId!
              : updated.label;
      ref
          .read(liveTagValuesProvider.notifier)
          .setTagValue(tagName, updated.scaledValue);

      // 3) update per-widget history only for affected history widgets
      if (updated.type == WidgetType.graph || updated.type == WidgetType.chart) {
        final pct = ((updated.scaledValue - updated.minValue) /
                (updated.maxValue - updated.minValue == 0
                    ? 1
                    : (updated.maxValue - updated.minValue)))
            .clamp(0.0, 1.0);
        ref
            .read(widgetHistoryMapProvider.notifier)
            .append(updated.id, pct, maxPoints: 20);
      }

      // 4) update dependent widgets only (calculated / trend / spc / data table / animated path)
      _updateDependentWidgets(updated, tagName);
    } catch (e) {
      debugPrint('⚠️ _handleLiveUpdate: $e');
      // Ignore lifecycle errors (defunct element, disposed listener, etc.)
    }
  }

  void _recomputeAllDerivedWidgets() {
    final page = ref.read(currentPageProvider);
    if (page == null) return;
    final runtimeMap = ref.read(widgetRuntimeMapProvider);

    // seed tag map from all source widgets
    final tagValues = <String, double>{};
    for (final w in page.widgets) {
      final rw = runtimeMap[w.id] ?? w;
      final tagName = (rw.boundTagId != null && rw.boundTagId!.isNotEmpty)
          ? rw.boundTagId!
          : rw.label;
      tagValues[tagName] = rw.scaledValue;
      ref
          .read(liveTagValuesProvider.notifier)
          .setTagValue(tagName, rw.scaledValue);
    }

    for (final w in page.widgets) {
      if (w.type == WidgetType.calculated) {
        final val = FormulaEngine.evaluate(w.calcFormula, tagValues);
        if (val.isNaN || val.isInfinite) continue;
        final prevRuntime = runtimeMap[w.id] ?? w;
        ref
            .read(widgetRuntimeMapProvider.notifier)
            .updateLive(prevRuntime.copyWith(
              value: val,
              boolValue: val != 0,
              connectionStatus: ConnectionStatus.connected,
              lastDataTime: DateTime.now(),
            ));
      }
      if ((w.type == WidgetType.trendChart || w.type == WidgetType.spcChart) &&
          w.boundTagId != null &&
          tagValues.containsKey(w.boundTagId!)) {
        final prevRuntime = runtimeMap[w.id] ?? w;
        final val = tagValues[w.boundTagId!]!;
        ref.read(widgetRuntimeMapProvider.notifier).updateLive(
            prevRuntime.copyWith(
                value: val,
                lastDataTime: DateTime.now(),
                connectionStatus: ConnectionStatus.connected));
        ref
            .read(widgetHistoryMapProvider.notifier)
            .append(w.id, val, maxPoints: w.trendPoints);
      }
      if (w.type == WidgetType.dataTable && w.tableCells.isNotEmpty) {
        final updatedCells = w.tableCells.map((cell) {
          final tag = cell['tagId'] ?? cell['tagName'];
          if (tag != null && tagValues.containsKey(tag.toString())) {
            return {...cell, 'value': tagValues[tag.toString()]};
          }
          return cell;
        }).toList();
        final prevRuntime = runtimeMap[w.id] ?? w;
        ref.read(widgetRuntimeMapProvider.notifier).updateLive(prevRuntime
            .copyWith(tableCells: updatedCells, lastDataTime: DateTime.now()));
      }
      if (w.type == WidgetType.animatedPath &&
          w.boundTagId != null &&
          tagValues.containsKey(w.boundTagId!)) {
        final prevRuntime = runtimeMap[w.id] ?? w;
        final val = tagValues[w.boundTagId!]!;
        ref.read(widgetRuntimeMapProvider.notifier).updateLive(
            prevRuntime.copyWith(
                value: val,
                boolValue: val > 0,
                lastDataTime: DateTime.now(),
                connectionStatus: ConnectionStatus.connected));
      }

      // Batch bars: resolve barItem values from matching tagIds
      if ((w.type == WidgetType.batchSegmentBar ||
           w.type == WidgetType.batchIndicatorBar) &&
          w.barItems.isNotEmpty) {
        bool changed = false;
        final updatedItems = w.barItems.map((item) {
          final tid = item['tagId'];
          if (tid != null && tagValues.containsKey(tid.toString())) {
            changed = true;
            return {
              ...item,
              'value': tagValues[tid.toString()]!,
            };
          }
          return item;
        }).toList();
        if (changed) {
          final prevRuntime = runtimeMap[w.id] ?? w;
          ref
              .read(widgetRuntimeMapProvider.notifier)
              .updateLive(prevRuntime.copyWith(
                barItems: updatedItems,
                lastDataTime: DateTime.now(),
              ));
        }
      }
    }
  }

  void _updateDependentWidgets(ScadaWidget source, String sourceTagName) {
    final page = ref.read(currentPageProvider);
    if (page == null) return;
    final runtimeMap = ref.read(widgetRuntimeMapProvider);
    final tagValues = {...ref.read(liveTagValuesProvider)};

    for (final w in page.widgets) {
      // Calculated widgets: only if formula depends on changed tag
      if (w.type == WidgetType.calculated) {
        final used = FormulaEngine.extractTags(w.calcFormula);
        final depends = used.contains(sourceTagName) ||
            w.calcInputTags.contains(sourceTagName) ||
            w.calcInputTags.contains(source.id) ||
            (w.boundTagId == sourceTagName);
        if (!depends) continue;

        final val = FormulaEngine.evaluate(w.calcFormula, tagValues);
        if (val.isNaN || val.isInfinite) continue;

        final prevRuntime = runtimeMap[w.id] ?? w;
        final now = DateTime.now();
        final nextSeconds = (prevRuntime.calcIsDigital && val != 0)
            ? (prevRuntime.calcActiveSeconds +
                (prevRuntime.lastDataTime != null
                    ? now.difference(prevRuntime.lastDataTime!).inMilliseconds /
                        1000.0
                    : 1.0))
            : 0.0;

        ref
            .read(widgetRuntimeMapProvider.notifier)
            .updateLive(prevRuntime.copyWith(
              value: val,
              boolValue: val != 0,
              calcActiveSeconds: nextSeconds,
              connectionStatus: ConnectionStatus.connected,
              lastDataTime: now,
            ));
      }

      // Trend/SPC widgets: only if boundTag matches changed tag
      if ((w.type == WidgetType.trendChart || w.type == WidgetType.spcChart) &&
          ((w.boundTagId != null && w.boundTagId == sourceTagName) ||
              w.label == sourceTagName)) {
        final prevRuntime = runtimeMap[w.id] ?? w;
        ref
            .read(widgetRuntimeMapProvider.notifier)
            .updateLive(prevRuntime.copyWith(
              value: source.scaledValue,
              connectionStatus: ConnectionStatus.connected,
              lastDataTime: DateTime.now(),
            ));
        ref
            .read(widgetHistoryMapProvider.notifier)
            .append(w.id, source.scaledValue, maxPoints: w.trendPoints);
      }

      // Data table widgets: update only matching cells
      if (w.type == WidgetType.dataTable && w.tableCells.isNotEmpty) {
        bool changed = false;
        final updatedCells = w.tableCells.map((cell) {
          if ((cell['tagId'] == sourceTagName) ||
              (cell['tagName'] == sourceTagName)) {
            changed = true;
            return {
              ...cell,
              'value': source.scaledValue,
              'unit': source.unit,
              'quality': source.connectionStatus == ConnectionStatus.connected
                  ? 'good'
                  : 'bad',
              'alarmColor': source.isInAlarm ? source.alarm.alarmColor : null,
            };
          }
          return cell;
        }).toList();
        if (changed) {
          final prevRuntime = runtimeMap[w.id] ?? w;
          ref
              .read(widgetRuntimeMapProvider.notifier)
              .updateLive(prevRuntime.copyWith(
                tableCells: updatedCells,
                connectionStatus: ConnectionStatus.connected,
                lastDataTime: DateTime.now(),
              ));
        }
      }

      // Animated path widgets: if boundTag matches source, update value/bool only
      if (w.type == WidgetType.animatedPath &&
          ((w.boundTagId != null && w.boundTagId == sourceTagName) ||
              w.label == sourceTagName)) {
        final prevRuntime = runtimeMap[w.id] ?? w;
        ref
            .read(widgetRuntimeMapProvider.notifier)
            .updateLive(prevRuntime.copyWith(
              value: source.scaledValue,
              boolValue: source.boolValue || source.scaledValue > 0,
              connectionStatus: source.connectionStatus,
              lastDataTime: DateTime.now(),
            ));
      }

      // Batch segment/indicator bar widgets: update barItem values by matching tagId
      if ((w.type == WidgetType.batchSegmentBar ||
           w.type == WidgetType.batchIndicatorBar) &&
          w.barItems.isNotEmpty) {
        bool changed = false;
        final updatedItems = w.barItems.map((item) {
          if (item['tagId'] == sourceTagName) {
            changed = true;
            return {
              ...item,
              'value': source.scaledValue,
              'unit': source.unit.isNotEmpty ? source.unit : item['unit'],
            };
          }
          return item;
        }).toList();
        if (changed) {
          final prevRuntime = runtimeMap[w.id] ?? w;
          ref
              .read(widgetRuntimeMapProvider.notifier)
              .updateLive(prevRuntime.copyWith(
                barItems: updatedItems,
                connectionStatus: ConnectionStatus.connected,
                lastDataTime: DateTime.now(),
              ));
        }
      }

      // MultiStateLed / ImageStateLed: if a state's tagId matches the source, switch to that state
      // یا اگر تگ غیرفعال شد، به حالت پیش‌فرض برگرد
      if ((w.type == WidgetType.multiStateLed || w.type == WidgetType.imageStateLed) && w.states.isNotEmpty) {
        final hasActive = source.boolValue || source.scaledValue != 0;
        String? matchedStateKey;
        bool foundMatchingTag = false;

        for (final entry in w.states.entries) {
          if (entry.value.tagId != null &&
              entry.value.tagId == sourceTagName) {
            foundMatchingTag = true;
            if (hasActive) {
              matchedStateKey = entry.key;
            }
            break;
          }
        }

        // اگر تگ غیرفعال شده (از active به inactive رفته) به اولین state بدون tagId برگرد
        if (foundMatchingTag && !hasActive) {
          // پیدا کردن اولین state بدون tagId (حالت پیش‌فرض)
          final defaultState = w.states.entries.cast<MapEntry<String, StateConfig>?>().firstWhere(
            (e) => e!.value.tagId == null || e.value.tagId!.isEmpty,
            orElse: () => null,
          );
          if (defaultState != null) {
            matchedStateKey = defaultState.key;
          } else {
            // اگر همه stateها tagId دارند، به اولین state برگرد
            matchedStateKey = w.states.keys.first;
          }
        }

        if (matchedStateKey != null) {
          final prevRuntime = runtimeMap[w.id] ?? w;
          ref
              .read(widgetRuntimeMapProvider.notifier)
              .updateLive(prevRuntime.copyWith(
                currentState: matchedStateKey,
                connectionStatus: ConnectionStatus.connected,
                lastDataTime: DateTime.now(),
              ));
        }
      }
    }
  }

  /// Load data history for all trend/SPC chart widgets on this page
  void _loadPageDataHistory(ScadaPage page) {
    for (final w in page.widgets) {
      if (w.type == WidgetType.trendChart || w.type == WidgetType.spcChart) {
        _loadHistoryForTrendWidget(w);
      }
    }
  }

  /// Connect to backend WebSocket and subscribe to current page
  void _connectWebSocket() {
    final page = ref.read(currentPageProvider);
    if (page == null || ref.read(designModeProvider)) return;
    
    if (_wsConnected && _simulationPageId == page.id) return;
    
    // Create WebSocket service if needed
    _webSocketService ??= WebSocketService(
        onDataBatch: _handleDataBatch,
        onError: (message) {
          debugPrint('⚠️ WebSocket error: $message');
          if (mounted) {
            setState(() {
              _wsError = message;
              _wsConnecting = false;
              _wsConnected = false;
            });
          }
        },
        onConnected: () {
          debugPrint('✅ WebSocket connected, subscribing to page: ${page.id}');
          if (mounted) {
            setState(() {
              _wsConnected = true;
              _wsConnecting = false;
              _wsError = null;
            });
          }
          _webSocketService?.subscribePage(page.id);
        },
        onDisconnected: () {
          debugPrint('📡 WebSocket disconnected');
          if (mounted) {
            setState(() {
              _wsConnected = false;
              _wsConnecting = false;
            });
          }
        },
      );

    // If WebSocket already connected but page changed, re-subscribe
    if (_webSocketService!.isConnected && _simulationPageId != page.id) {
      _webSocketService!.subscribePage(page.id);
      _simulationPageId = page.id;
      _recomputeAllDerivedWidgets();
      return;
    }

    // Connect to backend WebSocket
    setState(() {
      _wsConnecting = true;
    });
    final token = ref.read(authProvider).token;
    _webSocketService!.connect(token: token);
    
    _wsConnected = true;
    _simulationPageId = page.id;
    _recomputeAllDerivedWidgets();
    _loadPageDataHistory(page);
  }

  /// Disconnect WebSocket
  void _disconnectWebSocket() {
    if (_wsConnected) {
      _webSocketService?.unsubscribe();
      _webSocketService?.disconnect();
      _webSocketService = null;
      _wsConnected = false;
      _simulationPageId = null;
      _lastAlarmStates.clear();
      setState(() {
        _wsConnected = false;
        _wsConnecting = false;
      });
    }
  }

  /// Handle incoming data batch from backend WebSocket
  void _handleDataBatch(List<Map<String, dynamic>> updates) {
    if (!mounted || ref.read(designModeProvider)) return;
    
    final page = ref.read(currentPageProvider);
    if (page == null) return;
    
    final runtimeMap = ref.read(widgetRuntimeMapProvider);
    
    for (final update in updates) {
      final widgetId = update['widgetId'] as String?;
      if (widgetId == null) continue;
      
      // Find existing widget
      final existing = runtimeMap[widgetId];
      if (existing == null) continue;
      
      // Extract values from update
      final value = (update['value'] as num?)?.toDouble() ?? existing.value;
      final boolValue = update['boolValue'] as bool? ?? existing.boolValue;
      final currentState = update['currentState'] as String?;
      final quality = update['quality'] as String?;
      
      final connectionStatus = (quality == 'good' || quality == null)
          ? ConnectionStatus.connected
          : ConnectionStatus.disconnected;
      
      // Create updated widget copy
      final updated = existing.copyWith(
        value: value,
        boolValue: boolValue,
        currentState: currentState,
        connectionStatus: connectionStatus,
        lastDataTime: DateTime.now(),
      );
      
      // Check alarms before updating
      _checkWidgetAlarm(updated);
      
      // Process the update (same logic as before)
      _handleLiveUpdate(updated);
    }

    // Check for new alarms and show notification
    _checkNewAlarms();
  }

  /// Track last known alarm state per widget to prevent duplicate alarms
  final Map<String, AlarmType> _lastAlarmStates = {};

  /// Check if a widget is in alarm state and fire alarm only on state transitions
  void _checkWidgetAlarm(ScadaWidget w) {
    if (!w.alarm.enabled) return;

    final newState = w.isInAlarm ? w.alarmState : AlarmType.none;
    final prevState = _lastAlarmStates[w.id] ?? AlarmType.none;

    // Only fire alarm on state transition (entering alarm or changing alarm level)
    if (newState != prevState && newState != AlarmType.none) {
      final v = w.scaledValue;
      final alarm = _createAlarm(w, newState.name, v);
      ref.read(alarmProvider.notifier).addLocalAlarm(alarm);
      
      // Update previous alarms immediately to prevent duplicate detection
      _previousAlarms = ref.read(alarmProvider).alarms;
    }

    _lastAlarmStates[w.id] = newState;
  }

  void _checkNewAlarms() {
    final currentAlarms = ref.read(alarmProvider).alarms;
    if (currentAlarms.length > _previousAlarms.length) {
      final newAlarm = currentAlarms.first;
      if (mounted) {
        setState(() {
          _lastAlarmMessage = '${newAlarm.widgetLabel ?? newAlarm.widgetId}: ${newAlarm.alarmType.toUpperCase()}';
          _lastAlarmType = newAlarm.alarmType;
          _showAlarmBanner = true;
        });
        _alarmBannerTimer?.cancel();
        _alarmBannerTimer = Timer(const Duration(seconds: 4), () {
          if (mounted) {
            setState(() => _showAlarmBanner = false);
          }
        });
      }
    }
    _previousAlarms = currentAlarms;
  }

  @override
  Widget build(BuildContext context) {
    final page = ref.watch(currentPageProvider);
    final designMode = ref.watch(designModeProvider);
    final user = ref.watch(authProvider).user!;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (designMode && !_previousDesignMode) {
        _panFocusNode.requestFocus();
      }
      _previousDesignMode = designMode;
      if (page != null && !designMode) {
        _connectWebSocket();
      } else {
        _disconnectWebSocket();
      }
    });
    final panels = ref.watch(panelsVisibleProvider);
    final alarmState = ref.watch(alarmProvider);
    // Time display — no StreamProvider needed (was causing lifecycle errors)
    final serverTime = DateTime.now();

    if (page == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final appThemeId = ref.watch(currentThemeProvider);
    final appTheme = Constants.getTheme(appThemeId);
    final theme = Constants.getTheme(page.theme);

    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 768;

    return Scaffold(
      body: Container(
        color: colorFromHex(appTheme['bg']!),
        child: Column(
          children: [
            // ============ TOOLBAR ============
            _buildToolbar(context, ref, page, designMode, user,
                alarmState.unacknowledged, serverTime, isMobile),

            // ============ MAIN AREA ============
            Expanded(
              child: Stack(
                children: [
                  // Canvas - همیشه تمام صفحه
                  Positioned.fill(
                    child: _buildCanvas(context, ref, page, designMode, panels),
                  ),

                  // Widget palette - در موبایل overlay
                  if (designMode && panels['widgetPalette'] == true)
                    Positioned(
                      left: 0,
                      top: 0,
                      bottom: isMobile ? null : 0,
                      width: isMobile ? 180 : 224,
                      height: isMobile
                          ? MediaQuery.of(context).size.height * 0.55
                          : null,
                      child: Container(
                        decoration: BoxDecoration(
                          color: colorFromHex(appTheme['panel']!),
                          borderRadius: isMobile
                              ? const BorderRadius.only(
                                  bottomRight: Radius.circular(12))
                              : null,
                          boxShadow: [
                            BoxShadow(
                                color: Colors.black.withValues(alpha: 0.4),
                                blurRadius: 8),
                          ],
                        ),
                        child: const WidgetPalette(),
                      ),
                    ),

                  // Property panel - در موبایل overlay
                  if (designMode &&
                      panels['propertyPanel'] == true &&
                      ref.watch(selectedWidgetProvider) != null)
                    Positioned(
                      right: 0,
                      top: 0,
                      bottom: isMobile ? null : 0,
                      child: Container(
                        decoration: BoxDecoration(
                          color: colorFromHex(appTheme['panel']!),
                        ),
                        child: const PropertyPanel(),
                      ),
                    ),
                ],
              ),
            ),

            // Alarm panel
            if (panels['alarmPanel'] == true)
              SizedBox(
                height: isMobile ? 150 : 200,
                child: const AlarmPanel(),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildToolbar(
      BuildContext context,
      WidgetRef ref,
      ScadaPage page,
      bool designMode,
      User user,
      int unacknowledged,
      DateTime serverTime,
      bool isMobile) {
    final appThemeId = ref.watch(currentThemeProvider);
    final appThemeColors = Constants.getTheme(appThemeId);
    final panelBg = colorFromHex(appThemeColors['panel']!);
    final borderColor = Color.lerp(panelBg, Colors.white, 0.15) ?? const Color(0xFF334155);

    return Container(
      padding: EdgeInsets.symmetric(horizontal: isMobile ? 4 : 12, vertical: 4),
      decoration: BoxDecoration(
        color: colorFromHex(appThemeColors['bg']!),
        border: Border(bottom: BorderSide(color: borderColor)),
      ),
      child: Row(
        children: [
          // Back
          IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white70, size: 18),
            onPressed: () => _goBack(context, ref),
            tooltip: 'Back',
            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
            padding: EdgeInsets.zero,
          ),

          // Title (کوتاه‌تر در موبایل)
          if (!isMobile)
            Flexible(
              child: Text(page.title,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w600),
                  overflow: TextOverflow.ellipsis),
            ),

          // Design/View toggle
          if (user.role.canDesign)
            Padding(
              padding: const EdgeInsets.only(left: 4),
              child: isMobile
                  ? IconButton(
                      onPressed: () => ref
                          .read(designModeProvider.notifier)
                          .state = !designMode,
                      icon: Icon(designMode ? Icons.visibility : Icons.build,
                          size: 18,
                          color: designMode ? Colors.orange : Colors.white70),
                      tooltip: designMode ? 'View' : 'Design',
                      constraints:
                          const BoxConstraints(minWidth: 36, minHeight: 36),
                      padding: EdgeInsets.zero,
                    )
                  : ElevatedButton.icon(
                      onPressed: () => ref
                          .read(designModeProvider.notifier)
                          .state = !designMode,
                      icon: Icon(designMode ? Icons.visibility : Icons.build,
                          size: 14),
                      label: Text(designMode ? 'View' : 'Design',
                          style: const TextStyle(fontSize: 11)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor:
                            designMode ? Colors.orange : Colors.grey[700],
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        minimumSize: Size.zero,
                      ),
                    ),
            ),

          // 🎯 Zoom Controls
          if (designMode || !isMobile) ...[
            const SizedBox(width: 4),
            _toolbarIcon(Icons.zoom_in, 'Zoom In', _zoomIn, isMobile: isMobile),
            _toolbarIcon(Icons.zoom_out, 'Zoom Out', _zoomOut, isMobile: isMobile),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: const Color(0xFF1E293B),
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: const Color(0xFF334155)),
              ),
              child: Text(
                '${(_canvasScale * 100).round()}%',
                style: const TextStyle(color: Colors.white70, fontSize: 10, fontFamily: 'monospace'),
              ),
            ),
            _toolbarIcon(Icons.fit_screen, 'Fit to Screen', _zoomToFit, isMobile: isMobile),
          ],

          const Spacer(),

          // ❤️ Heartbeat / Connection Status
          if (!isMobile)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Tooltip(
                  message: _wsConnecting
                      ? 'Connecting...'
                      : (_wsConnected
                          ? 'WebSocket Connected'
                          : (_wsError ?? 'Disconnected')),
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _wsConnecting
                          ? Colors.amber
                          : (_wsConnected
                              ? Colors.green
                              : Colors.red),
                      boxShadow: [
                        BoxShadow(
                          color: (_wsConnecting
                                  ? Colors.amber
                                  : (_wsConnected ? Colors.green : Colors.red))
                              .withValues(alpha: 0.5),
                          blurRadius: 4,
                          spreadRadius: 1,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  _wsConnecting
                      ? 'CONNECTING'
                      : (_wsConnected
                          ? 'CONNECTED'
                          : 'DISCONNECTED'),
                  style: TextStyle(
                    color: _wsConnecting
                        ? Colors.amber
                        : (_wsConnected ? Colors.green : Colors.red.shade300),
                    fontSize: 9,
                    fontFamily: 'monospace',
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                    width: 4,
                    height: 4,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.3),
                    )),
                const SizedBox(width: 8),
                // Simulation toggle
                Tooltip(
                  message: 'Toggle Data Simulation',
                  child: GestureDetector(
                    onTap: () {
                      final config = ref.read(serverConfigProvider);
                      try {
                        ref.read(serverConfigProvider.notifier).toggleSimulation(!config.simulationEnabled);
                      } catch (e) {
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Simulation toggle error: $e'), backgroundColor: Colors.red));
                        }
                      }
                    },
                    child: Consumer(builder: (ctx, ref, _) {
                      final simOn = ref.watch(serverConfigProvider).simulationEnabled;
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: simOn ? Colors.green.withValues(alpha: 0.2) : Colors.grey.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: simOn ? Colors.green : Colors.grey, width: 1),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.memory, size: 10,
                              color: simOn ? Colors.green : Colors.grey),
                            const SizedBox(width: 3),
                            Text(
                              simOn ? 'SIM' : 'OFF',
                              style: TextStyle(
                                fontSize: 8, fontFamily: 'monospace',
                                fontWeight: FontWeight.bold,
                                color: simOn ? Colors.green : Colors.grey,
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ),
                ),
                const SizedBox(width: 4),
                Text(_timeString(serverTime),
                    style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.5),
                        fontSize: 10,
                        fontFamily: 'monospace')),
              ],
            ),

          // Reports
          _toolbarIcon(Icons.analytics, 'Reports', () {
            Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => ReportScreen(pageId: page.id)));
          }, isMobile: isMobile),

          // 🖼 Export buttons
          if (_isExporting)
            const Padding(
              padding: EdgeInsets.only(left: 4),
              child: SizedBox(
                width: 16, height: 16,
                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.cyan),
              ),
            )
          else ...[
            _toolbarIcon(Icons.image, 'Export Viewports', _exportPng,
                color: Colors.cyan, isMobile: isMobile),
            _toolbarIcon(Icons.photo_size_select_large, 'Export Full Canvas', _exportFullCanvasPng,
                color: Colors.teal, isMobile: isMobile),
            _toolbarIcon(Icons.picture_as_pdf, 'Export as PDF', _exportPdf,
                color: Colors.red.shade300, isMobile: isMobile),
            _toolbarIcon(Icons.file_download, 'Export as JSON', _exportJson,
                color: Colors.amber, isMobile: isMobile),
          ],

          // 🎯 Layer Panel Toggle (Design Mode)
          if (designMode)
            _toolbarIcon(
              Icons.layers,
              'Layers (Z-Order)',
              () => setState(() => _showLayerPanel = !_showLayerPanel),
              color: _showLayerPanel ? Colors.cyan : null,
              isMobile: isMobile,
            ),

          // Undo/Redo
          if (designMode) ...[
            _toolbarIcon(Icons.undo, 'Undo', () {
              final data = ref.read(undoRedoProvider.notifier).undo();
              if (data != null) {
                final widgets =
                    data.map((j) => ScadaWidget.fromJson(j)).toList();
                final p = ref.read(currentPageProvider);
                if (p != null) {
                  ref
                      .read(currentPageProvider.notifier)
                      .updatePage(p.copyWith(widgets: widgets));
                }
              }
            }, isMobile: isMobile),
            _toolbarIcon(Icons.redo, 'Redo', () {
              final data = ref.read(undoRedoProvider.notifier).redo();
              if (data != null) {
                final widgets =
                    data.map((j) => ScadaWidget.fromJson(j)).toList();
                final p = ref.read(currentPageProvider);
                if (p != null) {
                  ref
                      .read(currentPageProvider.notifier)
                      .updatePage(p.copyWith(widgets: widgets));
                }
              }
            }, isMobile: isMobile),
          ],

          // Grid toggle
          if (designMode)
            _toolbarIcon(
              ref.watch(gridEnabledProvider) ? Icons.grid_on : Icons.grid_off,
              'Grid',
              () => ref.read(gridEnabledProvider.notifier).state =
                  !ref.read(gridEnabledProvider),
              isMobile: isMobile,
            ),

          // Smart Guides toggle
          if (designMode)
            _toolbarIcon(
              Icons.straighten,
              ref.watch(smartGuidesEnabledProvider)
                  ? 'Guides ON'
                  : 'Guides OFF',
              () => ref.read(smartGuidesEnabledProvider.notifier).state =
                  !ref.read(smartGuidesEnabledProvider),
              color:
                  ref.watch(smartGuidesEnabledProvider) ? Colors.green : null,
              isMobile: isMobile,
            ),

          // 🎯 Align/Distribute tools (only in Design Mode with multi-select active)
          if (designMode && ref.watch(multiSelectModeProvider) && ref.watch(multiSelectedIdsProvider).length > 1) ...[
            const SizedBox(width: 4),
            Container(width: 1, height: 20, color: const Color(0xFF334155)),
            const SizedBox(width: 4),
            _toolbarIcon(Icons.align_horizontal_left, 'Align Left',
                () => _alignWidgets(ref, 'horizontal', 'start'), isMobile: isMobile),
            _toolbarIcon(Icons.align_horizontal_center, 'Align Center',
                () => _alignWidgets(ref, 'horizontal', 'center'), isMobile: isMobile),
            _toolbarIcon(Icons.align_horizontal_right, 'Align Right',
                () => _alignWidgets(ref, 'horizontal', 'end'), isMobile: isMobile),
            _toolbarIcon(Icons.align_vertical_top, 'Align Top',
                () => _alignWidgets(ref, 'vertical', 'start'), isMobile: isMobile),
            _toolbarIcon(Icons.align_vertical_center, 'Align Middle',
                () => _alignWidgets(ref, 'vertical', 'center'), isMobile: isMobile),
            _toolbarIcon(Icons.align_vertical_bottom, 'Align Bottom',
                () => _alignWidgets(ref, 'vertical', 'end'), isMobile: isMobile),
            const SizedBox(width: 2),
            Container(width: 1, height: 20, color: const Color(0xFF334155)),
            _toolbarIcon(Icons.space_bar, 'Distribute Horizontally',
                () => _distributeWidgets(ref, 'horizontal'), isMobile: isMobile),
            _toolbarIcon(Icons.vertical_distribute, 'Distribute Vertically',
                () => _distributeWidgets(ref, 'vertical'), isMobile: isMobile),
            const SizedBox(width: 4),
          ],

          // Save
          if (designMode)
            _toolbarIcon(Icons.settings, 'Page Settings (BG, Size)',
                () => _showPageSettings(context, ref),
                color: Colors.purple, isMobile: isMobile),
          if (designMode)
            _toolbarIcon(Icons.save, 'Save', () => _savePage(ref),
                color: Colors.green, isMobile: isMobile),

          // Alarm toggle
          _toolbarIcon(
            Icons.notifications,
            'Alarms',
            () => ref.read(panelsVisibleProvider.notifier).update(
                (s) => {...s, 'alarmPanel': !(s['alarmPanel'] ?? false)}),
            badge: unacknowledged,
            isMobile: isMobile,
          ),

          // Panels toggle
          if (designMode)
            _toolbarIcon(
                Icons.widgets,
                'Widgets',
                () => ref.read(panelsVisibleProvider.notifier).update((s) =>
                    {...s, 'widgetPalette': !(s['widgetPalette'] ?? false)}),
                isMobile: isMobile),
          if (designMode)
            _toolbarIcon(
                Icons.tune,
                'Props',
                () => ref.read(panelsVisibleProvider.notifier).update((s) =>
                    {...s, 'propertyPanel': !(s['propertyPanel'] ?? false)}),
                isMobile: isMobile),
        ],
      ),
    );
  }

  Widget _toolbarIcon(IconData icon, String tooltip, VoidCallback onPressed,
      {Color? color, int? badge, bool isMobile = false}) {
    return Padding(
      padding: const EdgeInsets.only(left: 2),
      child: Stack(
        children: [
          IconButton(
            onPressed: onPressed,
            icon: Icon(icon, size: 18, color: color ?? Colors.white70),
            tooltip: tooltip,
            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
            padding: EdgeInsets.zero,
          ),
          if (badge != null && badge > 0)
            Positioned(
              top: 2,
              right: 2,
              child: Container(
                padding: const EdgeInsets.all(2),
                constraints: const BoxConstraints(minWidth: 14),
                decoration: const BoxDecoration(
                    color: Colors.red, shape: BoxShape.circle),
                child: Text('$badge',
                    style: const TextStyle(fontSize: 8, color: Colors.white),
                    textAlign: TextAlign.center),
              ),
            ),
        ],
      ),
    );
  }

  double _snapToGrid(double value, double gridSize, bool enabled) {
    if (!enabled) return value;
    return (value / gridSize).round() * gridSize;
  }

  static const double _guideSnapThreshold = 5.0;

  SmartGuideLines _computeSmartGuides(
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

    // Canvas center
    if ((dragCx - canvasW / 2).abs() < _guideSnapThreshold) {
      cvLines.add(canvasW / 2);
    }
    if ((dragCy - canvasH / 2).abs() < _guideSnapThreshold) {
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

      // Left edges
      if ((dragL - oL).abs() < _guideSnapThreshold) vLines.add(oL);
      // Right edges
      if ((dragR - oR).abs() < _guideSnapThreshold) vLines.add(oR);
      // Left to Right
      if ((dragL - oR).abs() < _guideSnapThreshold) vLines.add(oR);
      // Right to Left
      if ((dragR - oL).abs() < _guideSnapThreshold) vLines.add(oL);
      // Center X
      if ((dragCx - oCx).abs() < _guideSnapThreshold) cvLines.add(oCx);

      // Top edges
      if ((dragT - oT).abs() < _guideSnapThreshold) hLines.add(oT);
      // Bottom edges
      if ((dragB - oB).abs() < _guideSnapThreshold) hLines.add(oB);
      // Top to Bottom
      if ((dragT - oB).abs() < _guideSnapThreshold) hLines.add(oB);
      // Bottom to Top
      if ((dragB - oT).abs() < _guideSnapThreshold) hLines.add(oT);
      // Center Y
      if ((dragCy - oCy).abs() < _guideSnapThreshold) chLines.add(oCy);
    }

    return SmartGuideLines(
      verticalLines: vLines.toSet().toList(),
      horizontalLines: hLines.toSet().toList(),
      centerVertical: cvLines.toSet().toList(),
      centerHorizontal: chLines.toSet().toList(),
    );
  }

  (double, double) _snapToGuides(
      SmartGuideLines guides, ScadaWidget w, double x, double y) {
    var nx = x;
    var ny = y;
    final cx = x + w.width / 2;
    final cy = y + w.height / 2;

    for (final gx in guides.verticalLines) {
      if ((x - gx).abs() < _guideSnapThreshold) nx = gx;
      if ((x + w.width - gx).abs() < _guideSnapThreshold) nx = gx - w.width;
    }
    for (final gx in guides.centerVertical) {
      if ((cx - gx).abs() < _guideSnapThreshold) nx = gx - w.width / 2;
    }
    for (final gy in guides.horizontalLines) {
      if ((y - gy).abs() < _guideSnapThreshold) ny = gy;
      if ((y + w.height - gy).abs() < _guideSnapThreshold) ny = gy - w.height;
    }
    for (final gy in guides.centerHorizontal) {
      if ((cy - gy).abs() < _guideSnapThreshold) ny = gy - w.height / 2;
    }
    return (nx, ny);
  }

  Widget _buildCanvas(BuildContext context, WidgetRef ref, ScadaPage page,
      bool designMode, Map<String, bool> panels) {
    final selectedPaletteType = ref.watch(selectedPaletteTypeProvider);
    final gridEnabled = ref.watch(gridEnabledProvider);
    final gridSize = ref.watch(gridSizeProvider);
    final snapEnabled = ref.watch(snapToGridProvider);

    return Container(
      color: colorFromHex(page.backgroundColor),
      child: Stack(
        children: [
          // 🖼 RepaintBoundary for screenshot export (background + grid + widgets)
          RepaintBoundary(
            key: _repaintBoundaryKey,
            child: Stack(
              children: [
                // Background image if set
                if (page.backgroundImage != null)
                  Positioned.fill(
                    child: Image.network(page.backgroundImage!, fit: BoxFit.cover),
                  ),
                // Grid overlay
                if (designMode && gridEnabled)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: CustomPaint(
                        painter: _GridPainter(gridSize),
                      ),
                    ),
                  ),
                // Canvas content with Zoom/Pan
                MouseRegion(
                  onHover: (event) {
                    _lastCanvasMousePos = event.position;
                  },
                  child: RawKeyboardListener(
            focusNode: _panFocusNode,
            autofocus: true,
            onKey: (event) {
              if (!designMode) return;
              final isDown = event is RawKeyDownEvent;
              final isMod = event.isControlPressed || event.isMetaPressed;

              // Space → Pan mode
              if (event.logicalKey == LogicalKeyboardKey.space) {
                if (isDown && !_spaceHeld) {
                  setState(() => _spaceHeld = true);
                } else if (event is RawKeyUpEvent && _spaceHeld) {
                  setState(() => _spaceHeld = false);
                }
                return;
              }

              if (!isDown) return;

              if (isMod && event.logicalKey == LogicalKeyboardKey.keyD) {
                _duplicateWidget(ref);
              } else if (isMod && event.logicalKey == LogicalKeyboardKey.keyC) {
                // Save to clipboard without duplicating
                final selId = ref.read(selectedWidgetIdProvider);
                final selPage = ref.read(currentPageProvider);
                if (selId != null && selPage != null) {
                  final ci = selPage.widgets.indexWhere((w) => w.id == selId);
                  if (ci != -1) {
                    _copiedWidgetJson = selPage.widgets[ci].toJson();
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Copied'), duration: Duration(seconds: 1)),
                      );
                    }
                  }
                }
              } else if (isMod && event.logicalKey == LogicalKeyboardKey.keyV) {
                _pasteWidget(ref);
              } else if (isMod && event.logicalKey == LogicalKeyboardKey.keyA) {
                _selectAllWidgets(ref);
              } else if (event.logicalKey == LogicalKeyboardKey.delete ||
                         event.logicalKey == LogicalKeyboardKey.backspace) {
                _deleteWidget(ref);
              } else if (isMod && event.logicalKey == LogicalKeyboardKey.keyS) {
                _savePage(ref);
              }
            },
            child: MouseRegion(
              cursor: (designMode && _spaceHeld)
                  ? SystemMouseCursors.move
                  : SystemMouseCursors.basic,
              child: InteractiveViewer(
                transformationController: _transformController,
                minScale: 0.1,
                maxScale: 5.0,
                constrained: false,
                panEnabled: !designMode || _spaceHeld,
                scaleEnabled: true,
                boundaryMargin: const EdgeInsets.all(double.infinity),
                onInteractionUpdate: (details) {
                  setState(() {
                    _canvasScale = _transformController.value.getMaxScaleOnAxis();
                  });
                },
                child: GestureDetector(
              onTapUp: (details) {
                if (!designMode) return;

                // اگر ویجتی از palette انتخاب شده، اینجا قرار بده
                if (selectedPaletteType != null) {
                  final renderBox = _canvasKey.currentContext
                      ?.findRenderObject() as RenderBox?;
                  if (renderBox != null) {
                    final local =
                        renderBox.globalToLocal(details.globalPosition);
                    _addWidget(ref, selectedPaletteType, local.dx, local.dy);
                  }
                  return;
                }

                // Deselect only if tapping on empty canvas (not on any widget)
                final renderBox = _canvasKey.currentContext
                    ?.findRenderObject() as RenderBox?;
                if (renderBox != null) {
                  final local = renderBox.globalToLocal(details.globalPosition);
                  bool onWidget = false;
                  for (final w in page.widgets) {
                    if (local.dx >= w.x && local.dx <= w.x + w.width &&
                        local.dy >= w.y && local.dy <= w.y + w.height) {
                      onWidget = true;
                      break;
                    }
                  }
                  if (!onWidget) {
                    ref.read(selectedWidgetIdProvider.notifier).state = null;
                  }
                }
              },
              child: DragTarget<WidgetType>(
                onAcceptWithDetails: (details) {
                  final type = details.data;
                  final renderBox = _canvasKey.currentContext
                      ?.findRenderObject() as RenderBox?;
                  if (renderBox != null) {
                    final local = renderBox.globalToLocal(details.offset);
                    _addWidget(ref, type, local.dx, local.dy);
                  }
                },
                builder: (context, candidateData, rejectedData) {
                  return RepaintBoundary(
                    key: _fullCanvasRepaintKey,
                    child: Container(
                    key: _canvasKey,
                    width: math.max(
                        page.width, MediaQuery.of(context).size.width),
                    height: math.max(
                        page.height, MediaQuery.of(context).size.height),
                    decoration: BoxDecoration(
                      border: designMode
                          ? Border.all(
                              color: selectedPaletteType != null
                                  ? Colors.blue.withValues(alpha: 0.4)
                                  : Colors.blue.withValues(alpha: 0.2),
                              width: selectedPaletteType != null ? 2 : 1,
                            )
                          : null,
                    ),
                    child: Stack(
                      children: [
                        // Include background + grid in full canvas export
                        if (page.backgroundImage != null)
                          Positioned.fill(
                            child: Image.network(page.backgroundImage!, fit: BoxFit.cover, gaplessPlayback: true),
                          ),
                        if (designMode && gridEnabled)
                          Positioned.fill(
                            child: IgnorePointer(
                              child: CustomPaint(
                                painter: _GridPainter(gridSize),
                              ),
                            ),
                          ),
                        // Widgets
                        ...(List.from(page.widgets)
                              ..sort((a, b) => (a.zOrder).compareTo(b.zOrder)))
                            .map((widget) {
                          return _buildWidget(
                              widget as ScadaWidget, ref, designMode);
                        }),
                      ],
                    ),
                  ),
                );
                },
              ),
            ),
          ),
        ),
      ),
    ),
  ],
),
),

          // Smart Guide Lines overlay
          if (designMode)
            Consumer(builder: (ctx, ref, _) {
              final guides = ref.watch(activeGuidesProvider);
              if (!guides.hasAny) return const SizedBox.shrink();
              return Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(painter: _SmartGuidesPainter(guides)),
                ),
              );
            }),

          // پیام بالای صفحه وقتی ویجت از palette انتخاب شده
          if (designMode && selectedPaletteType != null)
            Positioned(
              top: 12,
              left: 0,
              right: 0,
              child: Center(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.blue.withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                          color: Colors.black.withValues(alpha: 0.3), blurRadius: 8),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.push_pin, color: Colors.white, size: 14),
                      const SizedBox(width: 6),
                      Text(
                        'Tap to place: ${selectedPaletteType.label}',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w500),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: () => ref
                            .read(selectedPaletteTypeProvider.notifier)
                            .state = null,
                        child: Container(
                          padding: const EdgeInsets.all(2),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.close,
                              color: Colors.white, size: 14),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          // راهنمای صفحه خالی
          if (designMode && page.widgets.isEmpty)
            Center(
              child: IgnorePointer(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text('🎨', style: TextStyle(fontSize: 48)),
                    const SizedBox(height: 16),
                    Text(
                      selectedPaletteType != null
                          ? 'Now tap anywhere to place ${selectedPaletteType.label}'
                          : 'Select a widget from the panel,\nthen tap here to place it',
                      style:
                          const TextStyle(color: Colors.white38, fontSize: 16),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Or drag & drop widgets on desktop',
                      style: TextStyle(color: Colors.white24, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),

          // 🔔 Alarm Notification Banner
          if (_showAlarmBanner)
            Positioned(
              top: 8,
              left: 0,
              right: 0,
              child: Center(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: _lastAlarmType.contains('high')
                        ? Colors.red.shade800.withValues(alpha: 0.9)
                        : Colors.orange.shade800.withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: _lastAlarmType.contains('high')
                          ? Colors.red.shade400
                          : Colors.orange.shade400,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.4),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.warning_amber, color: Colors.white, size: 16),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          _lastAlarmMessage,
                          style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w500),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: () {
                          setState(() => _showAlarmBanner = false);
                          _alarmBannerTimer?.cancel();
                        },
                        child: Container(
                          padding: const EdgeInsets.all(2),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.close, color: Colors.white, size: 12),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          // 🖐 Space+Pan indicator
          if (designMode && _spaceHeld)
            Positioned(
              bottom: 8,
              left: 0,
              right: 0,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFF3B82F6).withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.blue.shade300, width: 1),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.blue.withValues(alpha: 0.3),
                        blurRadius: 8,
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.open_with, color: Colors.white, size: 14),
                      const SizedBox(width: 6),
                      Text(
                        'Pan Mode — Drag to navigate',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.9),
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Text(
                          'Space',
                          style: TextStyle(color: Colors.white, fontSize: 9, fontFamily: 'monospace'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          // 🎯 Layer / Z-Order Panel
          if (designMode && _showLayerPanel)
            Positioned(
              right: 8,
              bottom: 8,
              width: 240,
              height: 300,
              child: _buildLayerPanel(context, ref, page),
            ),
        ],
      ),
    );
  }

  // ============ LAYER / Z-ORDER PANEL ============

  Widget _buildLayerPanel(BuildContext context, WidgetRef ref, ScadaPage page) {
    // Sort widgets by Z order (ascending = back to front)
    final sortedWidgets = List<ScadaWidget>.from(page.widgets)
      ..sort((a, b) => a.zOrder.compareTo(b.zOrder));

    final selectedId = ref.watch(selectedWidgetIdProvider);
    final maxZ = sortedWidgets.isEmpty ? 0 : sortedWidgets.last.zOrder;

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF334155)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.4),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          // Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: Color(0xFF334155))),
            ),
            child: Row(
              children: [
                const Icon(Icons.layers, color: Colors.cyan, size: 14),
                const SizedBox(width: 6),
                const Text('Layers',
                    style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
                const Spacer(),
                Text('${sortedWidgets.length} items',
                    style: TextStyle(color: Colors.white.withValues(alpha: 0.4), fontSize: 9)),
                const SizedBox(width: 4),
                GestureDetector(
                  onTap: () => setState(() => _showLayerPanel = false),
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.close, color: Colors.white54, size: 12),
                  ),
                ),
              ],
            ),
          ),
          // List
          Expanded(
            child: sortedWidgets.isEmpty
                ? const Center(
                    child: Text('No widgets',
                        style: TextStyle(color: Color(0xFF64748B), fontSize: 11)),
                  )
                : ListView.separated(
                    itemCount: sortedWidgets.length,
                    separatorBuilder: (_, __) => const Divider(height: 1, color: Color(0xFF334155)),
                    itemBuilder: (ctx, i) {
                      final w = sortedWidgets[sortedWidgets.length - 1 - i]; // top layer first
                      final isSelected = w.id == selectedId;
                      return InkWell(
                        onTap: () {
                          ref.read(selectedWidgetIdProvider.notifier).state = w.id;
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                          color: isSelected
                              ? const Color(0xFF3B82F6).withValues(alpha: 0.2)
                              : null,
                          child: Row(
                            children: [
                              // Z-order index badge
                              Container(
                                width: 20,
                                height: 20,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? const Color(0xFF3B82F6).withValues(alpha: 0.3)
                                      : Colors.white.withValues(alpha: 0.05),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  '${w.zOrder}',
                                  style: TextStyle(
                                    color: isSelected ? Colors.blue.shade300 : Colors.white54,
                                    fontSize: 9,
                                    fontFamily: 'monospace',
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              // Icon + Label
                              Expanded(
                                child: Text(
                                  w.label,
                                  style: TextStyle(
                                    color: isSelected ? Colors.white : Colors.white70,
                                    fontSize: 11,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              // Z-order controls
                              if (isSelected) ...[
                                _layerBtn(Icons.vertical_align_top, 'Bring to Front', () {
                                  ref.read(currentPageProvider.notifier).updateWidget(
                                    w.copyWith(zOrder: maxZ + 1),
                                  );
                                  _pushUndo(ref);
                                }),
                                _layerBtn(Icons.keyboard_arrow_up, 'Bring Forward', () {
                                  ref.read(currentPageProvider.notifier).updateWidget(
                                    w.copyWith(zOrder: w.zOrder + 1),
                                  );
                                  _pushUndo(ref);
                                }),
                                _layerBtn(Icons.keyboard_arrow_down, 'Send Backward', () {
                                  ref.read(currentPageProvider.notifier).updateWidget(
                                    w.copyWith(zOrder: math.max(0, w.zOrder - 1)),
                                  );
                                  _pushUndo(ref);
                                }),
                                _layerBtn(Icons.vertical_align_bottom, 'Send to Back', () {
                                  ref.read(currentPageProvider.notifier).updateWidget(
                                    w.copyWith(zOrder: 0),
                                  );
                                  _pushUndo(ref);
                                }),
                              ],
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  /// نمایش منوی راست‌کلیک برای ویجت
  void _showWidgetContextMenu(
      BuildContext context, WidgetRef ref, ScadaWidget widget, Offset position) {
    final page = ref.read(currentPageProvider);
    if (page == null) return;
    final maxZ = page.widgets.fold<int>(0, (max, w) => w.zOrder > max ? w.zOrder : max);

    showMenu<String>(
      context: context,
      position: RelativeRect.fromLTRB(position.dx, position.dy, position.dx + 1, position.dy + 1),
      color: const Color(0xFF1E293B),
      elevation: 8,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: Color(0xFF334155)),
      ),
      items: [
        const PopupMenuItem(value: 'copy', child: _ContextMenuItem(icon: Icons.copy, label: 'Copy', shortcut: 'Ctrl+C')),
        const PopupMenuItem(value: 'duplicate', child: _ContextMenuItem(icon: Icons.content_copy, label: 'Duplicate', shortcut: 'Ctrl+D')),
        const PopupMenuItem(value: 'paste', child: _ContextMenuItem(icon: Icons.paste, label: 'Paste', shortcut: 'Ctrl+V')),
        const PopupMenuDivider(height: 1),
        const PopupMenuItem(value: 'cut', child: _ContextMenuItem(icon: Icons.cut, label: 'Cut', shortcut: 'Ctrl+X')),
        const PopupMenuItem(value: 'delete', child: _ContextMenuItem(icon: Icons.delete, label: 'Delete', shortcut: 'Del', color: Colors.redAccent)),
        const PopupMenuDivider(height: 1),
        PopupMenuItem(
          value: 'lock',
          child: _ContextMenuItem(
            icon: widget.locked ? Icons.lock_open : Icons.lock,
            label: widget.locked ? 'Unlock' : 'Lock',
            shortcut: '',
          ),
        ),
        const PopupMenuDivider(height: 1),
        const PopupMenuItem(value: 'forward', child: _ContextMenuItem(icon: Icons.arrow_upward, label: 'Bring Forward')),
        const PopupMenuItem(value: 'backward', child: _ContextMenuItem(icon: Icons.arrow_downward, label: 'Send Backward')),
        const PopupMenuItem(value: 'front', child: _ContextMenuItem(icon: Icons.vertical_align_top, label: 'Bring to Front')),
        const PopupMenuItem(value: 'back', child: _ContextMenuItem(icon: Icons.vertical_align_bottom, label: 'Send to Back')),
        const PopupMenuDivider(height: 1),
        const PopupMenuItem(value: 'properties', child: _ContextMenuItem(icon: Icons.tune, label: 'Properties')),
      ],
    ).then((value) {
      if (value == null || !mounted) return;
      switch (value) {
        case 'copy':
          _copyWidget(ref);
          break;
        case 'duplicate':
          _duplicateWidget(ref);
          break;
        case 'paste':
          _pasteWidget(ref);
          break;
        case 'cut':
          _cutWidget(ref);
          break;
        case 'delete':
          _deleteWidget(ref);
          break;
        case 'lock':
          ref.read(currentPageProvider.notifier).updateWidget(
            widget.copyWith(locked: !widget.locked),
          );
          _pushUndo(ref);
          break;
        case 'forward':
          ref.read(currentPageProvider.notifier).updateWidget(
            widget.copyWith(zOrder: widget.zOrder + 1),
          );
          _pushUndo(ref);
          break;
        case 'backward':
          ref.read(currentPageProvider.notifier).updateWidget(
            widget.copyWith(zOrder: math.max(0, widget.zOrder - 1)),
          );
          _pushUndo(ref);
          break;
        case 'front':
          ref.read(currentPageProvider.notifier).updateWidget(
            widget.copyWith(zOrder: maxZ + 1),
          );
          _pushUndo(ref);
          break;
        case 'back':
          ref.read(currentPageProvider.notifier).updateWidget(
            widget.copyWith(zOrder: 0),
          );
          _pushUndo(ref);
          break;
        case 'properties':
          ref.read(panelsVisibleProvider.notifier).update((s) => {...s, 'propertyPanel': true});
          break;
      }
    });
  }

  void _cutWidget(WidgetRef ref) {
    _copyWidget(ref);
    _deleteWidget(ref);
  }

  Widget _layerBtn(IconData icon, String tooltip, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(left: 2),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(3),
          ),
          child: Icon(icon, size: 12, color: Colors.white54),
        ),
      ),
    );
  }

  Widget _buildWidget(ScadaWidget widget, WidgetRef ref, bool designMode) {
    final selectedId = ref.watch(selectedWidgetIdProvider);
    final selectedPaletteType = ref.watch(selectedPaletteTypeProvider);
    final multiMode = ref.watch(multiSelectModeProvider);
    final multiIds = ref.watch(multiSelectedIdsProvider);
    final isSelected = selectedId == widget.id;
    final isMultiSelected = multiMode && multiIds.contains(widget.id);

    // فضای اضافی برای دستگیره‌ها
    const double handleOverflow = 22.0;
    // ارتفاع نوار اکشن
    const double actionBarH = 44.0;

    return Positioned(
      // موقعیت شامل فضای دستگیره
      left: widget.x - handleOverflow,
      top: widget.y - handleOverflow,
      width: widget.width + handleOverflow * 2,
      height: widget.height +
          handleOverflow * 2 +
          (designMode && isSelected ? actionBarH : 0),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // ─── لایه 1: محتوای ویجت + درگ ───
          Positioned(
            left: handleOverflow,
            top: handleOverflow,
            width: widget.width,
            height: widget.height,
            child: Listener(  //response to common pointer events
              behavior: HitTestBehavior.opaque,
              onPointerDown: (event) {
                if (!designMode || selectedPaletteType != null) return;
                if (_isResizing) return;

                // Multi-select
                if (multiMode) {
                  final ids =
                      Set<String>.from(ref.read(multiSelectedIdsProvider));
                  if (ids.contains(widget.id)) {
                    ids.remove(widget.id);
                  } else {
                    ids.add(widget.id);
                  }
                  ref.read(multiSelectedIdsProvider.notifier).state = ids;
                  return;
                }

                // انتخاب ویجت
                ref.read(selectedWidgetIdProvider.notifier).state = widget.id;

                if (widget.locked) return;

                // Multi-select drag: ذخیره موقعیت شروع همه ویجت‌های انتخاب شده
                final page = ref.read(currentPageProvider);
                if (multiMode && page != null) {
                  final starts = <String, ({double x, double y})>{};
                  for (final wid in multiIds) {
                    final idx = page.widgets.indexWhere((w) => w.id == wid);
                    if (idx != -1) {
                      starts[wid] = (x: page.widgets[idx].x, y: page.widgets[idx].y);
                    }
                  }
                  _multiDragStarts = starts;
                }

                // شروع درگ
                setState(() {
                  _draggingWidgetId = widget.id;
                  _pointerStartGlobal = event.position;
                  _widgetStartX = widget.x;
                  _widgetStartY = widget.y;
                });
              },
              onPointerMove: (event) {
                if (_draggingWidgetId != widget.id ||
                    _pointerStartGlobal == null ||
                    _isResizing) {
                  return;
                }

                final delta = event.position - _pointerStartGlobal!;

                // Multi-select drag: حرکت همه ویجت‌های انتخاب شده
                final isMulti = ref.read(multiSelectModeProvider) && _multiDragStarts.isNotEmpty;
                if (isMulti) {
                  final page2 = ref.read(currentPageProvider);
                  if (page2 != null) {
                    for (final entry in _multiDragStarts.entries) {
                      final wid = entry.key;
                      final start = entry.value;
                      final idx = page2.widgets.indexWhere((w) => w.id == wid);
                      if (idx == -1) continue;
                      var nx = start.x + delta.dx;
                      var ny = start.y + delta.dy;
                      if (ref.read(snapToGridProvider) && ref.read(gridEnabledProvider)) {
                        final grid = ref.read(gridSizeProvider);
                        nx = (nx / grid).round() * grid.toDouble();
                        ny = (ny / grid).round() * grid.toDouble();
                      }
                      ref.read(currentPageProvider.notifier).updateWidget(
                        page2.widgets[idx].copyWith(
                          x: math.max(0.0, nx),
                          y: math.max(0.0, ny),
                        ),
                      );
                    }
                  }
                  return; // Multi-select done
                }

                // Single drag (original logic)
                var newX = _widgetStartX + delta.dx;
                var newY = _widgetStartY + delta.dy;

                // Snap to grid
                if (ref.read(snapToGridProvider) &&
                    ref.read(gridEnabledProvider)) {
                  final grid = ref.read(gridSizeProvider);
                  newX = (newX / grid).round() * grid.toDouble();
                  newY = (newY / grid).round() * grid.toDouble();
                }

                newX = math.max(0.0, newX);
                newY = math.max(0.0, newY);

                // ✅ Smart Guides حین درگ
                if (ref.read(smartGuidesEnabledProvider)) {
                  final tempWidget = widget.copyWith(x: newX, y: newY);
                  final guides =
                      _computeSmartGuides(ref, tempWidget, newX, newY);
                  final (sx, sy) =
                      _snapToGuides(guides, tempWidget, newX, newY);
                  newX = sx;
                  newY = sy;
                  ref.read(activeGuidesProvider.notifier).state = guides;
                }

                // فقط در صورت تغییر موقعیت آپدیت کن (جلوگیری از rebuildهای بی‌مورد)
                if ((widget.x - newX).abs() > 0.5 || (widget.y - newY).abs() > 0.5) {
                  try {
                    ref
                        .read(currentPageProvider.notifier)
                        .updateWidget(widget.copyWith(x: newX, y: newY));
                  } catch (_) {
                    // از lifecycle errors در حین درگ صرف‌نظر کن
                  }
                }
              },
              onPointerUp: (event) {
                if (_draggingWidgetId != widget.id) return;

                // پاک کردن guides
                ref.read(activeGuidesProvider.notifier).state =
                    const SmartGuideLines();

                // Multi-select: cleanup
                _multiDragStarts = {};

                // Undo
                final p = ref.read(currentPageProvider);
                if (p != null) {
                  ref
                      .read(undoRedoProvider.notifier)
                      .pushState(p.widgets.map((w) => w.toJson()).toList());
                }

                setState(() {
                  _draggingWidgetId = null;
                  _pointerStartGlobal = null;
                });
              },
              onPointerCancel: (_) {
                if (_draggingWidgetId == widget.id) {
                  ref.read(activeGuidesProvider.notifier).state =
                      const SmartGuideLines();
                  _multiDragStarts = {};
                  setState(() {
                    _draggingWidgetId = null;
                    _pointerStartGlobal = null;
                  });
                }
              },
              child: GestureDetector(
                onTap: () {
                  if (selectedPaletteType != null) return;
                  if (!designMode &&
                      widget.linkedPageId != null &&
                      widget.linkedPageId!.isNotEmpty) {
                    _navigateToPage(context, ref, widget.linkedPageId!);
                  }
                },
                onSecondaryTapDown: (details) {
                  if (!designMode || selectedPaletteType != null) return;
                  // Select widget on right-click
                  ref.read(selectedWidgetIdProvider.notifier).state = widget.id;
                  _showWidgetContextMenu(context, ref, widget, details.globalPosition);
                },
                child: Container(
                  decoration: isMultiSelected
                      ? BoxDecoration(
                          border: Border.all(color: Colors.orange, width: 2),
                          borderRadius: BorderRadius.circular(4),
                        )
                      : null,
                      //ساخت ویجت
                  child: ScadaWidgetView(
                    widget: widget,
                    designMode: designMode,
                    selected: isSelected,
                  ),
                ),
              ),
            ),
          ),

          // ─── لایه 2: دستگیره‌های Resize ───
          if (designMode && isSelected && !widget.locked)
            ..._buildResizeHandles(widget, ref, handleOverflow),

          // ─── لایه 3: نوار اکشن ───
          if (designMode && isSelected)
            Positioned(
              left: handleOverflow,
              top: handleOverflow + widget.height + 4,
              child: Container(
                height: 36,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFF1E293B),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFF475569)),
                  boxShadow: [
                    BoxShadow(
                        color: Colors.black.withValues(alpha: 0.4),
                        blurRadius: 8,
                        offset: const Offset(0, 2)),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _actionButton(Icons.copy, Colors.blue, 'Copy',
                        () => _copyWidget(ref)),
                    _actionButton(Icons.delete, Colors.red, 'Delete',
                        () => _deleteWidget(ref)),
                    _actionButton(Icons.tune, Colors.white70, 'Props', () {
                      ref
                          .read(panelsVisibleProvider.notifier)
                          .update((s) => {...s, 'propertyPanel': true});
                    }),
                    _actionButton(
                      widget.locked ? Icons.lock : Icons.lock_open,
                      widget.locked ? Colors.orange : Colors.white54,
                      widget.locked ? 'Unlock' : 'Lock',
                      () => ref.read(currentPageProvider.notifier).updateWidget(
                          widget.copyWith(locked: !widget.locked)),
                    ),
                    _actionButton(Icons.arrow_upward, Colors.white54, 'Forward',
                        () {
                      ref.read(currentPageProvider.notifier).updateWidget(
                          widget.copyWith(zOrder: widget.zOrder + 1));
                      _pushUndo(ref);
                    }),
                    _actionButton(Icons.arrow_downward, Colors.white54, 'Back',
                        () {
                      ref.read(currentPageProvider.notifier).updateWidget(widget
                          .copyWith(zOrder: math.max(0, widget.zOrder - 1)));
                      _pushUndo(ref);
                    }),
                    const SizedBox(width: 4),
                    Text('${widget.width.toInt()}×${widget.height.toInt()}',
                        style: const TextStyle(
                            color: Color(0xFF64748B), fontSize: 10)),
                    if (widget.locked)
                      const Padding(
                          padding: EdgeInsets.only(left: 2),
                          child:
                              Icon(Icons.lock, size: 10, color: Colors.orange)),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  List<Widget> _buildResizeHandles(
      ScadaWidget widget, WidgetRef ref, double offset) {
    const double visualSize = 20.0;
    const double touchSize = 40.0;

    final double w = widget.width;
    final double h = widget.height;

    Widget handle(String id, double cx, double cy) {
      return Positioned(
        left: offset + cx - touchSize / 2,
        top: offset + cy - touchSize / 2,
        child: MouseRegion(
          cursor: _resizeCursor(id),
          child: Listener(
            behavior: HitTestBehavior.opaque,

            onPointerDown: (event) {
              // ✅ فلگ resize → درگ غیرفعال
              setState(() => _isResizing = true);

              // ✅ ذخیره ابعاد اولیه ویجت
              _resizeData = ResizeData(
                widgetId: widget.id,
                handle: id,
                startX: widget.x,
                startY: widget.y,
                startW: widget.width,
                startH: widget.height,
              );

              // ✅ ذخیره موقعیت شروع pointer
              _resizePointerStart = event.position;
            },

            onPointerMove: (event) {
              if (_resizeData == null ||
                  _resizeData!.widgetId != widget.id ||
                  _resizePointerStart == null) {
                return;
              }

              // ✅ محاسبه مجموع تغییر از ابتدا (نه فقط یک فریم)
              final totalDx =
                  event.position.dx - _resizePointerStart!.dx;
              final totalDy =
                  event.position.dy - _resizePointerStart!.dy;

              // ✅ ارسال مجموع تغییر به _applyResize
              _applyResize(
                  ref, widget, _resizeData!, totalDx, totalDy);
            },

            onPointerUp: (_) {
              _resizeData = null;
              _resizePointerStart = null;
              setState(() => _isResizing = false);
              // Clear guide lines
              ref.read(activeGuidesProvider.notifier).state = const SmartGuideLines();

              // Undo
              final p = ref.read(currentPageProvider);
              if (p != null) {
                ref.read(undoRedoProvider.notifier).pushState(
                    p.widgets.map((w) => w.toJson()).toList());
              }
            },

            onPointerCancel: (_) {
              _resizeData = null;
              _resizePointerStart = null;
              setState(() => _isResizing = false);
              ref.read(activeGuidesProvider.notifier).state = const SmartGuideLines();
            },

            child: Container(
              width: touchSize,
              height: touchSize,
              alignment: Alignment.center,
              color: Colors.transparent,
              child: Container(
                width: visualSize,
                height: visualSize,
                decoration: BoxDecoration(
                  color: Colors.blue,
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: Colors.white, width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.5),
                      blurRadius: 4,
                      spreadRadius: 1,
                    ),
                  ],
                ),
                child: Icon(
                  _handleIcon(id),
                  size: 10,
                  color: Colors.white.withValues(alpha: 0.9),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return [
      handle('nw', 0, 0),
      handle('ne', w, 0),
      handle('sw', 0, h),
      handle('se', w, h),
      handle('n', w / 2, 0),
      handle('s', w / 2, h),
      handle('e', w, h / 2),
      handle('w', 0, h / 2),
    ];
  }

 MouseCursor _resizeCursor(String id) {
    switch (id) {
      case 'nw':
      case 'se':
        return SystemMouseCursors.resizeUpLeftDownRight;
      case 'ne':
      case 'sw':
        return SystemMouseCursors.resizeUpRightDownLeft;
      case 'n':
      case 's':
        return SystemMouseCursors.resizeUpDown;
      case 'e':
      case 'w':
        return SystemMouseCursors.resizeLeftRight;
      default:
        return SystemMouseCursors.precise;
    }
  }

  IconData _handleIcon(String id) {
    switch (id) {
      case 'nw':
        return Icons.north_west;
      case 'ne':
        return Icons.north_east;
      case 'sw':
        return Icons.south_west;
      case 'se':
        return Icons.south_east;
      case 'n':
        return Icons.expand_less;
      case 's':
        return Icons.expand_more;
      case 'e':
        return Icons.chevron_right;
      case 'w':
        return Icons.chevron_left;
      default:
        return Icons.open_with;
    }
  }


  Widget _actionButton(
      IconData icon, Color color, String tooltip, VoidCallback onTap) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        child: Container(
          padding: const EdgeInsets.all(6),
          child: Icon(icon, size: 18, color: color),
        ),
      ),
    );
  }

  // ============ ZOOM CONTROLS ============

  void _zoomIn() {
    final newScale = (_canvasScale * 1.25).clamp(0.1, 5.0);
    final s = MediaQuery.of(context).size;
    final cx = _lastCanvasMousePos?.dx ?? s.width / 2;
    final cy = _lastCanvasMousePos?.dy ?? s.height / 2;
    final matrix = _transformController.value.clone();
    matrix.translate(-cx, -cy);
    matrix.scale(newScale / _canvasScale, newScale / _canvasScale);
    matrix.translate(cx, cy);
    _transformController.value = matrix;
    setState(() => _canvasScale = newScale);
  }

  void _zoomOut() {
    final newScale = (_canvasScale / 1.25).clamp(0.1, 5.0);
    final s = MediaQuery.of(context).size;
    final cx = _lastCanvasMousePos?.dx ?? s.width / 2;
    final cy = _lastCanvasMousePos?.dy ?? s.height / 2;
    final matrix = _transformController.value.clone();
    matrix.translate(-cx, -cy);
    matrix.scale(newScale / _canvasScale, newScale / _canvasScale);
    matrix.translate(cx, cy);
    _transformController.value = matrix;
    setState(() => _canvasScale = newScale);
  }

  void _zoomToFit() {
    _transformController.value = Matrix4.identity();
    setState(() => _canvasScale = 1.0);
  }

  double _getScale(WidgetRef ref) => _canvasScale;

  void _applyResize(WidgetRef ref, ScadaWidget widget, ResizeData data,
      double dx, double dy) {
    String handle = data.handle;
    double newW = data.startW;
    double newH = data.startH;
    double newX = data.startX;
    double newY = data.startY;

    if (handle.contains('e')) newW = math.max(40, data.startW + dx);
    if (handle.contains('s')) newH = math.max(40, data.startH + dy);
    if (handle.contains('w')) {
      newW = math.max(40, data.startW - dx);
      newX = data.startX + dx;
    }
    if (handle.contains('n')) {
      newH = math.max(40, data.startH - dy);
      newY = data.startY + dy;
    }

    // ✅ Snap to Smart Guides during resize
    if (ref.read(smartGuidesEnabledProvider)) {
      final tempWidget = widget.copyWith(x: newX, y: newY, width: newW, height: newH);
      final guides = _computeSmartGuides(ref, tempWidget, newX, newY);
      final (sx, sy) = _snapToGuides(guides, tempWidget, newX, newY);
      newX = sx;
      newY = sy;
      ref.read(activeGuidesProvider.notifier).state = guides;
    }

    ref.read(currentPageProvider.notifier).updateWidget(
          widget.copyWith(x: newX, y: newY, width: newW, height: newH),
        );
  }

  // ============ ACTIONS ============
  void _addWidget(WidgetRef ref, WidgetType type, double x, double y) {
    final snap = ref.read(snapToGridProvider);
    final grid = ref.read(gridSizeProvider);
    final sx = _snapToGrid(x, grid, snap && ref.read(gridEnabledProvider));
    final sy = _snapToGrid(y, grid, snap && ref.read(gridEnabledProvider));

    final id = const Uuid().v4();
    final widget = _createWidget(id, type, sx, sy);
    ref.read(currentPageProvider.notifier).addWidget(widget);
    ref.read(selectedWidgetIdProvider.notifier).state = id;

    // Push undo state
    final page = ref.read(currentPageProvider);
    if (page != null) {
      ref
          .read(undoRedoProvider.notifier)
          .pushState(page.widgets.map((w) => w.toJson()).toList());
    }
  }

ScadaWidget _createWidget(String id, WidgetType type, double x, double y) {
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
  };
  final size = sizes[type]!;
  final unit = type == WidgetType.temperature
      ? '°C'
      : type == WidgetType.pressure
          ? 'kPa'
          : '';
  // ✅ مقدار اولیه برای پیش‌نمایش در حالت طراحی
  final double initialValue = _getPreviewValue(type);
  final bool initialBool = _getPreviewBool(type);
  return ScadaWidget(
    id: id,
    type: type,
    label: type.label,
    x: x,
    y: y,
    width: size['w']!,
    height: size['h']!,
    unit: unit,
    value: initialValue,     // ✅ مقدار اولیه ≠ 0
    boolValue: initialBool,  // ✅ حالت اولیه
  );
}

double _getPreviewValue(WidgetType type) {
  switch (type) {
    // Gauges & displays: 50% مقدار
    case WidgetType.gauge:
    case WidgetType.analogGauge:
    case WidgetType.pressure:
    case WidgetType.digitalDisplay:
    case WidgetType.slider:
    case WidgetType.statusIndicator:
    case WidgetType.calculated:
      return 50;
    // Tanks & bars: 65%
    case WidgetType.verticalTank:
    case WidgetType.horizontalTank:
    case WidgetType.verticalBar:
    case WidgetType.horizontalBar:
    case WidgetType.level:
      return 65;
    // Temperature: مقدار واقعی
    case WidgetType.temperature:
      return 45;
    // Fan/Motor: RPM
    case WidgetType.fan:
      return 1500;
    case WidgetType.motor:
      return 1;
    // Valves: باز
    case WidgetType.gateValve:
    case WidgetType.controlValve:
      return 100;
    // Switches/LEDs/Relays: روشن
    case WidgetType.switchWidget:
    case WidgetType.led:
    case WidgetType.ledDual:
    case WidgetType.relay:
      return 1;
    // Text displays
    case WidgetType.textDisplay:
      return 42;
    // Charts: dummy
    case WidgetType.graph:
    case WidgetType.chart:
    case WidgetType.trendChart:
    case WidgetType.spcChart:
      return 50;
    // Animated path
    case WidgetType.animatedPath:
      return 1;
    // Segment bars
    case WidgetType.singleSegmentBar:
      return 65;
    case WidgetType.batchSegmentBar:
      return 60;
    case WidgetType.singleIndicatorBar:
      return 70;
    case WidgetType.batchIndicatorBar:
      return 65;
    // Industrial
    case WidgetType.pump:
      return 1500;
    case WidgetType.compressor:
      return 1;
    case WidgetType.flowMeter:
      return 50;
    // Power
    case WidgetType.battery:
      return 75;
    case WidgetType.multiStateLed:
      return 1;
    case WidgetType.imageStateLed:
      return 1;
    // Vessels
    case WidgetType.cylinder:
      return 60;
    case WidgetType.siloHopper:
      return 55;
    // Charts
    case WidgetType.pieChart:
      return 50;
    case WidgetType.horizontalThermo:
      return 45;
    // Static widgets: بدون مقدار
    default:
      return 0;
  }
}
// ✅ تابع جدید — حالت bool اولیه
bool _getPreviewBool(WidgetType type) {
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

  void _copyWidget(WidgetRef ref) {
    final id = ref.read(selectedWidgetIdProvider);
    final page = ref.read(currentPageProvider);
    if (id == null || page == null) return;
    final original = page.widgets.firstWhere((w) => w.id == id);
    final newId = const Uuid().v4();
    final copy = original.copyWith(
      x: original.x + 30,
      y: original.y + 30,
      label: '${original.label} Copy',
    );
    // Need to change id
    final copied = ScadaWidget(
      id: newId,
      type: copy.type,
      label: copy.label,
      x: copy.x,
      y: copy.y,
      width: copy.width,
      height: copy.height,
      zero: copy.zero,
      span: copy.span,
      offset: copy.offset,
      multiplier: copy.multiplier,
      unit: copy.unit,
      value: copy.value,
      boolValue: copy.boolValue,
      currentState: copy.currentState,
      dataSource: copy.dataSource,
      alarm: copy.alarm,
      primaryColor: copy.primaryColor,
      secondaryColor: copy.secondaryColor,
      backgroundColor: copy.backgroundColor,
      textColor: copy.textColor,
      activeColor: copy.activeColor,
      inactiveColor: copy.inactiveColor,
      connectionStatus: copy.connectionStatus,
      animated: copy.animated,
    );
    copied.minValue = copy.minValue;
    copied.maxValue = copy.maxValue;

    ref.read(currentPageProvider.notifier).addWidget(copied);
    ref.read(selectedWidgetIdProvider.notifier).state = newId;
    _pushUndo(ref);
  }

  void _deleteWidget(WidgetRef ref) {
    final id = ref.read(selectedWidgetIdProvider);
    if (id == null) return;
    ref.read(currentPageProvider.notifier).removeWidget(id);
    ref.read(selectedWidgetIdProvider.notifier).state = null;
    _pushUndo(ref);
  }

  void _pushUndo(WidgetRef ref) {
    final p = ref.read(currentPageProvider);
    if (p != null) {
      ref
          .read(undoRedoProvider.notifier)
          .pushState(p.widgets.map((w) => w.toJson()).toList());
    }
  }

  void _duplicateWidget(WidgetRef ref) {
    final id = ref.read(selectedWidgetIdProvider);
    final page = ref.read(currentPageProvider);
    if (id == null || page == null) return;
    final idx = page.widgets.indexWhere((w) => w.id == id);
    if (idx == -1) return;
    final original = page.widgets[idx];
    final newId = const Uuid().v4();
    // Use existing _copyWidget logic: create new ScadaWidget from scratch
    // because copyWith doesn't support id parameter
    final copy = original.copyWith(
      x: original.x + 30,
      y: original.y + 30,
      label: '${original.label} Copy',
    );
    final copied = ScadaWidget(
      id: newId,
      type: copy.type,
      label: copy.label,
      x: copy.x,
      y: copy.y,
      width: copy.width,
      height: copy.height,
      zero: copy.zero,
      span: copy.span,
      offset: copy.offset,
      multiplier: copy.multiplier,
      unit: copy.unit,
      value: copy.value,
      boolValue: copy.boolValue,
      currentState: copy.currentState,
      dataSource: copy.dataSource,
      alarm: copy.alarm,
      primaryColor: copy.primaryColor,
      secondaryColor: copy.secondaryColor,
      backgroundColor: copy.backgroundColor,
      textColor: copy.textColor,
      activeColor: copy.activeColor,
      inactiveColor: copy.inactiveColor,
      connectionStatus: copy.connectionStatus,
      animated: copy.animated,
    );
    copied.minValue = copy.minValue;
    copied.maxValue = copy.maxValue;
    ref.read(currentPageProvider.notifier).addWidget(copied);
    ref.read(selectedWidgetIdProvider.notifier).state = newId;
    _pushUndo(ref);
  }

  void _pasteWidget(WidgetRef ref) {
    if (_copiedWidgetJson == null) return;
    final page = ref.read(currentPageProvider);
    if (page == null) return;
    final newId = const Uuid().v4();
    final json = Map<String, dynamic>.from(_copiedWidgetJson!);
    json['id'] = newId;
    final widget = ScadaWidget.fromJson(json);
    ref.read(currentPageProvider.notifier).addWidget(widget.copyWith(
      x: widget.x + 30,
      y: widget.y + 30,
      label: '${widget.label} (pasted)',
    ));
    ref.read(selectedWidgetIdProvider.notifier).state = newId;
    _pushUndo(ref);
  }

  void _selectAllWidgets(WidgetRef ref) {
    final page = ref.read(currentPageProvider);
    if (page == null || page.widgets.isEmpty) return;
    // Select the first widget and enable multi-select
    ref.read(multiSelectModeProvider.notifier).state = true;
    ref.read(multiSelectedIdsProvider.notifier).state =
        page.widgets.map((w) => w.id).toSet();
  }

  // ============ ALIGN / DISTRIBUTE TOOLS ============

  void _alignWidgets(WidgetRef ref, String axis, String side) {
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
        // For 'end' alignment, set right edges
        for (final w in sel) {
          ref.read(currentPageProvider.notifier).updateWidget(
            w.copyWith(x: target - w.width),
          );
        }
        _pushUndo(ref);
        return;
      } else {
        final center = sel.map((w) => w.x + w.width / 2).reduce((a, b) => a + b) / sel.length;
        for (final w in sel) {
          ref.read(currentPageProvider.notifier).updateWidget(
            w.copyWith(x: center - w.width / 2),
          );
        }
        _pushUndo(ref);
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
        _pushUndo(ref);
        return;
      } else {
        final center = sel.map((w) => w.y + w.height / 2).reduce((a, b) => a + b) / sel.length;
        for (final w in sel) {
          ref.read(currentPageProvider.notifier).updateWidget(
            w.copyWith(y: center - w.height / 2),
          );
        }
        _pushUndo(ref);
        return;
      }
    }

    // For 'start' alignment (single target for all)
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
    _pushUndo(ref);
  }

  void _distributeWidgets(WidgetRef ref, String axis) {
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
    _pushUndo(ref);
  }

  Future<void> _savePage(WidgetRef ref) async {
    await ref.read(currentPageProvider.notifier).save();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Page saved successfully')),
      );
    }
  }

  void _navigateToPage(
      BuildContext context, WidgetRef ref, String pageId) async {
    try {
      await ref.read(currentPageProvider.notifier).loadPage(pageId);
      // صفحه جدید بارگذاری شد - بدون تغییر route
    } catch (_) {}
  }

  void _goBack(BuildContext context, WidgetRef ref) {
    _disconnectWebSocket();
    ref.read(pagesProvider.notifier).loadPages();
    ref.read(designModeProvider.notifier).state = false;
    ref.read(selectedWidgetIdProvider.notifier).state = null;

    // ✅ فقط pop — برگشت به MainShell
    Navigator.pop(context);
  }

  String _timeString(DateTime dt) {
    return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}:${dt.second.toString().padLeft(2, '0')}';
  }

  // ============ EXPORT / SCREENSHOT ============

  Future<Uint8List?> _captureScreenshot({bool fullCanvas = false}) async {
    try {
      final key = fullCanvas ? _fullCanvasRepaintKey : _repaintBoundaryKey;
      final boundary = key.currentContext
          ?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) return null;
      final image = await boundary.toImage(pixelRatio: fullCanvas ? 1.0 : 2.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      return byteData?.buffer.asUint8List();
    } catch (e) {
      debugPrint('❌ Screenshot error: $e');
      return null;
    }
  }

  Future<void> _exportFullCanvasPng() async {
    setState(() => _isExporting = true);
    try {
      final bytes = await _captureScreenshot(fullCanvas: true);
      if (bytes == null || !mounted) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Failed to capture full canvas')),
          );
        }
        return;
      }
      final page = ref.read(currentPageProvider);
      final title = page?.title ?? 'workspace';
      final filename = '${title}_full_${DateTime.now().millisecondsSinceEpoch}.png';
      final saved = await saveFileToDownloads(bytes, filename);
      if (mounted) {
        if (saved != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Full canvas saved: $saved')),
          );
        } else {
          final pdf = pw.Document();
          pdf.addPage(pw.Page(
            pageFormat: PdfPageFormat.a4.landscape,
            build: (_) => pw.Image(pw.MemoryImage(bytes)),
          ));
          await Printing.sharePdf(
            bytes: await pdf.save(),
            filename: filename.replaceAll('.png', '.pdf'),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Full canvas export error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  void _showPageSettings(BuildContext context, WidgetRef ref) {
    final page = ref.read(currentPageProvider);
    if (page == null) return;

    final bgColorCtrl = TextEditingController(text: page.backgroundColor);
    final bgImageCtrl = TextEditingController(text: page.backgroundImage ?? '');
    final titleCtrl = TextEditingController(text: page.title);

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: const Color(0xFF1E293B),
          title: const Text('Page Settings', style: TextStyle(color: Colors.white, fontSize: 14)),
          content: SizedBox(
            width: 400,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _dialogField('Title', titleCtrl, (v) {
                    ref.read(currentPageProvider.notifier).updatePage(page.copyWith(title: v));
                  }),
                  const SizedBox(height: 12),
                  _dialogField('Background Color (hex)', bgColorCtrl, (v) {
                    ref.read(currentPageProvider.notifier).updatePage(page.copyWith(backgroundColor: v));
                  }),
                  const SizedBox(height: 8),
                  _dialogField('Background Image URL', bgImageCtrl, (v) {
                    ref.read(currentPageProvider.notifier).updatePage(page.copyWith(backgroundImage: v.isEmpty ? null : v));
                  }, hint: 'https://example.com/bg.jpg'),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          decoration: _inputDec('Width'),
                          controller: TextEditingController(text: page.width.toInt().toString()),
                          style: const TextStyle(color: Colors.white, fontSize: 12),
                          keyboardType: TextInputType.number,
                          onChanged: (v) {
                            final w = double.tryParse(v) ?? page.width;
                            ref.read(currentPageProvider.notifier).updatePage(page.copyWith(width: w.clamp(100, 10000)));
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          decoration: _inputDec('Height'),
                          controller: TextEditingController(text: page.height.toInt().toString()),
                          style: const TextStyle(color: Colors.white, fontSize: 12),
                          keyboardType: TextInputType.number,
                          onChanged: (v) {
                            final h = double.tryParse(v) ?? page.height;
                            ref.read(currentPageProvider.notifier).updatePage(page.copyWith(height: h.clamp(100, 10000)));
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Text('Quick background colors:', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 10)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6, runSpacing: 6,
                    children: ['#1A1A2E', '#0F172A', '#1E293B', '#111827', '#0B1120', '#1a1a2e', '#16213E', '#0F3460', '#1B1B2F', '#2C3E50', '#34495E', '#2d3436'].map((hex) {
                      final isSelected = page.backgroundColor.toLowerCase() == hex.toLowerCase();
                      return GestureDetector(
                        onTap: () {
                          ref.read(currentPageProvider.notifier).updatePage(page.copyWith(backgroundColor: hex));
                          bgColorCtrl.text = hex;
                          setDialogState(() {});
                        },
                        child: Container(
                          width: 28, height: 28,
                          decoration: BoxDecoration(
                            color: colorFromHex(hex),
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(color: isSelected ? Colors.white : Colors.white24, width: isSelected ? 2 : 1),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Close', style: TextStyle(color: Colors.white70)),
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _inputDec(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Color(0xFF64748B), fontSize: 11),
      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      filled: true,
      fillColor: const Color(0xFF0F172A),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: const BorderSide(color: Color(0xFF334155)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: const BorderSide(color: Color(0xFF334155)),
      ),
    );
  }

  Widget _dialogField(String label, TextEditingController ctrl, Function(String) onChanged, {String? hint}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 10)),
        const SizedBox(height: 4),
        TextField(
          controller: ctrl,
          style: const TextStyle(color: Colors.white, fontSize: 12),
          onChanged: onChanged,
          decoration: _inputDec(hint ?? ''),
        ),
      ],
    );
  }

  Future<void> _exportPng() async {
    setState(() => _isExporting = true);
    try {
      final bytes = await _captureScreenshot();
      if (bytes == null || !mounted) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Failed to capture screenshot')),
          );
        }
        return;
      }
      final page = ref.read(currentPageProvider);
      final title = page?.title ?? 'workspace';
      final filename = '${title}_${DateTime.now().millisecondsSinceEpoch}.png';
      final saved = await saveFileToDownloads(bytes, filename);
      if (mounted) {
        if (saved != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Saved: $saved')),
          );
        } else {
          // Mobile: wrap PNG into PDF and share via system share dialog
          final pdf = pw.Document();
          pdf.addPage(
            pw.Page(
              pageFormat: PdfPageFormat.a4.landscape,
              build: (_) => pw.Image(pw.MemoryImage(bytes)),
            ),
          );
          await Printing.sharePdf(
            bytes: await pdf.save(),
            filename: filename.replaceAll('.png', '.pdf'),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Export error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  Future<void> _exportPdf() async {
    setState(() => _isExporting = true);
    try {
      final pngBytes = await _captureScreenshot();
      if (pngBytes == null || !mounted) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Failed to capture screenshot')),
          );
        }
        return;
      }
      final page = ref.read(currentPageProvider);
      final title = page?.title ?? 'SCADA Workspace';

      final pdf = pw.Document();
      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4.landscape,
          margin: const pw.EdgeInsets.all(20),
          build: (pw.Context ctx) {
            return pw.Column(
              children: [
                pw.Container(
                  padding: const pw.EdgeInsets.all(12),
                  decoration: pw.BoxDecoration(
                    color: PdfColor.fromHex('#1E293B'),
                    borderRadius: pw.BorderRadius.circular(8),
                  ),
                  child: pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text(title,
                          style: const pw.TextStyle(
                              fontSize: 18,
                              color: PdfColors.white,
                              fontWeight: pw.FontWeight.bold)),
                      pw.Text(
                        '${DateTime.now().year}/${DateTime.now().month}/${DateTime.now().day}',
                        style: const pw.TextStyle(
                            fontSize: 10, color: PdfColors.grey400),
                      ),
                    ],
                  ),
                ),
                pw.SizedBox(height: 12),
                pw.Expanded(
                  child: pw.Image(pw.MemoryImage(pngBytes)),
                ),
              ],
            );
          },
        ),
      );

      final pdfBytes = await pdf.save();
      final filename = '${title}_${DateTime.now().millisecondsSinceEpoch}.pdf';

      final saved = await saveFileToDownloads(pdfBytes, filename);
      if (mounted) {
        if (saved != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Saved: $saved')),
          );
        } else {
          await Printing.sharePdf(bytes: pdfBytes, filename: filename);
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Export PDF error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  /// Export current page as JSON file
  Future<void> _exportJson() async {
    final page = ref.read(currentPageProvider);
    if (page == null) return;
    
    try {
      final jsonData = {
        'scada_version': '1.0.0',
        'exportedAt': DateTime.now().toIso8601String(),
        'page': page.toSaveJson(),
        'widgetCount': page.widgets.length,
      };
      
      final jsonString = const JsonEncoder.withIndent('  ').convert(jsonData);
      final bytes = utf8.encode(jsonString);
      final filename = '${page.title.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_')}.scada.json';
      
      // Try file_picker save dialog (desktop)
      bool saved = false;
      try {
        final result = await FilePicker.platform.saveFile(
          dialogTitle: 'Export SCADA Page',
          fileName: filename,
          type: FileType.custom,
          allowedExtensions: ['json'],
          bytes: bytes,
        );
        if (result != null) saved = true;
      } catch (_) {
        // Fallback to downloads
      }
      
      if (!saved) {
        // Fallback: save to downloads folder
        final path = await saveFileToDownloads(Uint8List.fromList(bytes), filename);
        if (path != null) saved = true;
      }
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(saved ? '✅ Exported: $filename' : '⚠️ Could not save file. Copying to clipboard instead.'),
            backgroundColor: saved ? const Color(0xFF16A34A) : Colors.orange,
            duration: const Duration(seconds: 2),
          ),
        );
        
        if (!saved) {
          // Clipboard fallback
          await Clipboard.setData(ClipboardData(text: jsonString));
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('✅ JSON copied to clipboard!'),
                backgroundColor: Color(0xFF2563EB),
                duration: Duration(seconds: 2),
              ),
            );
          }
        }
      }
    } catch (e) {
      debugPrint('Export JSON error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Export error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }
}

class DragData {
  final String widgetId;
  final double offsetX;
  final double offsetY;
  DragData(
      {required this.widgetId, required this.offsetX, required this.offsetY});
  DragData copyWith({double? offsetX, double? offsetY}) => DragData(
      widgetId: widgetId,
      offsetX: offsetX ?? this.offsetX,
      offsetY: offsetY ?? this.offsetY);
}

class ResizeData {
  final String widgetId;
  final String handle;
  final double startX;
  final double startY;
  final double startW;
  final double startH;
  ResizeData({
    required this.widgetId,
    required this.handle,
    required this.startX,
    required this.startY,
    required this.startW,
    required this.startH,
  });
}/// ============ WIDGET FOR CONTEXT MENU ITEM ============

class _ContextMenuItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String shortcut;
  final Color? color;

  const _ContextMenuItem({
    required this.icon,
    required this.label,
    this.shortcut = '',
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 200,
      child: Row(
        children: [
          Icon(icon, size: 16, color: color ?? Colors.white70),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: color ?? Colors.white,
                fontSize: 13,
              ),
            ),
          ),
          if (shortcut.isNotEmpty)
            Text(
              shortcut,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.3),
                fontSize: 10,
                fontFamily: 'monospace',
              ),
            ),
        ],
      ),
    );
  }
}

class _SmartGuidesPainter extends CustomPainter {
  final SmartGuideLines guides;

  _SmartGuidesPainter(this.guides);

  @override
  void paint(Canvas canvas, Size size) {
    final edgePaint = Paint()
      ..color = const Color(0xFFEF4444) // قرمز
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;

    final centerPaint = Paint()
      ..color = const Color(0xFF22C55E) // سبز
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;

    final dashEdge = Paint()
      ..color = const Color(0xFFEF4444).withValues(alpha: 0.4)
      ..strokeWidth = 0.5;

    final dashCenter = Paint()
      ..color = const Color(0xFF22C55E).withValues(alpha: 0.4)
      ..strokeWidth = 0.5;

    for (final x in guides.verticalLines) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), edgePaint);
      // tiny label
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

class _GridPainter extends CustomPainter {
  final double gridSize;
  _GridPainter(this.gridSize);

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
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

