import 'package:dio/dio.dart';
import '../config/app_config.dart';
import '../models/user_model.dart';
import '../models/page_model.dart';
import '../models/alarm_model.dart';

class ApiService {
  static const String baseUrl = AppConfig.apiBaseUrl;

  final Dio _dio = Dio(BaseOptions(
    baseUrl: baseUrl,
    connectTimeout: AppConfig.connectionTimeout,
    receiveTimeout: AppConfig.receiveTimeout,
    headers: {'Content-Type': 'application/json'},
  ));

  String? _token;
  String? get token => _token;

  void setToken(String? token) {
    _token = token;
    if (token != null) {
      _dio.options.headers['Authorization'] = 'Bearer $token';
    } else {
      _dio.options.headers.remove('Authorization');
    }
  }

  // =================== AUTH ===================
  Future<AuthResponse> login(String username, String password) async {
    final res = await _dio.post('/auth/login', data: {'username': username, 'password': password});
    return AuthResponse.fromJson(res.data);
  }

  Future<AuthResponse> register(String username, String email, String password, String? displayName) async {
    final res = await _dio.post('/auth/register', data: {
      'username': username,
      'email': email,
      'password': password,
      'displayName': displayName,
    });
    return AuthResponse.fromJson(res.data);
  }

  Future<User> getMe() async {
    final res = await _dio.get('/auth/me');
    return User.fromJson(res.data['user']);
  }

  // =================== PAGES ===================
  Future<List<PageSummary>> getPages() async {
    final res = await _dio.get('/pages');
    final List pages = res.data['pages'];
    return pages.map((p) => PageSummary.fromJson(p)).toList();
  }

  Future<ScadaPage> getPage(String id) async {
    final res = await _dio.get('/pages/$id');
    return ScadaPage.fromJson(res.data['page']);
  }

  Future<String> createPage(Map<String, dynamic> data) async {
    final res = await _dio.post('/pages', data: data);
    return res.data['id'];
  }

  Future<void> updatePage(String id, Map<String, dynamic> data) async {
    await _dio.put('/pages/$id', data: data);
  }

  Future<void> deletePage(String id) async {
    await _dio.delete('/pages/$id');
  }

  // =================== TAGS ===================
  Future<Map<String, dynamic>> getTags({
    String? group,
    String? protocol,
    bool? active,
    String? search,
    int page = 1,
    int limit = 50,
  }) async {
    final params = <String, dynamic>{
      'page': page,
      'limit': limit,
    };
    if (group != null) params['group'] = group;
    if (protocol != null) params['protocol'] = protocol;
    if (active != null) params['active'] = active.toString();
    if (search != null) params['search'] = search;

    final res = await _dio.get('/tags', queryParameters: params);
    return res.data;
  }

  // =================== ALARMS ===================
  Future<List<AlarmLog>> getAlarms({String? pageId, int limit = 100}) async {
    final query = <String, dynamic>{'limit': limit};
    if (pageId != null) query['pageId'] = pageId;
    final res = await _dio.get('/alarms', queryParameters: query);
    final List alarms = res.data['alarms'];
    return alarms.map((a) => AlarmLog.fromJson(a)).toList();
  }

  Future<void> createAlarm(Map<String, dynamic> data) async {
    await _dio.post('/alarms', data: data);
  }

  Future<void> acknowledgeAlarm(int alarmId) async {
    await _dio.post('/alarms/acknowledge', data: {'alarmId': alarmId});
  }

  Future<int> acknowledgeAllAlarms() async {
    final res = await _dio.post('/alarms/acknowledge-all');
    return res.data['updatedCount'] ?? 0;
  }

  Future<void> deleteAlarm(int alarmId) async {
    await _dio.delete('/alarms/$alarmId');
  }

  Future<void> updateAlarm(int alarmId, {double? threshold, String? message}) async {
    await _dio.put('/alarms/$alarmId', data: {
      if (threshold != null) 'threshold': threshold,
      if (message != null) 'message': message,
    });
  }

  // =================== DATA SOURCES ===================
  Future<List<Map<String, dynamic>>> getDataSources() async {
    final res = await _dio.get('/datasources');
    final List sources = res.data['sources'];
    return sources.map((s) => s as Map<String, dynamic>).toList();
  }

  Future<String> createDataSource(Map<String, dynamic> data) async {
    final res = await _dio.post('/datasources', data: data);
    return res.data['id'];
  }

  Future<void> deleteDataSource(String id) async {
    await _dio.delete('/datasources', data: {'id': id});
  }

  // =================== ADMIN ===================
  Future<List<User>> getUsers() async {
    final res = await _dio.get('/admin/users');
    final List users = res.data['users'];
    return users.map((u) => User.fromJson(u)).toList();
  }

  Future<void> updateUser(String userId, Map<String, dynamic> data) async {
    await _dio.put('/admin/users', data: {'userId': userId, ...data});
  }

  // =================== DATA HISTORY ===================
  Future<Map<String, dynamic>> fetchDataHistory({
    required String widgetId,
    String? tagName,
    DateTime? from,
    DateTime? to,
    int limit = 200,
    String? aggregate,
  }) async {
    final params = <String, String>{
      'limit': limit.toString(),
    };
    if (tagName != null) params['tagName'] = tagName;
    if (from != null) params['from'] = from.toIso8601String();
    if (to != null) params['to'] = to.toIso8601String();
    if (aggregate != null) params['aggregate'] = aggregate;

    return await get('/data/history/$widgetId', params: params);
  }

  // =================== DATA WRITE ===================
  /// Write a value to a tag (for switches, sliders, etc.)
  Future<void> writeData({
    required String tagId,
    required double value,
    String? widgetId,
  }) async {
    await _dio.post('/data/write', data: {
      'tagId': tagId,
      'value': value,
      if (widgetId != null) 'widgetId': widgetId,
    });
  }

  // =================== DATA LATEST ===================
  /// Get latest values for multiple tags
  Future<Map<String, dynamic>> getLatestData(List<String> tagNames) async {
    final res = await _dio.get('/data/latest', queryParameters: {
      'tags': tagNames.join(','),
    });
    return res.data;
  }

  // =================== IMAGE UPLOAD ===================
  Future<String> uploadImage({
    required String filename,
    required String base64Data,
    String? widgetId,
    String? stateKey,
  }) async {
    final res = await _dio.post('/images/upload', data: {
      'filename': filename,
      'data': base64Data,
      'widgetId': widgetId,
      'stateKey': stateKey,
    });
    return res.data['imageUrl'] as String;
  }

  // =================== GENERIC METHODS ===================
  Future<Map<String, dynamic>> get(String path, {Map<String, String>? params}) async {
    final res = await _dio.get(path, queryParameters: params);
    return res.data;
  }

  Future<Map<String, dynamic>> post(String path, Map<String, dynamic> data) async {
    final res = await _dio.post(path, data: data);
    return res.data;
  }

  Future<Map<String, dynamic>> put(String path, Map<String, dynamic> data) async {
    final res = await _dio.put(path, data: data);
    return res.data;
  }

  Future<Map<String, dynamic>> del(String path) async {
    final res = await _dio.delete(path);
    return res.data;
  }
}
