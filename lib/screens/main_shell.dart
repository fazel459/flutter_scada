// ignore_for_file: deprecated_member_use, prefer_const_constructors

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/providers.dart';
import '../models/enums.dart';
import '../utils/constants.dart';
import '../widgets/sidebar_hover_card.dart';
import 'dashboard_screen.dart';
import 'pages_screen_content.dart';
import 'tag_management_screen.dart';
import 'alarm_panel.dart';import 'report_screen.dart';
import 'user_management_screen.dart';
import 'audit_log_viewer.dart';
import 'template_system_screen.dart';

class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key});

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell> {
  int _selectedIndex = 0;
  bool _sidebarCollapsed = false;

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).user!;
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 768;
    final themeId = ref.watch(currentThemeProvider);
    final appTheme = Constants.getTheme(themeId);
    final textColor = colorFromHex(appTheme['text']!);
    final accentColor = colorFromHex(appTheme['accent']!);
    final sideBg = colorFromHex(appTheme['bg']!);
    final sidePanel = colorFromHex(appTheme['panel']!);

    final menuItems = <_MenuItem>[
      _MenuItem(icon: Icons.dashboard, label: 'داشبورد', labelEn: 'Dashboard'),
      _MenuItem(icon: Icons.pages, label: 'صفحات', labelEn: 'Pages'),
      if (user.role.canDesign)
        _MenuItem(icon: Icons.label, label: 'تگ‌ها', labelEn: 'Tags'),
      _MenuItem(icon: Icons.notifications, label: 'هشدارها', labelEn: 'Alarms'),
      if (user.role.canDesign)
        _MenuItem(icon: Icons.analytics, label: 'گزارش‌ها', labelEn: 'Reports'),
      if (user.role.isAdmin)
        _MenuItem(icon: Icons.admin_panel_settings, label: 'مدیریت', labelEn: 'Admin'),
    ];

    return Scaffold(
      body: Row(
        children: [
          // ─── Sidebar ───
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: isMobile ? 60 : (_sidebarCollapsed ? 70 : 240),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [sideBg, sidePanel],
              ),
              border: Border(
                right: BorderSide(color: textColor.withValues(alpha: 0.12), width: 1),
              ),
            ),
            child: Column(
              children: [
                // Logo
                Container(
                  height: 64,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: textColor.withValues(alpha: 0.08)),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              accentColor,
                              Color.lerp(accentColor, Colors.white, 0.3)!,
                            ],
                          ),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(Icons.settings, color: Colors.white, size: 20),
                      ),
                      if (!_sidebarCollapsed && !isMobile) ...[
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'SCADA',
                            style: TextStyle(
                              color: textColor,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                // Menu items
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: menuItems.length,
                    itemBuilder: (context, index) {
                      final item = menuItems[index];
                      final isSelected = _selectedIndex == index;

                      // Use IconButton when collapsed to avoid ListTile layout overflow
                      if (_sidebarCollapsed || isMobile) {
                        return SidebarHoverCard(
                          title: item.labelEn,
                          subtitle: item.label,
                          accentColor: accentColor,
                          textColor: textColor,
                          backgroundColor: sidePanel,
                          child: Container(
                            margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? accentColor.withValues(alpha: 0.2)
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(8),
                              border: isSelected
                                  ? Border.all(color: accentColor.withValues(alpha: 0.3))
                                  : null,
                            ),
                            child: IconButton(
                              icon: Icon(
                                item.icon,
                                color: isSelected
                                    ? accentColor
                                    : textColor.withValues(alpha: 0.6),
                                size: 22,
                              ),
                              onPressed: () => setState(() => _selectedIndex = index),
                            ),
                          ),
                        );
                      } else {
                        return Container(
                          margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? accentColor.withValues(alpha: 0.2)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(8),
                            border: isSelected
                                ? Border.all(color: accentColor.withValues(alpha: 0.3))
                                : null,
                          ),
                          child: Material(
                            color: Colors.transparent,
                            child: ListTile(
                              dense: true,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                              horizontalTitleGap: 8,
                              minLeadingWidth: 24,
                              minVerticalPadding: 4,
                              leading: Icon(
                                item.icon,
                                color: isSelected
                                    ? accentColor
                                    : textColor.withValues(alpha: 0.6),
                                size: 22,
                              ),
                              title: Text(
                                item.labelEn,
                                style: TextStyle(
                                  color: isSelected
                                      ? textColor
                                      : textColor.withValues(alpha: 0.7),
                                  fontSize: 13,
                                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                                ),
                              ),
                              onTap: () => setState(() => _selectedIndex = index),
                            ),
                          ),
                        );
                      }
                    },
                  ),
                ),

                // ─── Theme Selector (5 themes) ───
                Consumer(
                  builder: (context, ref, _) {
                    final currentTheme = ref.watch(currentThemeProvider);
                    const themes = Constants.themes;
                    final currentIdx = themes.indexWhere((t) => t['id'] == currentTheme);
                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      child: Tooltip(
                        message: 'Theme: ${themes[currentIdx >= 0 ? currentIdx : 0]['label']}',
                        child: IconButton(
                          icon: Icon(
                            currentTheme == 'light' ? Icons.light_mode : Icons.palette,
                            color: textColor.withValues(alpha: 0.5),
                            size: 20,
                          ),
                          onPressed: () {
                            final next = (currentIdx + 1) % themes.length;
                            ref.read(currentThemeProvider.notifier).state = themes[next]['id']!;
                          },
                        ),
                      ),
                    );
                  },
                ),

                // Collapse button
                if (!isMobile)
                  Container(
                    decoration: BoxDecoration(
                      border: Border(
                        top: BorderSide(color: textColor.withValues(alpha: 0.08)),
                      ),
                    ),
                    child: IconButton(
                      icon: Icon(
                        _sidebarCollapsed ? Icons.chevron_right : Icons.chevron_left,
                        color: textColor.withValues(alpha: 0.5),
                      ),
                      onPressed: () => setState(() => _sidebarCollapsed = !_sidebarCollapsed),
                    ),
                  ),

                // User info
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    border: Border(
                      top: BorderSide(color: textColor.withValues(alpha: 0.08)),
                    ),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 16,
                        backgroundColor: accentColor,
                        child: Text(
                          (user.displayName ?? user.username).substring(0, 1).toUpperCase(),
                          style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                        ),
                      ),
                      if (!_sidebarCollapsed && !isMobile) ...[
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                user.displayName ?? user.username,
                                style: TextStyle(color: textColor, fontSize: 12),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                user.role.label,
                                style: TextStyle(color: textColor.withValues(alpha: 0.5), fontSize: 10),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: Icon(Icons.logout, color: textColor.withValues(alpha: 0.5), size: 18),
                          onPressed: () => ref.read(authProvider.notifier).logout(),
                          tooltip: 'Logout',
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),

          // ─── Main Content ───
          Expanded(
            child: Consumer(
              builder: (context, ref, _) {
                final themeId = ref.watch(currentThemeProvider);
                final appTheme = Constants.getTheme(themeId);
                final bgColor = colorFromHex(appTheme['bg']!);
                return Container(
                  color: bgColor,
                  child: _buildContent(menuItems[_selectedIndex].labelEn),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(String page) {
    switch (page) {
      case 'Dashboard':
        return const DashboardScreen();
      case 'Pages':
        return const PagesScreenContent();
      case 'Tags':
        return const TagManagementScreen();
      case 'Alarms':
        return const AlarmPanel();
      case 'Reports':
        return const ReportScreen(pageId: '');
      case 'Admin':
        return _buildAdminContent();
      default:
        return const DashboardScreen();
    }
  }

  int _adminTabIndex = 0;

  Widget _buildAdminContent() {
    final themeId = ref.watch(currentThemeProvider);
    final appTheme = Constants.getTheme(themeId);
    final textColor = colorFromHex(appTheme['text']!);
    final accentColor = colorFromHex(appTheme['accent']!);
    final borderColor = colorFromHex(appTheme['text']!).withValues(alpha: 0.15);

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.admin_panel_settings, color: textColor.withValues(alpha: 0.7), size: 24),
              const SizedBox(width: 12),
              Text('Administration',
                  style: TextStyle(color: textColor, fontSize: 22, fontWeight: FontWeight.bold)),
              const Spacer(),
            ],
          ),
          const SizedBox(height: 16),
          // Scrollable tabs row
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _adminTab('Users', Icons.people, 0, accentColor, textColor, borderColor),
                const SizedBox(width: 8),
                _adminTab('Audit Logs', Icons.history, 4, accentColor, textColor, borderColor),
                const SizedBox(width: 8),
                _adminTab('Server Config', Icons.dns, 1, accentColor, textColor, borderColor),
                const SizedBox(width: 8),
                _adminTab('System Status', Icons.monitor_heart, 2, accentColor, textColor, borderColor),
                const SizedBox(width: 8),
                _adminTab('Backup / Restore', Icons.backup, 3, accentColor, textColor, borderColor),
                const SizedBox(width: 8),
                _adminTab('Templates', Icons.widgets, 5, accentColor, textColor, borderColor),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Expanded(
            child: IndexedStack(
              index: _adminTabIndex,
              children: [
                _buildUsersTab(),
                const _ServerSettingsTab(),
                const _SystemStatusTab(),
                const _BackupRestoreTab(),
                const AuditLogViewer(),
                const TemplateSystemScreen(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _adminTab(String label, IconData icon, int index, Color accent, Color textColor, Color borderColor) {
    final isSelected = _adminTabIndex == index;
    return GestureDetector(
      onTap: () => setState(() => _adminTabIndex = index),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected
              ? accent.withValues(alpha: 0.2)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected
                ? accent.withValues(alpha: 0.3)
                : borderColor,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: isSelected ? accent : textColor.withValues(alpha: 0.5)),
            const SizedBox(width: 8),
            Text(label,
                style: TextStyle(
                  color: isSelected ? textColor : textColor.withValues(alpha: 0.7),
                  fontSize: 13,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                )),
          ],
        ),
      ),
    );
  }

  Widget _buildUsersTab() {
    return const UserManagementScreen();
  }
}

// ==================== Server Settings Tab ====================

class _ServerSettingsTab extends ConsumerStatefulWidget {
  const _ServerSettingsTab();

  @override
  ConsumerState<_ServerSettingsTab> createState() => _ServerSettingsTabState();
}

class _ServerSettingsTabState extends ConsumerState<_ServerSettingsTab> {
  bool _saving = false;
  bool _loaded = false;
  String? _saveMessage;

  // Test connection results
  String? _mqttTestResult;
  String? _modbusTestResult;
  String? _opcuaTestResult;

  // Controllers for each config section
  final _wsHostCtrl = TextEditingController();
  final _wsPortCtrl = TextEditingController();

  final _modbusHostCtrl = TextEditingController();
  final _modbusPortCtrl = TextEditingController();
  final _modbusUnitCtrl = TextEditingController();

  final _mqttBrokerCtrl = TextEditingController();
  final _mqttPortCtrl = TextEditingController();

  final _opcuaEndpointCtrl = TextEditingController();
  final _opcuaModeCtrl = TextEditingController();

  @override
  void dispose() {
    _wsHostCtrl.dispose();
    _wsPortCtrl.dispose();
    _modbusHostCtrl.dispose();
    _modbusPortCtrl.dispose();
    _modbusUnitCtrl.dispose();
    _mqttBrokerCtrl.dispose();
    _mqttPortCtrl.dispose();
    _opcuaEndpointCtrl.dispose();
    _opcuaModeCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final config = ref.watch(serverConfigProvider);
    final themeId = ref.watch(currentThemeProvider);
    final appTheme = Constants.getTheme(themeId);
    final textColor = colorFromHex(appTheme['text']!);
    final accentColor = colorFromHex(appTheme['accent']!);
    final bgColor = colorFromHex(appTheme['bg']!);
    final borderColor = textColor.withValues(alpha: 0.12);

    ref.listen(serverConfigProvider, (prev, next) {
      if (!_wsHostCtrl.text.isNotEmpty && next.websocket.isNotEmpty) {
        _wsHostCtrl.text = next.websocket['host']?.toString() ?? '';
        _wsPortCtrl.text = next.websocket['port']?.toString() ?? '';
        _modbusHostCtrl.text = next.modbus['defaultHost']?.toString() ?? '';
        _modbusPortCtrl.text = next.modbus['defaultPort']?.toString() ?? '';
        _modbusUnitCtrl.text = next.modbus['defaultUnitId']?.toString() ?? '';
        _mqttBrokerCtrl.text = next.mqtt['brokerUrl']?.toString() ?? '';
        _mqttPortCtrl.text = next.mqtt['defaultPort']?.toString() ?? '';
        _opcuaEndpointCtrl.text = next.opcua['endpointUrl']?.toString() ?? '';
        _opcuaModeCtrl.text = next.opcua['securityMode']?.toString() ?? '';
      }
    });

    if (!_loaded) {
      _loaded = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ref.read(serverConfigProvider.notifier).loadConfig();
      });
    }

    return SingleChildScrollView(
      child: Column(
        children: [
          // ─── Simulation Toggle ───
          _sectionCard('🎮 Simulation Mode', [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Data Simulation',
                          style: TextStyle(color: textColor, fontSize: 14)),
                      Text(
                        config.simulationEnabled
                            ? 'Server is generating simulated data'
                            : 'Simulation is OFF - only real data will flow',
                        style: TextStyle(color: textColor.withValues(alpha: 0.5), fontSize: 11),
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: config.simulationEnabled,
                  onChanged: (v) {
                    ref.read(serverConfigProvider.notifier).toggleSimulation(v);
                  },
                  activeColor: const Color(0xFF22C55E),
                ),
              ],
            ),
          ]),
          const SizedBox(height: 16),

          // ─── WebSocket ───
          _sectionCard('📡 WebSocket', [
            _configRow('Host', _wsHostCtrl, hint: '0.0.0.0', textColor: textColor, bgColor: bgColor, borderColor: borderColor, accentColor: accentColor),
            _configRow('Port', _wsPortCtrl, hint: '3000', isNumber: true, textColor: textColor, bgColor: bgColor, borderColor: borderColor, accentColor: accentColor),
          ]),
          const SizedBox(height: 16),

          // ─── Modbus TCP ───
          _sectionCard('🔌 Modbus TCP', [
            _configRow('Default Host', _modbusHostCtrl, hint: '127.0.0.1', textColor: textColor, bgColor: bgColor, borderColor: borderColor, accentColor: accentColor),
            _configRow('Default Port', _modbusPortCtrl, hint: '502', isNumber: true, textColor: textColor, bgColor: bgColor, borderColor: borderColor, accentColor: accentColor),
            _configRow('Default Unit ID', _modbusUnitCtrl, hint: '1', isNumber: true, textColor: textColor, bgColor: bgColor, borderColor: borderColor, accentColor: accentColor),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _actionButton('Test Connection', Icons.wifi_find, () => _testModbus(), accentColor),
                _actionButton('▶ Start', Icons.play_arrow, () => _startModbus(), const Color(0xFF22C55E)),
                _actionButton('⏹ Stop', Icons.stop, () => _stopModbus(), const Color(0xFFEF4444)),
                if (_modbusTestResult != null) _testResultLabel(_modbusTestResult!),
              ],
            ),
          ]),
          const SizedBox(height: 16),

          // ─── MQTT ───
          _sectionCard('📨 MQTT Broker', [
            _configRow('Broker URL', _mqttBrokerCtrl, hint: 'mqtt://broker.hivemq.com:1883', textColor: textColor, bgColor: bgColor, borderColor: borderColor, accentColor: accentColor),
            _configRow('Default Port', _mqttPortCtrl, hint: '1883', isNumber: true, textColor: textColor, bgColor: bgColor, borderColor: borderColor, accentColor: accentColor),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _actionButton('Test Connection', Icons.wifi_find, () => _testMqtt(), accentColor),
                _actionButton('▶ Start', Icons.play_arrow, () => _startMqtt(), const Color(0xFF22C55E)),
                _actionButton('⏹ Stop', Icons.stop, () => _stopMqtt(), const Color(0xFFEF4444)),
                if (_mqttTestResult != null) _testResultLabel(_mqttTestResult!),
              ],
            ),
          ]),
          const SizedBox(height: 16),

          // ─── OPC UA ───
          _sectionCard('🔗 OPC UA', [
            _configRow('Endpoint URL', _opcuaEndpointCtrl, hint: 'opc.tcp://localhost:4840', textColor: textColor, bgColor: bgColor, borderColor: borderColor, accentColor: accentColor),
            _configRow('Security Mode', _opcuaModeCtrl, hint: 'none', textColor: textColor, bgColor: bgColor, borderColor: borderColor, accentColor: accentColor),
            const SizedBox(height: 8),
            Row(
              children: [
                _actionButton('Test Connection', Icons.wifi_find, () => _testOpcua(), accentColor),
                const SizedBox(width: 12),
                if (_opcuaTestResult != null) _testResultLabel(_opcuaTestResult!),
              ],
            ),
          ]),
          const SizedBox(height: 16),

          // ─── Theme Setting ───
          _sectionCard('🎨 Theme', [
            Consumer(
              builder: (context, ref, _) {
                final currentTheme = ref.watch(currentThemeProvider);
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Current: ${currentTheme.toUpperCase()}',
                        style: TextStyle(color: textColor, fontSize: 13)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: Constants.themes.map((t) {
                        final tid = t['id']!;
                        final isActive = currentTheme == tid;
                        return GestureDetector(
                          onTap: () {
                            ref.read(currentThemeProvider.notifier).state = tid;
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: isActive
                                  ? accentColor.withValues(alpha: 0.3)
                                  : Colors.white.withValues(alpha: 0.05),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: isActive
                                    ? accentColor
                                    : borderColor,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 10,
                                  height: 10,
                                  decoration: BoxDecoration(
                                    color: colorFromHex(t['bg']!),
                                    shape: BoxShape.circle,
                                    border: Border.all(color: Colors.white24, width: 1),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(t['label']!,
                                    style: TextStyle(
                                      color: isActive ? textColor : textColor.withValues(alpha: 0.7),
                                      fontSize: 11,
                                    )),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                );
              },
            ),
          ]),
          const SizedBox(height: 16),

          // ─── Save Button ───
          Row(
            children: [
              ElevatedButton.icon(
                onPressed: _saving ? null : _saveAllConfig,
                icon: _saving
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.save, size: 16),
                label: Text(_saving ? 'Saving...' : 'Save All Settings'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF22C55E),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                ),
              ),
              const SizedBox(width: 16),
              if (_saveMessage != null)
                Text(_saveMessage!,
                    style: TextStyle(
                      color: _saveMessage!.contains('✅') ? const Color(0xFF22C55E) : const Color(0xFFEF4444),
                      fontSize: 12,
                    )),
            ],
          ),
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  Widget _sectionCard(String title, List<Widget> children) {
    final themeId = ref.watch(currentThemeProvider);
    final appTheme = Constants.getTheme(themeId);
    final panelBg = colorFromHex(appTheme['panel']!);
    final textColor = colorFromHex(appTheme['text']!);
    final borderColor = textColor.withValues(alpha: 0.12);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: panelBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: TextStyle(color: textColor, fontSize: 14, fontWeight: FontWeight.w600)),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }

  Widget _configRow(String label, TextEditingController ctrl,
      {String? hint, bool isNumber = false, Color? textColor, Color? bgColor, Color? borderColor, Color? accentColor}) {
    final tc = textColor ?? Colors.white;
    final bc = bgColor ?? const Color(0xFF0F172A);
    final bdc = borderColor ?? const Color(0xFF334155).withValues(alpha: 0.5);
    final ac = accentColor ?? const Color(0xFF3B82F6);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          SizedBox(
            width: 140,
            child: Text(label,
                style: TextStyle(color: tc.withValues(alpha: 0.7), fontSize: 12)),
          ),
          Expanded(
            child: TextField(
              controller: ctrl,
              keyboardType: isNumber ? TextInputType.number : TextInputType.text,
              style: TextStyle(color: tc, fontSize: 12),
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: TextStyle(color: tc.withValues(alpha: 0.3), fontSize: 12),
                filled: true,
                fillColor: bc,
                contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(6),
                  borderSide: BorderSide(color: bdc),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(6),
                  borderSide: BorderSide(color: bdc),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(6),
                  borderSide: BorderSide(color: ac, width: 2),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =================== MQTT / Modbus Actions ===================

  Future<void> _testMqtt() async {
    final notifier = ref.read(serverConfigProvider.notifier);
    final result = await notifier.testMqttConnection(_mqttBrokerCtrl.text);
    if (mounted) {
      setState(() {
        _mqttTestResult = result['success'] == true ? '✅ Connected' : '❌ ${result['error'] ?? 'Failed'}';
      });
    }
  }

  Future<void> _testModbus() async {
    final notifier = ref.read(serverConfigProvider.notifier);
    final result = await notifier.testModbusConnection(
      _modbusHostCtrl.text,
      int.tryParse(_modbusPortCtrl.text) ?? 502,
    );
    if (mounted) {
      setState(() {
        _modbusTestResult = result['success'] == true ? '✅ Connected' : '❌ ${result['error'] ?? 'Failed'}';
      });
    }
  }

  Future<void> _testOpcua() async {
    final notifier = ref.read(serverConfigProvider.notifier);
    final result = await notifier.testOpcuaConnection(_opcuaEndpointCtrl.text);
    if (mounted) {
      setState(() {
        _opcuaTestResult = result['success'] == true ? '✅ Connected' : '❌ ${result['error'] ?? 'Failed'}';
      });
    }
  }

  Future<void> _startMqtt() async {
    final notifier = ref.read(serverConfigProvider.notifier);
    final result = await notifier.startMqttConnection(brokerUrl: _mqttBrokerCtrl.text);
    if (mounted) {
      setState(() {
        _mqttTestResult = result['success'] == true ? '✅ Started' : '❌ ${result['error'] ?? 'Failed'}';
      });
    }
  }

  Future<void> _stopMqtt() async {
    final notifier = ref.read(serverConfigProvider.notifier);
    final result = await notifier.stopMqttConnection();
    if (mounted) {
      setState(() {
        _mqttTestResult = result['success'] == true ? '✅ Stopped' : '❌ ${result['error'] ?? 'Failed'}';
      });
    }
  }

  Future<void> _startModbus() async {
    final notifier = ref.read(serverConfigProvider.notifier);
    final result = await notifier.startModbusConnections();
    if (mounted) {
      setState(() {
        _modbusTestResult = result['success'] == true ? '✅ Started' : '❌ ${result['error'] ?? 'Failed'}';
      });
    }
  }

  Future<void> _stopModbus() async {
    final notifier = ref.read(serverConfigProvider.notifier);
    final result = await notifier.stopModbusConnections();
    if (mounted) {
      setState(() {
        _modbusTestResult = result['success'] == true ? '✅ Stopped' : '❌ ${result['error'] ?? 'Failed'}';
      });
    }
  }

  Widget _actionButton(String label, IconData icon, VoidCallback onPressed, Color color) {
    return SizedBox(
      height: 28,
      child: ElevatedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, size: 12),
        label: Text(label, style: const TextStyle(fontSize: 10)),
        style: ElevatedButton.styleFrom(
          backgroundColor: color.withValues(alpha: 0.2),
          foregroundColor: color,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          minimumSize: Size.zero,
          textStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  Widget _testResultLabel(String result) {
    final isSuccess = result.contains('✅');
    return Text(
      result,
      style: TextStyle(
        color: isSuccess ? const Color(0xFF22C55E) : const Color(0xFFEF4444),
        fontSize: 11,
      ),
    );
  }

  Future<void> _saveAllConfig() async {
    setState(() {
      _saving = true;
      _saveMessage = null;
    });

    try {
      final configNotifier = ref.read(serverConfigProvider.notifier);

      await configNotifier.updateConfig('websocket', {
        'host': _wsHostCtrl.text,
        'port': int.tryParse(_wsPortCtrl.text) ?? 3000,
        'path': '/ws',
      });

      await configNotifier.updateConfig('modbus', {
        'defaultHost': _modbusHostCtrl.text,
        'defaultPort': int.tryParse(_modbusPortCtrl.text) ?? 502,
        'defaultUnitId': int.tryParse(_modbusUnitCtrl.text) ?? 1,
      });

      await configNotifier.updateConfig('mqtt', {
        'brokerUrl': _mqttBrokerCtrl.text,
        'defaultPort': int.tryParse(_mqttPortCtrl.text) ?? 1883,
        'clientId': 'scada_server',
      });

      await configNotifier.updateConfig('opcua', {
        'endpointUrl': _opcuaEndpointCtrl.text,
        'securityMode': _opcuaModeCtrl.text,
        'securityPolicy': 'none',
      });

      setState(() {
        _saveMessage = '✅ All settings saved successfully';
      });
    } catch (e) {
      setState(() {
        _saveMessage = '❌ Failed to save: $e';
      });
    } finally {
      setState(() => _saving = false);
    }
  }
}

// ==================== System Status Tab ====================

class _SystemStatusTab extends ConsumerStatefulWidget {
  const _SystemStatusTab();

  @override
  ConsumerState<_SystemStatusTab> createState() => _SystemStatusTabState();
}

class _SystemStatusTabState extends ConsumerState<_SystemStatusTab> {
  bool _loaded = false;
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    _refreshTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      ref.read(systemStatusProvider.notifier).loadStatus();
    });
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final status = ref.watch(systemStatusProvider);
    final themeId = ref.watch(currentThemeProvider);
    final appTheme = Constants.getTheme(themeId);
    final panelBg = colorFromHex(appTheme['panel']!);
    final textColor = colorFromHex(appTheme['text']!);
    final borderColor = textColor.withValues(alpha: 0.12);

    if (!_loaded) {
      _loaded = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ref.read(systemStatusProvider.notifier).loadStatus();
      });
    }

    return SingleChildScrollView(
      child: Column(
        children: [
          // ─── WebSocket Status ───
          _statusCard('📡 WebSocket Server', [
            _statusRow('Total Clients', '${status.wsClients}', Icons.people, textColor: textColor),
            _statusRow('Active Pages', '${status.activePages}', Icons.pages, textColor: textColor),
            _statusRow('Simulation Generators', '${status.simGenerators}', Icons.smart_toy, textColor: textColor),
            const SizedBox(height: 4),
            _statusIndicator(status.wsClients > 0, 'WebSocket is ${status.wsClients > 0 ? "ACTIVE" : "IDLE"}'),
          ], panelBg: panelBg, textColor: textColor, borderColor: borderColor),
          const SizedBox(height: 12),

          // ─── Tag Engine ───
          _statusCard('⚙️ Tag Engine', [
            _statusRow('Status', status.tagEngineRunning ? 'Running' : 'Stopped', Icons.play_circle, textColor: textColor),
            _statusRow('Active Tags', '${status.activeTags}', Icons.label, textColor: textColor),
            _statusRow('MQTT Subscriptions', '${status.tagEngine['mqttSubscriptions'] ?? 0}', Icons.hub, textColor: textColor),
            _statusRow('Modbus Connections', '${status.tagEngine['modbusConnections'] ?? 0}', Icons.cable, textColor: textColor),
            _statusRow('Cached Values', '${status.tagEngine['cachedValues'] ?? 0}', Icons.storage, textColor: textColor),
            const SizedBox(height: 4),
            _statusIndicator(status.tagEngineRunning, 'Tag Engine is ${status.tagEngineRunning ? "RUNNING" : "STOPPED"}'),
          ], panelBg: panelBg, textColor: textColor, borderColor: borderColor),
          const SizedBox(height: 12),

          // ─── Database Stats ───
          _statusCard('🗄️ Database', [
            _statusRow('Users', '${status.totalUsers}', Icons.people, textColor: textColor),
            _statusRow('SCADA Pages', '${status.totalPages}', Icons.pages, textColor: textColor),
            _statusRow('Active Tags', '${status.database['activeTags'] ?? 0}', Icons.label, textColor: textColor),
            _statusRow('Unacknowledged Alarms', '${status.unackedAlarms}', Icons.notifications_active, textColor: textColor),
            _statusRow('Backups', '${status.database['backups'] ?? 0}', Icons.backup, textColor: textColor),
            _statusRow('Audit Logs', '${status.database['auditLogs'] ?? 0}', Icons.history, textColor: textColor),
          ], panelBg: panelBg, textColor: textColor, borderColor: borderColor),
          const SizedBox(height: 12),

          // ─── MQTT Brokers ───
          _statusCard('📨 MQTT Brokers', status.mqtt.isEmpty
              ? [Padding(
                  padding: EdgeInsets.all(8),
                  child: Text('No brokers connected', style: TextStyle(color: textColor.withValues(alpha: 0.4), fontSize: 12)),
                )]
              : status.mqtt.map((b) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    children: [
                      Container(
                        width: 8, height: 8,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: b['connected'] == true ? const Color(0xFF22C55E) : const Color(0xFFEF4444),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text('${b['url'] ?? 'Unknown'}',
                            style: TextStyle(color: textColor.withValues(alpha: 0.7), fontSize: 11),
                            overflow: TextOverflow.ellipsis),
                      ),
                      Text('${b['subscriptions'] ?? 0} subs',
                          style: TextStyle(color: textColor.withValues(alpha: 0.4), fontSize: 10)),
                    ],
                  ),
              )).toList(),
            panelBg: panelBg, textColor: textColor, borderColor: borderColor),
          const SizedBox(height: 12),

          // ─── Modbus Connections ───
          _statusCard('🔌 Modbus Connections', status.modbus.isEmpty
              ? [Padding(
                  padding: EdgeInsets.all(8),
                  child: Text('No Modbus connections', style: TextStyle(color: textColor.withValues(alpha: 0.4), fontSize: 12)),
                )]
              : status.modbus.map((c) => Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text('${c['key'] ?? 'Unknown'} — ${c['connected'] == true ? "✅" : "❌"}',
                      style: TextStyle(color: textColor.withValues(alpha: 0.7), fontSize: 11)),
              )).toList(),
            panelBg: panelBg, textColor: textColor, borderColor: borderColor),
          const SizedBox(height: 12),

          // ─── OPC UA Connections ───
          _statusCard('🔗 OPC UA Connections', status.opcua.isEmpty
              ? [Padding(
                  padding: EdgeInsets.all(8),
                  child: Text('No OPC UA connections', style: TextStyle(color: textColor.withValues(alpha: 0.4), fontSize: 12)),
                )]
              : status.opcua.map((c) => Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text('${c['endpoint'] ?? 'Unknown'} — ${c['connected'] == true ? "✅" : "❌"}',
                      style: TextStyle(color: textColor.withValues(alpha: 0.7), fontSize: 11)),
              )).toList(),
            panelBg: panelBg, textColor: textColor, borderColor: borderColor),

          const SizedBox(height: 12),
          // Refresh button
          Center(
            child: TextButton.icon(
              onPressed: () => ref.read(systemStatusProvider.notifier).loadStatus(),
              icon: Icon(Icons.refresh, size: 14, color: textColor),
              label: Text('Refresh Status', style: TextStyle(fontSize: 12, color: textColor)),
            ),
          ),
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  Widget _statusCard(String title, List<Widget> children, {required Color panelBg, required Color textColor, required Color borderColor}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: panelBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: TextStyle(color: textColor, fontSize: 14, fontWeight: FontWeight.w600)),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }

  Widget _statusRow(String label, String value, IconData icon, {required Color textColor}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          Icon(icon, size: 14, color: textColor.withValues(alpha: 0.4)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(label,
                style: TextStyle(color: textColor.withValues(alpha: 0.7), fontSize: 12)),
          ),
          Text(value,
              style: TextStyle(color: textColor, fontSize: 12, fontWeight: FontWeight.w600,
                  fontFamily: 'monospace')),
        ],
      ),
    );
  }

  Widget _statusIndicator(bool active, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: (active ? const Color(0xFF22C55E) : const Color(0xFFEF4444)).withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: (active ? const Color(0xFF22C55E) : const Color(0xFFEF4444)).withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6, height: 6,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: active ? const Color(0xFF22C55E) : const Color(0xFFEF4444),
            ),
          ),
          const SizedBox(width: 6),
          Text(text,
              style: TextStyle(
                color: active ? const Color(0xFF22C55E) : const Color(0xFFEF4444),
                fontSize: 10, fontWeight: FontWeight.w600,
              )),
        ],
      ),
    );
  }
}

