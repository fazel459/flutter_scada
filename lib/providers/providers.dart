// ignore_for_file: unused_import, library_private_types_in_public_api

import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';
import '../models/page_model.dart';
import '../models/alarm_model.dart';
import '../models/widget_model.dart';
import '../models/template_model.dart';
import '../models/tag_model.dart';
import '../models/enums.dart';
import '../services/api_service.dart';

const String _tokenKey = 'scada_token';
const String _userKey = 'scada_user';

// =================== API SERVICE ===================
final apiServiceProvider = Provider<ApiService>((ref) {
  return ApiService();
});

// =================== AUTH ===================
class AuthState {
  final User? user;
  final String? token;
  final bool isLoading;
  final String? error;

  const AuthState({this.user, this.token, this.isLoading = false, this.error});

  AuthState copyWith({
    User? user,
    String? token,
    bool? isLoading,
    String? error,
  }) {
    return AuthState(
      user: user ?? this.user,
      token: token ?? this.token,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }

  bool get isAuthenticated => user != null && token != null;
}

class AuthNotifier extends StateNotifier<AuthState> {
  final ApiService _api;

  AuthNotifier(this._api) : super(const AuthState());

  Future<void> _persistSession(String token, User user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
    await prefs.setString(_userKey, jsonEncode(user.toJson()));
  }

  Future<void> login(String username, String password) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final res = await _api.login(username, password);
      _api.setToken(res.token);
      await _persistSession(res.token, res.user);
      state =
          state.copyWith(user: res.user, token: res.token, isLoading: false);
    } catch (e) {
      state = state.copyWith(
          isLoading: false, error: e.toString().replaceAll('Exception: ', ''));
    }
  }

  Future<void> register(String username, String email, String password,
      String? displayName) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final res = await _api.register(username, email, password, displayName);
      _api.setToken(res.token);
      await _persistSession(res.token, res.user);
      state =
          state.copyWith(user: res.user, token: res.token, isLoading: false);
    } catch (e) {
      state = state.copyWith(
          isLoading: false, error: e.toString().replaceAll('Exception: ', ''));
    }
  }

  Future<void> checkAuth() async {
    if (state.token == null) return;
    try {
      final user = await _api.getMe();
      state = state.copyWith(user: user);
    } catch (e) {
      _api.setToken(null);
      state = const AuthState();
    }
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_userKey);
    _api.setToken(null);
    state = const AuthState();
  }

  void setSession(User user, String token) {
    _api.setToken(token);
    state = state.copyWith(user: user, token: token);
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  final api = ref.watch(apiServiceProvider);
  return AuthNotifier(api);
});

// =================== WIDGET RUNTIME (per-widget live updates) ===================
class WidgetRuntimeNotifier extends StateNotifier<Map<String, ScadaWidget>> {
  WidgetRuntimeNotifier() : super({});

  void initialize(List<ScadaWidget> widgets) {
    state = {for (final w in widgets) w.id: w};
  }

  void syncLayout(List<ScadaWidget> widgets) {
    final current = {...state};
    final next = <String, ScadaWidget>{};
    for (final w in widgets) {
      final existing = current[w.id];
      next[w.id] = existing == null
          ? w
          : existing.copyWith(
              label: w.label,
              x: w.x,
              y: w.y,
              width: w.width,
              height: w.height,
              zero: w.zero,
              span: w.span,
              offset: w.offset,
              multiplier: w.multiplier,
              unit: w.unit,
              dataSource: w.dataSource,
              alarm: w.alarm,
              ledDualConfig: w.ledDualConfig,
              primaryColor: w.primaryColor,
              secondaryColor: w.secondaryColor,
              backgroundColor: w.backgroundColor,
              textColor: w.textColor,
              activeColor: w.activeColor,
              inactiveColor: w.inactiveColor,
              bgOpacity: w.bgOpacity,
              bgTransparent: w.bgTransparent,
              frameless: w.frameless,
              animated: w.animated,
              minValue: w.minValue,
              maxValue: w.maxValue,
              currentState: w.currentState,
            );
    }
    state = next;
  }

  void upsert(ScadaWidget widget) {
    state = {...state, widget.id: widget};
  }

  void updateLive(ScadaWidget widget) {
    final existing = state[widget.id];
    state = {
      ...state,
      widget.id: existing == null
          ? widget
          : existing.copyWith(
              value: widget.value,
              boolValue: widget.boolValue,
              currentState: widget.currentState,
              connectionStatus: widget.connectionStatus,
              lastDataTime: widget.lastDataTime,
              calcActiveSeconds: widget.calcActiveSeconds,
              tableCells: widget.tableCells,
              barItems: widget.barItems,
            ),
    };
  }

