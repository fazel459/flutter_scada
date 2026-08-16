// ignore_for_file: use_build_context_synchronously

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/providers.dart';
import '../utils/constants.dart';

class AuditLogViewer extends ConsumerStatefulWidget {
  const AuditLogViewer({super.key});

  @override
  ConsumerState<AuditLogViewer> createState() => _AuditLogViewerState();
}

class _AuditLogViewerState extends ConsumerState<AuditLogViewer> {
  List<Map<String, dynamic>> _logs = [];
  bool _loading = true;
  String? _error;
  Timer? _refreshTimer;

  // Filters
  String _actionFilter = '';
  String _userFilter = '';
  String _searchQuery = '';
  DateTimeRange? _dateRange;

  @override
  void initState() {
    super.initState();
    _loadLogs();
    _refreshTimer = Timer.periodic(const Duration(seconds: 15), (_) => _loadLogs());
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadLogs() async {
    try {
      final api = ref.read(apiServiceProvider);
      final params = <String, dynamic>{'limit': '100'};
      if (_actionFilter.isNotEmpty) params['action'] = _actionFilter;
      if (_userFilter.isNotEmpty) params['userId'] = _userFilter;
      if (_dateRange != null) {
        params['from'] = _dateRange!.start.toIso8601String();
        params['to'] = _dateRange!.end.toIso8601String();
      }
      final res = await api.get('/audit', params: params);
      if (mounted) {
        setState(() {
          _logs = (res['logs'] as List? ?? []).map((e) => Map<String, dynamic>.from(e as Map)).toList();
          _loading = false;
          _error = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() { _loading = false; _error = e.toString(); });
    }
  }

  List<Map<String, dynamic>> get _filteredLogs {
    var list = _logs;
    if (_searchQuery.isNotEmpty) {
      final q = _searchQuery.toLowerCase();
      list = list.where((l) =>
        (l['action']?.toString().toLowerCase().contains(q) ?? false) ||
        (l['targetName']?.toString().toLowerCase().contains(q) ?? false) ||
        (l['username']?.toString().toLowerCase().contains(q) ?? false)
      ).toList();
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final themeId = ref.watch(currentThemeProvider);
    final colors = Constants.getTheme(themeId);
    final panelBg = colorFromHex(colors['panel']!);
    final textColor = colorFromHex(colors['text']!);
    final accentColor = colorFromHex(colors['accent']!);
    final bgColor = colorFromHex(colors['bg']!);

    return Container(
      padding: const EdgeInsets.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Header
        Row(children: [
          Container(width: 40, height: 40,
            decoration: BoxDecoration(gradient: LinearGradient(colors: [accentColor, accentColor.withValues(alpha: 0.5)]), borderRadius: BorderRadius.circular(10)),
            child: const Icon(Icons.history, color: Colors.white, size: 22)),
          const SizedBox(width: 12),
          Text('Audit Log Viewer', style: TextStyle(color: textColor, fontSize: 20, fontWeight: FontWeight.bold)),
          const Spacer(),
          Text('${_filteredLogs.length} entries', style: TextStyle(color: textColor.withValues(alpha: 0.4), fontSize: 11, fontFamily: 'monospace')),
          const SizedBox(width: 12),
          FilledButton.icon(
            onPressed: () => setState(() { _loading = true; _loadLogs(); }),
            icon: const Icon(Icons.refresh, size: 16),
            label: const Text('Refresh', style: TextStyle(fontSize: 12)),
            style: FilledButton.styleFrom(backgroundColor: accentColor.withValues(alpha: 0.2), foregroundColor: accentColor)),
        ]),
        const SizedBox(height: 12),

        // Filters row
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: panelBg, borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.white.withValues(alpha: 0.06))),
          child: Column(children: [
            Row(children: [
              Expanded(child: TextField(
                style: TextStyle(color: textColor, fontSize: 12),
                decoration: InputDecoration(
                  hintText: 'Search logs...',
                  hintStyle: TextStyle(color: textColor.withValues(alpha: 0.3), fontSize: 12),
                  prefixIcon: Icon(Icons.search, color: textColor.withValues(alpha: 0.3), size: 18),
                  filled: true, fillColor: bgColor,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(6), borderSide: BorderSide.none),
                ),
                onChanged: (v) => setState(() => _searchQuery = v),
              )),
              const SizedBox(width: 12),
              _filterDropdown('Action', ['', 'create', 'update', 'delete', 'login', 'logout'], _actionFilter, (v) => setState(() { _actionFilter = v ?? ''; _loadLogs(); }), textColor, bgColor),
              const SizedBox(width: 8),
              _filterDropdown('User', ['', ..._logs.map((l) => l['username']?.toString() ?? '').toSet().where((n) => n.isNotEmpty)], _userFilter, (v) => setState(() { _userFilter = v ?? ''; _loadLogs(); }), textColor, bgColor),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () async {
                  final picked = await showDateRangePicker(
                    context: context,
                    firstDate: DateTime(2024), lastDate: DateTime.now(),
                    initialDateRange: _dateRange,
                    builder: (ctx, child) => Theme(data: Theme.of(context).copyWith(
                      colorScheme: const ColorScheme.dark(primary: Color(0xFF3B82F6), surface: Color(0xFF1E293B))), child: child!),
                  );
                  if (picked != null) { setState(() => _dateRange = picked); _loadLogs(); }
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(color: bgColor, borderRadius: BorderRadius.circular(6)),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.date_range, size: 14, color: textColor.withValues(alpha: 0.5)),
                    const SizedBox(width: 6),
                    Text(_dateRange != null
                        ? '${_dateRange!.start.month}/${_dateRange!.start.day} - ${_dateRange!.end.month}/${_dateRange!.end.day}'
                        : 'Date Range',
                        style: TextStyle(color: textColor.withValues(alpha: 0.5), fontSize: 11)),
                    if (_dateRange != null) ...[
                      const SizedBox(width: 4),
                      GestureDetector(onTap: () { setState(() => _dateRange = null); _loadLogs(); },
                          child: Icon(Icons.close, size: 14, color: textColor.withValues(alpha: 0.3))),
                    ],
                  ]),
                ),
              ),
            ]),
          ]),
        ),
        const SizedBox(height: 12),

        // Logs table
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
                  ? Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Icon(Icons.error_outline, color: textColor.withValues(alpha: 0.3), size: 40),
                      const SizedBox(height: 8),
                      Text('Failed to load logs', style: TextStyle(color: textColor.withValues(alpha: 0.5))),
                    ]))
                  : _filteredLogs.isEmpty
                      ? Center(child: Text('No audit logs found', style: TextStyle(color: textColor.withValues(alpha: 0.4))))
                      : ListView.builder(
                          itemCount: _filteredLogs.length,
                          itemBuilder: (ctx, i) => _logEntry(_filteredLogs[i], textColor, panelBg, bgColor),
                        ),
        ),
      ]),
    );
  }

  Widget _filterDropdown(String label, List<String> items, String current, ValueChanged<String?> onChanged, Color textColor, Color bgColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(color: bgColor, borderRadius: BorderRadius.circular(6)),
      child: DropdownButton<String>(
        value: current.isEmpty ? null : current,
        hint: Text(label, style: TextStyle(color: textColor.withValues(alpha: 0.5), fontSize: 11)),
        dropdownColor: bgColor,
        style: TextStyle(color: textColor, fontSize: 11),
        underline: const SizedBox(),
        icon: Icon(Icons.arrow_drop_down, size: 18, color: textColor.withValues(alpha: 0.5)),
        items: items.map((s) => DropdownMenuItem(value: s.isEmpty ? null : s, child: Text(s.isEmpty ? 'All' : s, style: TextStyle(fontSize: 11, color: s == current ? const Color(0xFF3B82F6) : textColor)))).toList(),
        onChanged: onChanged,
      ),
    );
  }

  Widget _logEntry(Map<String, dynamic> entry, Color textColor, Color panelBg, Color bgColor) {
    final action = entry['action']?.toString() ?? '';
    final username = entry['username']?.toString() ?? 'System';
    final target = entry['targetName']?.toString() ?? entry['targetType']?.toString() ?? '';
    final details = entry['details'] as Map<String, dynamic>? ?? {};
    final createdAt = entry['createdAt']?.toString() ?? '';
    final ts = createdAt.length >= 19 ? createdAt.substring(0, 19).replaceAll('T', ' ') : createdAt;

    return Container(
      margin: const EdgeInsets.only(bottom: 4),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(color: panelBg, borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.white.withValues(alpha: 0.04))),
      child: Row(children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(color: _actionColor(action).withValues(alpha: 0.15), borderRadius: BorderRadius.circular(4)),
          child: Text(action.toUpperCase(), style: TextStyle(color: _actionColor(action), fontSize: 9, fontWeight: FontWeight.w700, fontFamily: 'monospace')),
        ),
        const SizedBox(width: 12),
        CircleAvatar(radius: 12, backgroundColor: const Color(0xFF8B5CF6).withValues(alpha: 0.2),
          child: Text(username[0].toUpperCase(), style: const TextStyle(color: Color(0xFF8B5CF6), fontSize: 10))),
        const SizedBox(width: 8),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Text(username, style: TextStyle(color: textColor, fontSize: 11, fontWeight: FontWeight.w500)),
            if (target.isNotEmpty) ...[
              const SizedBox(width: 4),
              Text('\u2192 $target', style: TextStyle(color: textColor.withValues(alpha: 0.5), fontSize: 10)),
            ],
          ]),
          if (details.isNotEmpty)
            Text(details.values.take(2).join(', '), style: TextStyle(color: textColor.withValues(alpha: 0.3), fontSize: 9), maxLines: 1, overflow: TextOverflow.ellipsis),
        ])),
        const SizedBox(width: 8),
        Text(ts, style: TextStyle(color: textColor.withValues(alpha: 0.3), fontSize: 9, fontFamily: 'monospace')),
      ]),
    );
  }

  Color _actionColor(String action) {
    switch (action) {
      case 'create': return const Color(0xFF10B981);
      case 'update': return const Color(0xFF3B82F6);
      case 'delete': return const Color(0xFFEF4444);
      case 'login': return const Color(0xFF8B5CF6);
      case 'logout': return const Color(0xFFF97316);
      default: return const Color(0xFF94A3B8);
    }
  }
}
