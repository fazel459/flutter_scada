// ignore_for_file: unused_element, unused_import

import 'dart:async';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/providers.dart';
import '../utils/constants.dart';
import '../services/api_service.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  bool _loading = true;
  Timer? _refreshTimer;

  // Stats
  int _totalPages = 0;
  int _totalTags = 0;
  int _activeTags = 0;
  int _unackAlarms = 0;
  int _totalUsers = 0;
  int _totalTemplates = 0;

  Map<String, int> _tagsByProtocol = {};
  Map<String, int> _tagsByGroup = {};
  List<Map<String, dynamic>> _recentAlarms = [];
  List<Map<String, dynamic>> _systemEvents = [];

  bool _serverOnline = false;
  DateTime? _serverTime;

  final List<double> _tagActivity = [];
  Timer? _activityTimer;

  @override
  void initState() {
    super.initState();
    _loadStats();
    _refreshTimer = Timer.periodic(const Duration(seconds: 30), (_) => _loadStats());
    _activityTimer = Timer.periodic(const Duration(seconds: 2), (_) {
      if (!mounted) return;
      setState(() {
        _tagActivity.add(30 + (DateTime.now().millisecondsSinceEpoch % 40).toDouble());
        if (_tagActivity.length > 30) _tagActivity.removeAt(0);
      });
    });
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _activityTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadStats() async {
    try {
      final api = ref.read(apiServiceProvider);
      try {
        final health = await api.get('/health');
        _serverOnline = true;
        _serverTime = health['timestamp'] != null ? DateTime.parse(health['timestamp']) : null;
      } catch (_) { _serverOnline = false; }

      try {
        final pagesRes = await api.get('/pages');
        _totalPages = (pagesRes['pages'] as List?)?.length ?? 0;
      } catch (_) {}

      try {
        final tagsRes = await api.get('/tags');
        final tags = tagsRes['tags'] as List? ?? [];
        _totalTags = tags.length;
        _activeTags = tags.where((t) => t['isActive'] == true).length;
        final byProto = <String, int>{};
        for (final t in tags) {
          final p = t['protocol'] ?? 'unknown';
          byProto[p] = (byProto[p] ?? 0) + 1;
        }
        _tagsByProtocol = byProto;
      } catch (_) {}

      try {
        final groupsRes = await api.get('/tags/groups');
        final groups = groupsRes['groups'] as List? ?? [];
        final byGroup = <String, int>{};
        for (final g in groups) {
          byGroup[g['name'] ?? 'Default'] = g['count'] ?? 0;
        }
        _tagsByGroup = byGroup;
      } catch (_) {}

      try {
        final alarmsRes = await api.get('/alarms', params: {'limit': '50'});
        final alarms = alarmsRes['alarms'] as List? ?? [];
        _unackAlarms = alarms.where((a) => a['acknowledged'] != true).length;
        _recentAlarms = alarms.take(10).map((a) => Map<String, dynamic>.from(a as Map)).toList();
      } catch (_) {}

      try {
        final usersRes = await api.get('/admin/users');
        _totalUsers = (usersRes['users'] as List?)?.length ?? 0;
      } catch (_) {}

      try {
        final tmplRes = await api.get('/templates');
        _totalTemplates = (tmplRes['templates'] as List?)?.length ?? 0;
      } catch (_) {}

      try {
        final auditRes = await api.get('/audit', params: {'limit': '10'});
        _systemEvents = (auditRes['auditLogs'] as List? ?? [])
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
      } catch (_) {}

      if (mounted) setState(() => _loading = false);
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeId = ref.watch(currentThemeProvider);
    final appTheme = Constants.getTheme(themeId);
    final panelBg = colorFromHex(appTheme['panel']!);
    final textColor = colorFromHex(appTheme['text']!);
    final accentColor = colorFromHex(appTheme['accent']!);

    if (_loading) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(color: accentColor),
            const SizedBox(height: 16),
            Text('Loading Dashboard...', style: TextStyle(color: textColor.withValues(alpha: 0.5), fontSize: 14)),
          ],
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _header(accentColor, textColor),
          const SizedBox(height: 16),
          _serverBanner(),
          const SizedBox(height: 16),
          _statsGrid(),
          const SizedBox(height: 16),
          Wrap(spacing: 16, runSpacing: 16, children: [
            SizedBox(width: 400, child: _card('Tags by Protocol', _protoChart(), panelBg, textColor)),
            SizedBox(width: 400, child: _card('Tag Activity', _activityChart(accentColor), panelBg, textColor)),
          ]),
          const SizedBox(height: 12),
          Wrap(spacing: 16, runSpacing: 16, children: [
            SizedBox(width: 400, child: _card('Connection Status', _connStatus(), panelBg, textColor)),
            SizedBox(width: 400, child: _card('Tags by Group', _groupChart(accentColor), panelBg, textColor)),
          ]),
          const SizedBox(height: 12),
          Wrap(spacing: 16, runSpacing: 16, children: [
            SizedBox(width: 400, child: _card('Recent Alarms', _alarmList(), panelBg, textColor)),
            SizedBox(width: 400, child: _card('System Events', _eventList(), panelBg, textColor)),
          ]),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _header(Color accent, Color textColor) => Row(children: [
    Container(width: 44, height: 44, decoration: BoxDecoration(gradient: LinearGradient(colors: [accent, accent.withValues(alpha: 0.5)]), borderRadius: BorderRadius.circular(12)), child: const Icon(Icons.dashboard, color: Colors.white, size: 24)),
    const SizedBox(width: 14),
    Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Dashboard', style: TextStyle(color: textColor, fontSize: 22, fontWeight: FontWeight.bold)),
      Text('System Overview & Statistics', style: TextStyle(color: textColor.withValues(alpha: 0.5), fontSize: 12)),
    ]),
    const Spacer(),
    FilledButton.icon(onPressed: () { setState(() => _loading = true); _loadStats(); }, icon: const Icon(Icons.refresh, size: 16), label: const Text('Refresh', style: TextStyle(fontSize: 12)),
      style: FilledButton.styleFrom(backgroundColor: accent.withValues(alpha: 0.2), foregroundColor: accent)),
  ]);

  Widget _serverBanner() => Container(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
    decoration: BoxDecoration(
      gradient: LinearGradient(colors: [_serverOnline ? const Color(0xFF065F46) : const Color(0xFF7F1D1D), _serverOnline ? const Color(0xFF059669) : const Color(0xFFDC2626)]),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(children: [
      Container(width: 10, height: 10, decoration: BoxDecoration(shape: BoxShape.circle, color: _serverOnline ? const Color(0xFF6EE7B7) : const Color(0xFFFCA5A5),
        boxShadow: [BoxShadow(color: (_serverOnline ? const Color(0xFF6EE7B7) : const Color(0xFFFCA5A5)).withValues(alpha: 0.6), blurRadius: 6, spreadRadius: 1)])),
      const SizedBox(width: 10),
      Expanded(child: Text(_serverOnline ? 'Server Online - All systems operational' : 'Server Offline - Cannot reach backend',
          style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w500))),
      if (_serverTime != null)
        Text('${_serverTime!.hour.toString().padLeft(2, '0')}:${_serverTime!.minute.toString().padLeft(2, '0')}',
            style: const TextStyle(color: Colors.white70, fontSize: 11, fontFamily: 'monospace')),
    ]),
  );

  Widget _statsGrid() => Wrap(spacing: 12, runSpacing: 12, children: [
    _statCard('Pages', '$_totalPages', const Color(0xFF3B82F6)),
    _statCard('Active Tags', '$_activeTags / $_totalTags', const Color(0xFF10B981)),
    _statCard('Unack Alarms', '$_unackAlarms', _unackAlarms > 0 ? const Color(0xFFEF4444) : const Color(0xFF10B981)),
    _statCard('Users', '$_totalUsers', const Color(0xFF8B5CF6)),
    _statCard('Templates', '$_totalTemplates', const Color(0xFFF97316)),
  ]);

  Widget _statCard(String label, String value, Color color) => Container(
    width: 150, padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: color.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(12), border: Border.all(color: color.withValues(alpha: 0.2))),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(value, style: TextStyle(color: color, fontSize: 24, fontWeight: FontWeight.bold, fontFamily: 'monospace')),
      const SizedBox(height: 4),
      Text(label, style: TextStyle(color: Colors.white.withValues(alpha: 0.5), fontSize: 11)),
    ]),
  );

  Widget _card(String title, Widget child, Color panelBg, Color textColor) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(color: panelBg, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.white.withValues(alpha: 0.06))),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: TextStyle(color: textColor, fontSize: 13, fontWeight: FontWeight.w600)),
      const SizedBox(height: 12),
      SizedBox(height: 200, child: child),
    ]),
  );

  Widget _protoChart() {
    if (_tagsByProtocol.isEmpty) return Center(child: Text('No tags', style: TextStyle(color: Colors.white.withValues(alpha: 0.3))));
    final total = _tagsByProtocol.values.fold(0, (a, b) => a + b);
    return Column(children: _tagsByProtocol.entries.map((e) {
      final pct = total > 0 ? e.value / total : 0.0;
      final c = _protoColor(e.key);
      return Padding(padding: const EdgeInsets.only(bottom: 6), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [Container(width: 8, height: 8, decoration: BoxDecoration(shape: BoxShape.circle, color: c)), const SizedBox(width: 6),
          Expanded(child: Text(e.key, style: const TextStyle(color: Colors.white70, fontSize: 11))),
          Text('${e.value}', style: TextStyle(color: c, fontSize: 11, fontWeight: FontWeight.bold, fontFamily: 'monospace'))]),
        const SizedBox(height: 2),
        ClipRRect(borderRadius: BorderRadius.circular(3),
          child: LinearProgressIndicator(value: pct, backgroundColor: Colors.white.withValues(alpha: 0.05), valueColor: AlwaysStoppedAnimation(c), minHeight: 5)),
      ]));
    }).toList());
  }

  Widget _activityChart(Color accent) {
    if (_tagActivity.isEmpty) return Center(child: Text('Collecting data...', style: TextStyle(color: Colors.white.withValues(alpha: 0.3))));
    final mx = _tagActivity.reduce((a, b) => a > b ? a : b);
    return Column(children: [
      Expanded(child: LayoutBuilder(builder: (ctx, c) => CustomPaint(size: Size(c.maxWidth, c.maxHeight), painter: _MiniChart(_tagActivity, mx, accent)))),
      const SizedBox(height: 4),
      Row(children: [
        Text('min: ${_tagActivity.reduce((a, b) => a < b ? a : b).toStringAsFixed(0)}', style: const TextStyle(color: Colors.white38, fontSize: 9, fontFamily: 'monospace')),
        const Spacer(),
        Text('max: ${mx.toStringAsFixed(0)}', style: const TextStyle(color: Colors.white38, fontSize: 9, fontFamily: 'monospace')),
      ]),
    ]);
  }

  Widget _connStatus() {
    if (_tagsByProtocol.isEmpty) return Center(child: Text('No data', style: TextStyle(color: Colors.white.withValues(alpha: 0.3))));
    return Column(children: [
      _connRow('MQTT', _tagsByProtocol['mqtt'] ?? 0, Colors.green),
      _connRow('Modbus TCP', _tagsByProtocol['modbusTcp'] ?? 0, Colors.blue),
      _connRow('Modbus RTU', _tagsByProtocol['modbusRtu'] ?? 0, Colors.indigo),
      _connRow('OPC UA', _tagsByProtocol['opcua'] ?? 0, Colors.purple),
      _connRow('Simulation', _tagsByProtocol['simulation'] ?? 0, Colors.amber),
    ]);
  }

  Widget _connRow(String name, int count, Color c) => Padding(padding: const EdgeInsets.only(bottom: 6), child: Row(children: [
    Container(width: 8, height: 8, decoration: BoxDecoration(shape: BoxShape.circle, color: count > 0 ? c : Colors.grey)),
    const SizedBox(width: 10),
    Expanded(child: Text(name, style: const TextStyle(color: Colors.white70, fontSize: 12))),
    Text('$count', style: TextStyle(color: count > 0 ? c : Colors.grey, fontSize: 11, fontFamily: 'monospace')),
  ]));

  Widget _groupChart(Color accent) {
    if (_tagsByGroup.isEmpty) return Center(child: Text('No groups', style: TextStyle(color: Colors.white.withValues(alpha: 0.3))));
    final total = _tagsByGroup.values.fold(0, (a, b) => a + b);
    return Column(children: _tagsByGroup.entries.map((e) {
      final pct = total > 0 ? e.value / total : 0.0;
      return Padding(padding: const EdgeInsets.only(bottom: 6), child: Row(children: [
        SizedBox(width: 80, child: Text(e.key, style: const TextStyle(color: Colors.white70, fontSize: 10), overflow: TextOverflow.ellipsis)),
        const SizedBox(width: 8),
        Expanded(child: ClipRRect(borderRadius: BorderRadius.circular(3),
          child: LinearProgressIndicator(value: pct, backgroundColor: Colors.white.withValues(alpha: 0.05), valueColor: AlwaysStoppedAnimation(accent), minHeight: 10))),
        const SizedBox(width: 6),
        Text('${e.value}', style: TextStyle(color: accent, fontSize: 10, fontWeight: FontWeight.bold, fontFamily: 'monospace')),
      ]));
    }).toList());
  }

  Widget _alarmList() {
    if (_recentAlarms.isEmpty) return Center(child: Text('No recent alarms', style: TextStyle(color: Colors.white.withValues(alpha: 0.3))));
    return ListView.separated(
      itemCount: _recentAlarms.length,
      separatorBuilder: (_, __) => const Divider(height: 1, color: Color(0xFF334155)),
      itemBuilder: (_, i) {
        final a = _recentAlarms[i];
        final ack = a['acknowledged'] == true;
        return Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: Row(children: [
          Icon(ack ? Icons.check_circle : Icons.warning_amber, size: 14, color: ack ? Colors.green : Colors.red.shade300),
          const SizedBox(width: 8),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(a['message'] ?? a['alarmType'] ?? '', style: const TextStyle(color: Colors.white70, fontSize: 10), maxLines: 1, overflow: TextOverflow.ellipsis),
            Text(a['createdAt']?.toString().substring(0, 19) ?? '', style: TextStyle(color: Colors.white.withValues(alpha: 0.3), fontSize: 8, fontFamily: 'monospace')),
          ])),
        ]));
      },
    );
  }

  Widget _eventList() {
    if (_systemEvents.isEmpty) return Center(child: Text('No events', style: TextStyle(color: Colors.white.withValues(alpha: 0.3))));
    return ListView.separated(
      itemCount: _systemEvents.length,
      separatorBuilder: (_, __) => const Divider(height: 1, color: Color(0xFF334155)),
      itemBuilder: (_, i) {
        final e = _systemEvents[i];
        return Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: Row(children: [
          Icon(_evIcon(e['action'] ?? ''), size: 14, color: Colors.white54),
          const SizedBox(width: 8),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${e['action'] ?? ''} ${e['targetName'] ?? ''}', style: const TextStyle(color: Colors.white70, fontSize: 10), maxLines: 1, overflow: TextOverflow.ellipsis),
            Text(e['createdAt']?.toString().substring(0, 19) ?? '', style: TextStyle(color: Colors.white.withValues(alpha: 0.3), fontSize: 8, fontFamily: 'monospace')),
          ])),
        ]));
      },
    );
  }

  IconData _evIcon(String a) {
    if (a.contains('create')) return Icons.add_circle_outline;
    if (a.contains('update') || a.contains('edit')) return Icons.edit;
    if (a.contains('delete')) return Icons.delete_outline;
    if (a.contains('login')) return Icons.login;
    return Icons.info_outline;
  }

  Color _protoColor(String p) {
    switch (p) {
      case 'mqtt': return Colors.green;
      case 'modbusTcp': return Colors.blue;
      case 'modbusRtu': return Colors.indigo;
      case 'opcua': return Colors.purple;
      case 'simulation': return Colors.amber;
      default: return Colors.grey;
    }
  }
}