  void remove(String id) {
    final next = {...state};
    next.remove(id);
    state = next;
  }

  void clear() => state = {};
}

final widgetRuntimeMapProvider =
    StateNotifierProvider<WidgetRuntimeNotifier, Map<String, ScadaWidget>>(
        (ref) {
  return WidgetRuntimeNotifier();
});final widgetRuntimeByIdProvider = Provider.family<ScadaWidget?, String>((ref, id) {
  final map = ref.watch(widgetRuntimeMapProvider);
  return map[id];
});

// =================== WIDGET HISTORY (per-widget trend stream) ===================
class WidgetHistoryNotifier extends StateNotifier<Map<String, List<double>>> {
  WidgetHistoryNotifier() : super({});

  void initialize(List<ScadaWidget> widgets) {
    state = {for (final w in widgets) w.id: state[w.id] ?? <double>[]};
  }

  void clear() => state = {};

  void remove(String widgetId) {
    final next = {...state};
    next.remove(widgetId);
    state = next;
  }

  void append(String widgetId, double value, {int maxPoints = 30}) {
    final current = List<double>.from(state[widgetId] ?? const []);
    current.add(value);
    if (current.length > maxPoints) {
      current.removeRange(0, current.length - maxPoints);
    }
    state = {...state, widgetId: current};
  }

  void setHistory(String widgetId, List<double> values) {
    state = {...state, widgetId: List<double>.from(values)};
  }
}

final widgetHistoryMapProvider =
    StateNotifierProvider<WidgetHistoryNotifier, Map<String, List<double>>>(
        (ref) {
  return WidgetHistoryNotifier();
});final widgetHistoryByIdProvider = Provider.family<List<double>, String>((ref, id) {
  final map = ref.watch(widgetHistoryMapProvider);
  return map[id] ?? const [];
});

// =================== LIVE TAG VALUES (for calculated widgets) ===================
class LiveTagValueNotifier extends StateNotifier<Map<String, double>> {
  LiveTagValueNotifier() : super({});
  void setTagValue(String tagName, double value) =>
      state = {...state, tagName: value};
  void clear() => state = {};
}

final liveTagValuesProvider =
    StateNotifierProvider<LiveTagValueNotifier, Map<String, double>>((ref) {
  return LiveTagValueNotifier();
});

// =================== PAGES ===================
class PagesState {
  final List<PageSummary> pages;
  final bool isLoading;
  final String? error;

  const PagesState({this.pages = const [], this.isLoading = false, this.error});

  PagesState copyWith(
      {List<PageSummary>? pages, bool? isLoading, String? error}) {
    return PagesState(
      pages: pages ?? this.pages,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

class PagesNotifier extends StateNotifier<PagesState> {
  final ApiService _api;

  PagesNotifier(this._api) : super(const PagesState());

  Future<void> loadPages() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final pages = await _api.getPages();
      state = state.copyWith(pages: pages, isLoading: false);
    } catch (e) {
      state = state.copyWith(
          isLoading: false, error: e.toString().replaceAll('Exception: ', ''));
    }
  }

  Future<String> createPage(String title) async {
    try {
      final id = await _api.createPage({'title': title});
      await loadPages();
      return id;
    } catch (e) {
      state = state.copyWith(error: 'Failed to create page: $e');
      rethrow;
    }
  }

  Future<void> deletePage(String id) async {
    try {
      await _api.deletePage(id);
      await loadPages();
    } catch (e) {
      state = state.copyWith(error: 'Failed to delete page: $e');
      rethrow;
    }
  }
}

final pagesProvider = StateNotifierProvider<PagesNotifier, PagesState>((ref) {
  final api = ref.watch(apiServiceProvider);
  return PagesNotifier(api);
});

// =================== CURRENT PAGE (DESIGNER/VIEWER) ===================
class CurrentPageNotifier extends StateNotifier<ScadaPage?> {
  final ApiService _api;
  final Ref _ref;

  CurrentPageNotifier(this._api, this._ref) : super(null);

  Future<void> loadPage(String id) async {
    final page = await _api.getPage(id);
    // Clear old state FIRST to prevent notifications to disposed listeners
    _ref.read(widgetRuntimeMapProvider.notifier).clear();
    _ref.read(widgetHistoryMapProvider.notifier).clear();
    _ref.read(liveTagValuesProvider.notifier).clear();
    state = page;
    _ref.read(widgetRuntimeMapProvider.notifier).initialize(page.widgets);
    _ref.read(widgetHistoryMapProvider.notifier).initialize(page.widgets);
  }

