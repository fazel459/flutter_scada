import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../config/app_config.dart';

/// WebSocket Client Service for SCADA
///
/// Replaces the old client-side DataSimulationService.
/// Connects to the backend WebSocket, subscribes to the current page,
/// and receives real-time data batches only for widgets on that page.
///
/// Data format from backend:
/// ```json
/// {
///   "type": "data_batch",
///   "pageId": "...",
///   "updates": [{
///     "widgetId": "...",
///     "value": 75.3,
///     "boolValue": true,
///     "currentState": "open",
///     "quality": "good",
///     "timestamp": "..."
///   }],
///   "serverTime": "..."
/// }
/// ```
class WebSocketService {
  WebSocketChannel? _channel;
  String? _token;
  String? _currentPageId;
  bool _isConnected = false;
  bool _isConnecting = false;
  Timer? _reconnectTimer;
 Timer? _heartbeatTimer;
  int _reconnectAttempts = 0;
  static const int _maxReconnectAttempts = 10;
  static const Duration _baseReconnectDelay = Duration(seconds: 1);
  static const Duration _maxReconnectDelay = Duration(seconds: 30);
  static const Duration _heartbeatInterval = Duration(seconds: 30);

  // Callbacks
  final void Function(List<Map<String, dynamic>> updates) onDataBatch;
  final void Function(String message) onError;
  final VoidCallback onConnected;
  final VoidCallback onDisconnected;

  WebSocketService({
    required this.onDataBatch,
    required this.onError,
    required this.onConnected,
    required this.onDisconnected,
  });

  /// Get WebSocket URL from API base URL
  String get _wsUrl {
    // Convert http://localhost:3000/api -> ws://localhost:3000/ws
    const apiUrl = AppConfig.apiBaseUrl;
    const wsSuffix = '/ws';
    final wsBase = apiUrl
        .replaceFirst('https://', 'wss://')
        .replaceFirst('http://', 'ws://')
        .replaceFirst('/api', '');
    return '$wsBase$wsSuffix';
  }

  /// Connect to backend WebSocket
  Future<void> connect({String? token}) async {
    if (_isConnected || _isConnecting) return;

    _isConnecting = true;
    _token = token;

    try {
      final uri = Uri.parse(_wsUrl);
      debugPrint('🔌 WebSocket connecting to $uri');

      _channel = WebSocketChannel.connect(uri);

      // Wait for connection
      await _channel!.ready;

      _isConnected = true;
      _isConnecting = false;
      _reconnectAttempts = 0;
      debugPrint('✅ WebSocket connected');

      // Start listening for messages
      _startListening();

      // Start heartbeat
      _startHeartbeat();

      // Send auth if token is available
      if (_token != null) {
        _send({'type': 'auth', 'token': _token});
      }

      // Re-subscribe to page if we were subscribed before
      if (_currentPageId != null) {
        subscribePage(_currentPageId!);
      }

      onConnected();
    } catch (e) {
      _isConnecting = false;
      debugPrint('❌ WebSocket connection failed: $e');
      _scheduleReconnect();
      onError('Connection failed: $e');
    }
  }

  /// Listen for incoming messages
  void _startListening() {
    _channel!.stream.listen(
      (message) {
        try {
          final data = jsonDecode(message as String) as Map<String, dynamic>;
          _handleMessage(data);
        } catch (e) {
          debugPrint('⚠️ WebSocket message parse error: $e');
        }
      },
      onError: (error) {
        debugPrint('❌ WebSocket stream error: $error');
        _handleDisconnect();
      },
      onDone: () {
        debugPrint('📡 WebSocket connection closed');
        _handleDisconnect();
      },
      cancelOnError: false,
    );
  }