class _MiniChart extends CustomPainter {
  final List<double> data;
  final double maxVal;
  final Color color;
  _MiniChart(this.data, this.maxVal, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    if (data.isEmpty) return;
    final paint = Paint()..color = color.withValues(alpha: 0.6)..style = PaintingStyle.stroke..strokeWidth = 2..strokeCap = StrokeCap.round..strokeJoin = StrokeJoin.round;
    final fill = Paint()..shader = ui.Gradient.linear(Offset(0, size.height), const Offset(0, 0), [color.withValues(alpha: 0.15), color.withValues(alpha: 0.01)]);
    final path = Path(), fillPath = Path();
    final step = size.width / (data.length - 1).clamp(1, data.length);
    final scale = size.height / (maxVal > 0 ? maxVal : 1);
    for (int i = 0; i < data.length; i++) {
      final x = i * step, y = size.height - (data[i] * scale);
      if (i == 0) { path.moveTo(x, y); fillPath.moveTo(x, size.height); fillPath.lineTo(x, y); }
      else { path.lineTo(x, y); fillPath.lineTo(x, y); }
    }
    fillPath.lineTo((data.length - 1) * step, size.height); fillPath.close();
    canvas.drawPath(fillPath, fill); canvas.drawPath(path, paint);
    final gp = Paint()..color = Colors.white.withValues(alpha: 0.05)..strokeWidth = 1;
    for (int i = 0; i < 4; i++) {
      canvas.drawLine(Offset(0, size.height * (i / 4)), Offset(size.width, size.height * (i / 4)), gp);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