// ==================== Backup / Restore Tab ====================

class _BackupRestoreTab extends ConsumerStatefulWidget {
  const _BackupRestoreTab();

  @override
  ConsumerState<_BackupRestoreTab> createState() => _BackupRestoreTabState();
}

class _BackupRestoreTabState extends ConsumerState<_BackupRestoreTab> {
  bool _loaded = false;
  int? _restoringBackupId;
  bool _restoreConfig = true;
  bool _restorePages = true;
  bool _restoreTags = true;
  bool _restoreTemplates = true;

  @override
  Widget build(BuildContext context) {
    final backupState = ref.watch(backupProvider);
    final themeId = ref.watch(currentThemeProvider);
    final appTheme = Constants.getTheme(themeId);
    final panelBg = colorFromHex(appTheme['panel']!);
    final textColor = colorFromHex(appTheme['text']!);
    final borderColor = textColor.withValues(alpha: 0.12);
    final accentColor = colorFromHex(appTheme['accent']!);

    if (!_loaded) {
      _loaded = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ref.read(backupProvider.notifier).loadBackups();
      });
    }

    return SingleChildScrollView(
      child: Column(
        children: [
          // ─── Create Backup ───
          _backupSectionCard('📦 Create New Backup', [
            Text('Create a full snapshot of all server data:',
                style: TextStyle(color: textColor.withValues(alpha: 0.7), fontSize: 12)),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    backupState.lastBackupData != null
                        ? 'Last: ${backupState.lastBackupData!['version'] ?? 'N/A'}'
                        : 'Creates backup of config, pages, tags, templates, users',
                    style: TextStyle(color: textColor.withValues(alpha: 0.5), fontSize: 11),
                  ),
                ),
                const SizedBox(width: 12),
                ElevatedButton.icon(
                  onPressed: backupState.isCreating
                      ? null
                      : () => ref.read(backupProvider.notifier).createBackup(),
                  icon: backupState.isCreating
                      ? const SizedBox(
                          width: 14, height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.backup, size: 14),
                  label: Text(backupState.isCreating ? 'Creating...' : 'Create Backup'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: accentColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    textStyle: const TextStyle(fontSize: 12),
                  ),
                ),
              ],
            ),
          ], panelBg: panelBg, textColor: textColor, borderColor: borderColor),
          const SizedBox(height: 16),

          // ─── Status Message ───
          if (backupState.message != null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: backupState.message!.contains('✅')
                    ? const Color(0xFF22C55E).withValues(alpha: 0.15)
                    : const Color(0xFFEF4444).withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: backupState.message!.contains('✅')
                      ? const Color(0xFF22C55E).withValues(alpha: 0.3)
                      : const Color(0xFFEF4444).withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    backupState.message!.contains('✅') ? Icons.check_circle : Icons.error,
                    size: 16,
                    color: backupState.message!.contains('✅')
                        ? const Color(0xFF22C55E) : const Color(0xFFEF4444),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(backupState.message!,
                        style: TextStyle(
                          fontSize: 12,
                          color: backupState.message!.contains('✅')
                              ? const Color(0xFF22C55E) : const Color(0xFFEF4444),
                        )),
                  ),
                  GestureDetector(
                    onTap: () => ref.read(backupProvider.notifier).loadBackups(),
                    child: Icon(Icons.close, size: 14, color: textColor.withValues(alpha: 0.4)),
                  ),
                ],
              ),
            ),

          // ─── Existing Backups List ───
          _backupSectionCard('📋 Existing Backups', [
            if (backupState.isLoading && backupState.backups.isEmpty)
              Padding(
                padding: EdgeInsets.all(12),
                child: Center(child: CircularProgressIndicator(color: textColor)),
              )
            else if (backupState.backups.isEmpty)
              Padding(
                padding: EdgeInsets.all(12),
                child: Text('No backups yet. Create your first backup above.',
                    style: TextStyle(color: textColor.withValues(alpha: 0.4), fontSize: 12)),
              )
            else
              ...List.generate(backupState.backups.length, (i) {
                final b = backupState.backups[i];
                final isRestoring = _restoringBackupId == b.id;
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: textColor.withValues(alpha: 0.05)),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.archive, size: 14, color: textColor.withValues(alpha: 0.4)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(b.filename,
                                style: TextStyle(color: textColor, fontSize: 11),
                                overflow: TextOverflow.ellipsis),
                            Text(
                              '${_formatSize(b.sizeBytes)} — ${b.createdAt}',
                              style: TextStyle(color: textColor.withValues(alpha: 0.4), fontSize: 9),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 4),
                      // Restore button
                      GestureDetector(
                        onTap: isRestoring ? null : () => _showRestoreDialog(b.id),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFF22C55E).withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: isRestoring
                              ? const SizedBox(width: 12, height: 12, child: CircularProgressIndicator(strokeWidth: 1.5))
                              : const Text('Restore',
                                  style: TextStyle(color: Color(0xFF22C55E), fontSize: 9, fontWeight: FontWeight.w600)),
                        ),
                      ),
                      const SizedBox(width: 4),
                      // Delete button
                      GestureDetector(
                        onTap: () => ref.read(backupProvider.notifier).deleteBackup(b.id),
                        child: const Icon(Icons.delete, size: 14, color: Color(0xFFEF4444)),
                      ),
                    ],
                  ),
                );
              }),
          ], panelBg: panelBg, textColor: textColor, borderColor: borderColor),
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  void _showRestoreDialog(int backupId) {
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: const Color(0xFF1E293B),
          title: const Text('Restore Backup', style: TextStyle(color: Colors.white, fontSize: 16)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Select sections to restore:',
                  style: TextStyle(color: Colors.white70, fontSize: 12)),
              const SizedBox(height: 12),
              _restoreCheckbox('Server Config', _restoreConfig, (v) {
                setDialogState(() => _restoreConfig = v ?? true);
              }),
              _restoreCheckbox('SCADA Pages', _restorePages, (v) {
                setDialogState(() => _restorePages = v ?? true);
              }),
              _restoreCheckbox('Tags', _restoreTags, (v) {
                setDialogState(() => _restoreTags = v ?? true);
              }),
              _restoreCheckbox('Widget Templates', _restoreTemplates, (v) {
                setDialogState(() => _restoreTemplates = v ?? true);
              }),
              const SizedBox(height: 12),
              Text('⚠️ This will overwrite existing data!',
                  style: TextStyle(color: Colors.orange.shade300, fontSize: 11)),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel', style: TextStyle(color: Colors.white54)),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(ctx);
                setState(() => _restoringBackupId = backupId);
                ref.read(backupProvider.notifier).restoreBackup(
                  backupId,
                  restoreConfig: _restoreConfig,
                  restorePages: _restorePages,
                  restoreTags: _restoreTags,
                  restoreTemplates: _restoreTemplates,
                ).then((_) {
                  if (mounted) setState(() => _restoringBackupId = null);
                });
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange,
                foregroundColor: Colors.white,
              ),
              child: const Text('Restore'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _restoreCheckbox(String label, bool value, ValueChanged<bool?> onChanged) {
    return CheckboxListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      title: Text(label, style: const TextStyle(color: Colors.white, fontSize: 12)),
      value: value,
      onChanged: onChanged,
      activeColor: const Color(0xFF3B82F6),
      checkColor: Colors.white,
    );
  }

  Widget _backupSectionCard(String title, List<Widget> children, {required Color panelBg, required Color textColor, required Color borderColor}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: panelBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: TextStyle(color: textColor, fontSize: 14, fontWeight: FontWeight.w600)),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }

  String _formatSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}

class _MenuItem {
  final IconData icon;
  final String label;
  final String labelEn;
  const _MenuItem({required this.icon, required this.label, required this.labelEn});
}