  /// Handle incoming message
  void _handleMessage(Map<String, dynamic> data) {
    final type = data['type'] as String?;

    switch (type) {
      case 'connected':
        debugPrint('✅ WebSocket: ${data['message']}');
        break;

      case 'auth_success':
        debugPrint('✅ WebSocket authenticated: userId=${data['userId']}');
        break;

      case 'auth_failed':
        debugPrint('❌ WebSocket auth failed: ${data['message']}');
        onError('Authentication failed: ${data['message']}');
        break;

      case 'subscribed':
        debugPrint('📥 WebSocket subscribed to page: ${data['pageId']}');
        break;

      case 'unsubscribed':
        debugPrint('📤 WebSocket unsubscribed');
        break;

      case 'data_batch':
        _handleDataBatch(data);
        break;

      case 'write_ack':
        debugPrint('✅ Write acknowledged: widget=${data['widgetId']} value=${data['value']}');
        break;

      case 'pong':
        // Heartbeat response
        break;

      case 'error':
        debugPrint('❌ WebSocket server error: ${data['message']}');
        onError(data['message'] ?? 'Unknown server error');
        break;

      default:
        debugPrint('⚠️ Unknown message type: $type');
    }
  }

  /// Handle data batch from server
  void _handleDataBatch(Map<String, dynamic> data) {
    final updates = data['updates'] as List<dynamic>?;
    if (updates == null || updates.isEmpty) return;

    // Convert to List<Map<String, dynamic>>
    final parsedUpdates = updates
        .map((u) => u as Map<String, dynamic>)
        .toList();

    // Forward to callback
    onDataBatch(parsedUpdates);
  }

  /// Subscribe to a page - only data for this page's widgets will be sent
  void subscribePage(String pageId) {
    _currentPageId = pageId;
    _send({'type': 'subscribe_page', 'pageId': pageId});
  }

  /// Unsubscribe from current page
  void unsubscribe() {
    _currentPageId = null;
    _send({'type': 'unsubscribe'});
  }

  /// Write a value to a widget (for switches, sliders, etc.)
  void writeValue(String widgetId, double value, {String? tagId, String? label}) {
    _send({
      'type': 'write',
      'widgetId': widgetId,
      'value': value,
      if (tagId != null) 'tagId': tagId,
      if (label != null) 'label': label,
    });
  }

  /// Send a ping to keep connection alive
  void ping() {
    _send({'type': 'ping'});
  }

  /// Send raw JSON message
  void _send(Map<String, dynamic> data) {
    if (_channel != null && _isConnected) {
      _channel!.sink.add(jsonEncode(data));
    }
  }

  /// Start heartbeat timer - sends ping every 30s to keep connection alive
  void _startHeartbeat() {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = Timer.periodic(_heartbeatInterval, (_) {
      ping();
    });
  }

  /// Stop heartbeat timer
  void _stopHeartbeat() {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;
  }

  /// Disconnect from WebSocket
  void disconnect() {
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    _stopHeartbeat();
    _reconnectAttempts = 0;

    if (_channel != null) {
      _channel!.sink.close();
      _channel = null;
    }

    _isConnected = false;
    _isConnecting = false;
    _currentPageId = null;
    debugPrint('🔌 WebSocket disconnected');
  }

  /// Handle unexpected disconnect
  void _handleDisconnect() {
    _isConnected = false;
    _channel = null;
    onDisconnected();
    _scheduleReconnect();
  }

  /// Schedule reconnection with exponential backoff
  void _scheduleReconnect() {
    if (_reconnectAttempts >= _maxReconnectAttempts) {
      debugPrint('❌ Max reconnect attempts reached');
      onError('Connection lost. Max reconnect attempts reached.');
      return;
    }

    _reconnectTimer?.cancel();
    final delayMs = (_baseReconnectDelay.inMilliseconds * (1 << _reconnectAttempts))
        .clamp(_baseReconnectDelay.inMilliseconds, _maxReconnectDelay.inMilliseconds);
    final delay = Duration(milliseconds: delayMs);
    _reconnectTimer = Timer(delay, () {
      _reconnectAttempts++;
      debugPrint('🔄 Reconnecting (attempt $_reconnectAttempts/$_maxReconnectAttempts, delay ${delay.inSeconds}s)...');
      connect(token: _token);
    });
  }

  /// Check if connected
  bool get isConnected => _isConnected;

  /// Get current page ID
  String? get currentPageId => _currentPageId;

  /// Clean up resources
  void dispose() {
    disconnect();
  }
}