  void setPage(ScadaPage page) {
    // Clear old state FIRST to prevent notifications to disposed listeners
    _ref.read(widgetRuntimeMapProvider.notifier).clear();
    _ref.read(widgetHistoryMapProvider.notifier).clear();
    _ref.read(liveTagValuesProvider.notifier).clear();
    state = page;
    _ref.read(widgetRuntimeMapProvider.notifier).initialize(page.widgets);
    _ref.read(widgetHistoryMapProvider.notifier).initialize(page.widgets);
  }

  void addWidget(ScadaWidget widget) {
    if (state == null) return;
    final next = state!.copyWith(widgets: [...state!.widgets, widget]);
    state = next;
    _ref.read(widgetRuntimeMapProvider.notifier).upsert(widget);
    _ref.read(widgetHistoryMapProvider.notifier).initialize(next.widgets);
  }

  void updateWidget(ScadaWidget updated) {
    if (state == null) return;
    final next = state!.copyWith(
      widgets:
          state!.widgets.map((w) => w.id == updated.id ? updated : w).toList(),
    );
    state = next;
    try {
      _ref.read(widgetRuntimeMapProvider.notifier).upsert(updated);
    } catch (_) {
      // Ignore lifecycle errors during rapid updates (e.g. drag)
    }
  }

  void removeWidget(String id) {
    if (state == null) return;
    final next = state!.copyWith(
      widgets: state!.widgets.where((w) => w.id != id).toList(),
    );
    state = next;
    _ref.read(widgetRuntimeMapProvider.notifier).remove(id);
    _ref.read(widgetHistoryMapProvider.notifier).remove(id);
  }

  void updatePage(ScadaPage page) {
    state = page;
    _ref.read(widgetRuntimeMapProvider.notifier).syncLayout(page.widgets);
  }

  Future<void> save() async {
    if (state == null) return;
    await _api.updatePage(state!.id, state!.toSaveJson());
  }

  void updateWidgetPosition(String widgetId, double x, double y) {
    if (state == null) return;

    final index = state!.widgets.indexWhere((w) => w.id == widgetId);
    if (index == -1) return;

    final widget = state!.widgets[index];

    // اگر تغییر کمتر از 0.5 پیکسل است، نادیده بگیر
    if ((widget.x - x).abs() < 0.5 && (widget.y - y).abs() < 0.5) return;

    // کپی لیست با تغییر فقط یک عنصر
    final newWidgets = List<ScadaWidget>.from(state!.widgets);
    newWidgets[index] = widget.copyWith(x: x, y: y);

    state = state!.copyWith(widgets: newWidgets);
  }

  /// ✅ متد بهینه برای آپدیت موقعیت و سایز همزمان (برای resize)
  void updateWidgetBounds(
      String widgetId, double x, double y, double width, double height) {
    if (state == null) return;

    final index = state!.widgets.indexWhere((w) => w.id == widgetId);
    if (index == -1) return;

    final widget = state!.widgets[index];

    final newWidgets = List<ScadaWidget>.from(state!.widgets);
    newWidgets[index] = widget.copyWith(
      x: x,
      y: y,
      width: width.clamp(40.0, double.infinity),
      height: height.clamp(40.0, double.infinity),
    );

    state = state!.copyWith(widgets: newWidgets);
  }
}

final currentPageProvider =
    StateNotifierProvider<CurrentPageNotifier, ScadaPage?>((ref) {
  final api = ref.watch(apiServiceProvider);
  return CurrentPageNotifier(api, ref);
});

// =================== WIDGET SELECTION ===================
final selectedWidgetIdProvider = StateProvider<String?>((ref) => null);

final selectedWidgetProvider = Provider<ScadaWidget?>((ref) {
  final page = ref.watch(currentPageProvider);
  final id = ref.watch(selectedWidgetIdProvider);
  if (page == null || id == null) return null;
  try {
    return page.widgets.firstWhere((w) => w.id == id);
  } catch (_) {
    return null;
  }
});

// =================== DESIGN MODE ===================
final designModeProvider = StateProvider<bool>((ref) => false);

// =================== SELECTED PALETTE WIDGET (tap-to-place) ===================
final selectedPaletteTypeProvider = StateProvider<WidgetType?>((ref) => null);

// =================== PANELS VISIBILITY ===================
final panelsVisibleProvider = StateProvider<Map<String, bool>>((ref) => {
      'widgetPalette': true,
      'propertyPanel': true,
      'alarmPanel': false,
      'adminPanel': false,
    });

// =================== THEME ===================
final currentThemeProvider = StateProvider<String>((ref) => 'dark');

// =================== DATA HISTORY (for Trend Charts) ===================
class DataHistoryEntry {
  final double value;
  final DateTime timestamp;
  final String unit;

  const DataHistoryEntry({
    required this.value,
    required this.timestamp,
    this.unit = '',
  });

  factory DataHistoryEntry.fromJson(Map<String, dynamic> json) =>
      DataHistoryEntry(
        value: (json['value'] as num).toDouble(),
        timestamp: DateTime.parse(json['timestamp'] as String),
        unit: json['unit'] as String? ?? '',
      );
}

class DataHistoryState {
  final Map<String, List<DataHistoryEntry>> historyByWidget;
  final bool isLoading;
  final String? error;

  const DataHistoryState({
    this.historyByWidget = const {},
    this.isLoading = false,
    this.error,
  });

  DataHistoryState copyWith({
    Map<String, List<DataHistoryEntry>>? historyByWidget,
    bool? isLoading,
    String? error,
  }) {
    return DataHistoryState(
      historyByWidget: historyByWidget ?? this.historyByWidget,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }

  List<DataHistoryEntry> forWidget(String widgetId) =>
      historyByWidget[widgetId] ?? [];
}

class DataHistoryNotifier extends StateNotifier<DataHistoryState> {
  final ApiService _api;

  DataHistoryNotifier(this._api) : super(const DataHistoryState());

  /// Fetch history for a specific widget/tag
  Future<void> fetchHistory({
    required String widgetId,
    String? tagName,
    DateTime? from,
    DateTime? to,
    int limit = 200,
  }) async {
    try {
      final res = await _api.fetchDataHistory(
        widgetId: widgetId,
        tagName: tagName,
        from: from,
        to: to,
        limit: limit,
      );

      final points = (res['dataPoints'] as List<dynamic>? ?? [])
          .map((p) => DataHistoryEntry.fromJson(p as Map<String, dynamic>))
          .toList();

      state = state.copyWith(
        historyByWidget: {
          ...state.historyByWidget,
          widgetId: points,
        },
      );
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  /// Fetch history for multiple widgets at once
  Future<void> fetchBatchHistory(List<Map<String, dynamic>> requests) async {
    try {
      final res = await _api.post('/data/history/batch', {
        'widgets': requests,
      });

      final results = res['results'] as Map<String, dynamic>? ?? {};
      final newMap =
          Map<String, List<DataHistoryEntry>>.from(state.historyByWidget);

      for (final entry in results.entries) {
        final points = (entry.value as List<dynamic>)
            .map((p) => DataHistoryEntry.fromJson(p as Map<String, dynamic>))
            .toList();
        newMap[entry.key] = points;
      }

      state = state.copyWith(historyByWidget: newMap);
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  void clear() => state = const DataHistoryState();
}

final dataHistoryProvider =
    StateNotifierProvider<DataHistoryNotifier, DataHistoryState>((ref) {
  final api = ref.watch(apiServiceProvider);
  return DataHistoryNotifier(api);
});

// =================== ALARMS ===================
class AlarmState {
  final List<AlarmLog> alarms;
  final bool isLoading;

  const AlarmState({this.alarms = const [], this.isLoading = false});

  AlarmState copyWith({List<AlarmLog>? alarms, bool? isLoading}) {
    return AlarmState(
      alarms: alarms ?? this.alarms,
      isLoading: isLoading ?? this.isLoading,
    );
  }

  int get unacknowledged => alarms.where((a) => !a.acknowledged).length;
}

class AlarmNotifier extends StateNotifier<AlarmState> {
  final ApiService _api;
  final List<AlarmLog> _localAlarms = [];
  static const int _maxLocalAlarms = 200;

  AlarmNotifier(this._api) : super(const AlarmState());

  Future<void> loadAlarms({String? pageId}) async {
    state = state.copyWith(isLoading: true);
    try {
      final alarms = await _api.getAlarms(pageId: pageId);
      state = state
          .copyWith(alarms: [..._localAlarms, ...alarms], isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false);
    }
  }

  void addLocalAlarm(AlarmLog alarm) {
    _localAlarms.insert(0, alarm);
    if (_localAlarms.length > _maxLocalAlarms) {
      _localAlarms.removeRange(_maxLocalAlarms, _localAlarms.length);
    }
    state = state.copyWith(alarms: [..._localAlarms, ...state.alarms.where((a) => !_localAlarms.contains(a))]);
  }

  Future<void> acknowledgeAlarm(int alarmId) async {
    // Find in local alarms
    final localIdx = _localAlarms.indexWhere((a) => a.id == alarmId);
    if (localIdx != -1) {
      _localAlarms.removeAt(localIdx);
      state = state.copyWith(
          alarms: state.alarms.where((a) => a.id != alarmId).toList());
      return;
    }

    try {
      await _api.acknowledgeAlarm(alarmId);
      state = state.copyWith(
        alarms:
            state.alarms.where((a) => a.id != alarmId).toList(),
      );
    } catch (_) {}
  }

  Future<void> updateAlarm(int alarmId, {double? threshold, String? message}) async {
    // Find in local alarms
    final localIdx = _localAlarms.indexWhere((a) => a.id == alarmId);
    if (localIdx != -1) {
      final updated = _localAlarms[localIdx].copyWith(threshold: threshold, message: message);
      _localAlarms[localIdx] = updated;
      state = state.copyWith(
        alarms: state.alarms.map((a) => a.id == alarmId ? updated : a).toList(),
      );
      return;
    }

    try {
      await _api.updateAlarm(alarmId, threshold: threshold, message: message);
      state = state.copyWith(
        alarms: state.alarms.map((a) {
          if (a.id != alarmId) return a;
          return a.copyWith(threshold: threshold, message: message);
        }).toList(),
      );
    } catch (_) {}
  }

  Future<void> deleteAlarm(int alarmId) async {
    // Find in local alarms
    final localIdx = _localAlarms.indexWhere((a) => a.id == alarmId);
    if (localIdx != -1) {
      _localAlarms.removeAt(localIdx);
      state = state.copyWith(
          alarms: state.alarms.where((a) => a.id != alarmId).toList());
      return;
    }

    try {
      await _api.deleteAlarm(alarmId);
      state = state.copyWith(
        alarms: state.alarms.where((a) => a.id != alarmId).toList(),
      );
    } catch (_) {}
  }

  Future<void> acknowledgeAllAlarms() async {
    if (state.isLoading) return;
    state = state.copyWith(isLoading: true);
    try {
      await _api.acknowledgeAllAlarms();
      _localAlarms.clear();
      state = state.copyWith(
        alarms: state.alarms.where((a) => a.acknowledged).toList(),
        isLoading: false,
      );
    } catch (_) {
      state = state.copyWith(isLoading: false);
    }
  }
}

final alarmProvider = StateNotifierProvider<AlarmNotifier, AlarmState>((ref) {
  final api = ref.watch(apiServiceProvider);
  return AlarmNotifier(api);
});

// =================== ADMIN USERS ===================
class AdminUsersState {
  final List<User> users;
  final bool isLoading;

  const AdminUsersState({this.users = const [], this.isLoading = false});

  AdminUsersState copyWith({List<User>? users, bool? isLoading}) {
    return AdminUsersState(
      users: users ?? this.users,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

class AdminUsersNotifier extends StateNotifier<AdminUsersState> {
  final ApiService _api;

  AdminUsersNotifier(this._api) : super(const AdminUsersState());

  Future<void> loadUsers() async {
    state = state.copyWith(isLoading: true);
    try {
      final users = await _api.getUsers();
      state = state.copyWith(users: users, isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false);
    }
  }

  Future<void> updateUser(String userId, Map<String, dynamic> data) async {
    try {
      await _api.updateUser(userId, data);
      await loadUsers();
    } catch (_) {}
  }
}

final adminUsersProvider =
    StateNotifierProvider<AdminUsersNotifier, AdminUsersState>((ref) {
  final api = ref.watch(apiServiceProvider);
  return AdminUsersNotifier(api);
});

// =================== SERVER CONFIG ===================
class ServerConfig {
  final Map<String, dynamic> simulation;
  final Map<String, dynamic> websocket;
  final Map<String, dynamic> modbus;
  final Map<String, dynamic> mqtt;
  final Map<String, dynamic> opcua;

  const ServerConfig({
    this.simulation = const {'enabled': true},
    this.websocket = const {'host': '0.0.0.0', 'port': 3000, 'path': '/ws'},
    this.modbus = const {
      'defaultHost': '127.0.0.1',
      'defaultPort': 502,
      'defaultUnitId': 1
    },
    this.mqtt = const {
      'brokerUrl': 'mqtt://broker.hivemq.com:1883',
      'defaultPort': 1883,
      'clientId': 'scada_server'
    },
    this.opcua = const {
      'endpointUrl': 'opc.tcp://localhost:4840',
      'securityMode': 'none',
      'securityPolicy': 'none'
    },
  });

  factory ServerConfig.fromJson(Map<String, dynamic> json) {
    return ServerConfig(
      simulation: Map<String, dynamic>.from(json['simulation'] ?? {}),
      websocket: Map<String, dynamic>.from(json['websocket'] ?? {}),
      modbus: Map<String, dynamic>.from(json['modbus'] ?? {}),
      mqtt: Map<String, dynamic>.from(json['mqtt'] ?? {}),
      opcua: Map<String, dynamic>.from(json['opcua'] ?? {}),
    );
  }

  bool get simulationEnabled => simulation['enabled'] == true;
}

class ServerConfigNotifier extends StateNotifier<ServerConfig> {
  final ApiService _api;

  ServerConfigNotifier(this._api) : super(const ServerConfig());

  Future<void> loadConfig() async {
    try {
      final res = await _api.get('/admin/config');
      final config = res['config'] as Map<String, dynamic>?;
      if (config != null) {
        state = ServerConfig.fromJson(config);
      }
    } catch (e) {
      debugPrint('❌ Failed to load server config: $e');
    }
  }

  Future<void> updateConfig(String key, Map<String, dynamic> value) async {
    try {
      await _api.put('/admin/config/$key', {'value': value});
      await loadConfig();
    } catch (e) {
      debugPrint('❌ Failed to update config: $e');
      rethrow;
    }
  }

  Future<void> toggleSimulation(bool enabled) async {
    await updateConfig('simulation', {'enabled': enabled});
  }

  /// Test MQTT connection
  Future<Map<String, dynamic>> testMqttConnection(String brokerUrl) async {
    try {
      final res =
          await _api.post('/admin/config/test/mqtt', {'brokerUrl': brokerUrl});
      return res;
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  /// Test Modbus connection
  Future<Map<String, dynamic>> testModbusConnection(
      String host, int port) async {
    try {
      final res = await _api
          .post('/admin/config/test/modbus', {'host': host, 'port': port});
      return res;
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  /// Test OPC UA connection
  Future<Map<String, dynamic>> testOpcuaConnection(String endpointUrl) async {
    try {
      final res = await _api
          .post('/admin/config/test/opcua', {'endpointUrl': endpointUrl});
      return res;
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  // =================== MQTT / Modbus Start/Stop ===================

  /// Start MQTT broker connection
  Future<Map<String, dynamic>> startMqttConnection({String? brokerUrl}) async {
    try {
      final body = <String, dynamic>{};
      if (brokerUrl != null) body['brokerUrl'] = brokerUrl;
      final res = await _api.post('/admin/config/mqtt/start', body);
      return res;
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  /// Stop MQTT broker connection
  Future<Map<String, dynamic>> stopMqttConnection({String? brokerUrl}) async {
    try {
      final body = <String, dynamic>{};
      if (brokerUrl != null) body['brokerUrl'] = brokerUrl;
      final res = await _api.post('/admin/config/mqtt/stop', body);
      return res;
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  /// Start Modbus connections (refresh tag engine)
  Future<Map<String, dynamic>> startModbusConnections() async {
    try {
      final res = await _api.post('/admin/config/modbus/start', {});
      return res;
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  /// Stop all Modbus connections
  Future<Map<String, dynamic>> stopModbusConnections() async {
    try {
      final res = await _api.post('/admin/config/modbus/stop', {});
      return res;
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }
}

final serverConfigProvider =
    StateNotifierProvider<ServerConfigNotifier, ServerConfig>((ref) {
  final api = ref.watch(apiServiceProvider);
  return ServerConfigNotifier(api);
});

// =================== WIDGET TEMPLATES ===================
class TemplateNotifier extends StateNotifier<List<WidgetTemplate>> {
  TemplateNotifier() : super([]);

  void addTemplate(WidgetTemplate template) {
    state = [...state, template];
  }

  void removeTemplate(String id) {
    state = state.where((t) => t.id != id).toList();
  }

  void loadTemplates(List<WidgetTemplate> templates) {
    state = templates;
  }
}

final templateProvider =
    StateNotifierProvider<TemplateNotifier, List<WidgetTemplate>>((ref) {
  return TemplateNotifier();
});

// =================== MULTI-SELECT (برای ساخت تمپلت) ===================
final multiSelectModeProvider = StateProvider<bool>((ref) => false);
final multiSelectedIdsProvider = StateProvider<Set<String>>((ref) => {});

// =================== GRID / SNAP ===================
final gridEnabledProvider = StateProvider<bool>((ref) => false);
final gridSizeProvider = StateProvider<double>((ref) => 20);
final snapToGridProvider = StateProvider<bool>((ref) => true);

// =================== SMART GUIDES ===================
final smartGuidesEnabledProvider = StateProvider<bool>((ref) => true);

class SmartGuideLines {
  final List<double> verticalLines; // خطوط عمودی (x)
  final List<double> horizontalLines; // خطوط افقی (y)
  final List<double> centerVertical; // خطوط مرکزی عمودی
  final List<double> centerHorizontal; // خطوط مرکزی افقی

  const SmartGuideLines({
    this.verticalLines = const [],
    this.horizontalLines = const [],
    this.centerVertical = const [],
    this.centerHorizontal = const [],
  });

  bool get hasAny =>
      verticalLines.isNotEmpty ||
      horizontalLines.isNotEmpty ||
      centerVertical.isNotEmpty ||
      centerHorizontal.isNotEmpty;
}

final activeGuidesProvider =
    StateProvider<SmartGuideLines>((ref) => const SmartGuideLines());

// =================== UNDO / REDO ===================
class UndoRedoNotifier extends StateNotifier<UndoRedoState> {
  UndoRedoNotifier() : super(UndoRedoState());

  void pushState(List<Map<String, dynamic>> widgetsJson) {
    state = state.push(widgetsJson);
  }

  List<Map<String, dynamic>>? undo() {
    final result = state.undo();
    if (result != null) state = result.state;
    return result?.data;
  }

  List<Map<String, dynamic>>? redo() {
    final result = state.redo();
    if (result != null) state = result.state;
    return result?.data;
  }

  bool get canUndo => state.canUndo;
  bool get canRedo => state.canRedo;
}

class UndoRedoState {
  final List<List<Map<String, dynamic>>> history;
  final int index;

  UndoRedoState({this.history = const [], this.index = -1});

  bool get canUndo => index > 0;
  bool get canRedo => index < history.length - 1;

  UndoRedoState push(List<Map<String, dynamic>> data) {
    final newHistory = history.sublist(0, index + 1)..add(data);
    // حداکثر 50 مرحله
    if (newHistory.length > 50) newHistory.removeAt(0);
    return UndoRedoState(history: newHistory, index: newHistory.length - 1);
  }

  _UndoResult? undo() {
    if (!canUndo) return null;
    final newState = UndoRedoState(history: history, index: index - 1);
    return _UndoResult(state: newState, data: history[index - 1]);
  }

  _UndoResult? redo() {
    if (!canRedo) return null;
    final newState = UndoRedoState(history: history, index: index + 1);
    return _UndoResult(state: newState, data: history[index + 1]);
  }
}

class _UndoResult {
  final UndoRedoState state;
  final List<Map<String, dynamic>> data;
  _UndoResult({required this.state, required this.data});
}

final undoRedoProvider =
    StateNotifierProvider<UndoRedoNotifier, UndoRedoState>((ref) {
  return UndoRedoNotifier();
});

// =================== SYSTEM STATUS ===================
class SystemStatus {
  final Map<String, dynamic> websocket;
  final Map<String, dynamic> tagEngine;
  final List<Map<String, dynamic>> mqtt;
  final List<Map<String, dynamic>> modbus;
  final List<Map<String, dynamic>> opcua;
  final Map<String, dynamic> database;

  const SystemStatus({
    this.websocket = const {},
    this.tagEngine = const {},
    this.mqtt = const [],
    this.modbus = const [],
    this.opcua = const [],
    this.database = const {},
  });

  factory SystemStatus.fromJson(Map<String, dynamic> json) {
    return SystemStatus(
      websocket: Map<String, dynamic>.from(json['websocket'] ?? {}),
      tagEngine: Map<String, dynamic>.from(json['tagEngine'] ?? {}),
      mqtt: (json['mqtt']?['connectedBrokers'] as List<dynamic>? ?? [])
          .map((e) => e as Map<String, dynamic>)
          .toList(),
      modbus: (json['modbus']?['connections'] as List<dynamic>? ?? [])
          .map((e) => e as Map<String, dynamic>)
          .toList(),
      opcua: (json['opcua']?['connections'] as List<dynamic>? ?? [])
          .map((e) => e as Map<String, dynamic>)
          .toList(),
      database: Map<String, dynamic>.from(json['database'] ?? {}),
    );
  }

  int get wsClients => websocket['totalClients'] ?? 0;
  int get activePages => websocket['activePages'] ?? 0;
  int get simGenerators => websocket['simGenerators'] ?? 0;
  int get activeTags => tagEngine['activeTags'] ?? 0;
  bool get tagEngineRunning => tagEngine['running'] ?? false;
  int get totalUsers => database['users'] ?? 0;
  int get totalPages => database['pages'] ?? 0;
  int get unackedAlarms => database['unacknowledgedAlarms'] ?? 0;
}

class SystemStatusNotifier extends StateNotifier<SystemStatus> {
  final ApiService _api;

  SystemStatusNotifier(this._api) : super(const SystemStatus());

  Future<void> loadStatus() async {
    try {
      final res = await _api.get('/admin/config/status/system');
      state = SystemStatus.fromJson(res);
    } catch (e) {
      debugPrint('❌ Failed to load system status: $e');
    }
  }
}

final systemStatusProvider =
    StateNotifierProvider<SystemStatusNotifier, SystemStatus>((ref) {
  final api = ref.watch(apiServiceProvider);
  return SystemStatusNotifier(api);
});

// =================== BACKUP ===================
class BackupEntry {
  final int id;
  final String filename;
  final int sizeBytes;
  final String? createdBy;
  final String createdAt;

  const BackupEntry({
    required this.id,
    required this.filename,
    required this.sizeBytes,
    this.createdBy,
    required this.createdAt,
  });

  factory BackupEntry.fromJson(Map<String, dynamic> json) => BackupEntry(
        id: json['id'],
        filename: json['filename'] ?? '',
        sizeBytes: json['sizeBytes'] ?? 0,
        createdBy: json['createdBy'],
        createdAt: json['createdAt'] ?? '',
      );
}

class BackupState {
  final List<BackupEntry> backups;
  final bool isLoading;
  final bool isCreating;
  final bool isRestoring;
  final String? message;
  final Map<String, dynamic>? lastBackupData;

  const BackupState({
    this.backups = const [],
    this.isLoading = false,
    this.isCreating = false,
    this.isRestoring = false,
    this.message,
    this.lastBackupData,
  });

  BackupState copyWith({
    List<BackupEntry>? backups,
    bool? isLoading,
    bool? isCreating,
    bool? isRestoring,
    String? message,
    Map<String, dynamic>? lastBackupData,
  }) {
    return BackupState(
      backups: backups ?? this.backups,
      isLoading: isLoading ?? this.isLoading,
      isCreating: isCreating ?? this.isCreating,
      isRestoring: isRestoring ?? this.isRestoring,
      message: message,
      lastBackupData: lastBackupData ?? this.lastBackupData,
    );
  }
}

class BackupNotifier extends StateNotifier<BackupState> {
  final ApiService _api;

  BackupNotifier(this._api) : super(const BackupState());

  Future<void> loadBackups() async {
    state = state.copyWith(isLoading: true, message: null);
    try {
      final res = await _api.get('/admin/backup/list');
      final list = (res['backups'] as List<dynamic>? ?? [])
          .map((e) => BackupEntry.fromJson(e as Map<String, dynamic>))
          .toList();
      state = state.copyWith(backups: list, isLoading: false);
    } catch (e) {
      state =
          state.copyWith(isLoading: false, message: '❌ Failed to load backups');
    }
  }

  Future<void> createBackup() async {
    state = state.copyWith(isCreating: true, message: null);
    try {
      final res = await _api.get('/admin/backup');
      state = state.copyWith(
        isCreating: false,
        message:
            '✅ Backup created: ${res['filename']} (${_formatSize(res['sizeBytes'] ?? 0)})',
        lastBackupData: res['data'] as Map<String, dynamic>?,
      );
      await loadBackups();
    } catch (e) {
      state = state.copyWith(
          isCreating: false, message: '❌ Failed to create backup: $e');
    }
  }

  Future<void> restoreBackup(
    int backupId, {
    bool restoreConfig = true,
    bool restorePages = true,
    bool restoreTags = true,
    bool restoreTemplates = true,
  }) async {
    state = state.copyWith(isRestoring: true, message: null);
    try {
      final res = await _api.post('/admin/backup/restore', {
        'backupId': backupId,
        'restoreConfig': restoreConfig,
        'restorePages': restorePages,
        'restoreTags': restoreTags,
        'restoreTemplates': restoreTemplates,
      });
      state = state.copyWith(
        isRestoring: false,
        message:
            '✅ Restored: ${(res['restored'] as List?)?.join(', ') ?? 'ok'}',
      );
    } catch (e) {
      state =
          state.copyWith(isRestoring: false, message: '❌ Restore failed: $e');
    }
  }

  Future<void> deleteBackup(int backupId) async {
    try {
      await _api.del('/admin/backup/$backupId');
      state = state.copyWith(message: '✅ Backup deleted');
      await loadBackups();
    } catch (e) {
      state = state.copyWith(message: '❌ Delete failed: $e');
    }
  }

  String _formatSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}

final backupProvider =
    StateNotifierProvider<BackupNotifier, BackupState>((ref) {
  final api = ref.watch(apiServiceProvider);
  return BackupNotifier(api);
});
