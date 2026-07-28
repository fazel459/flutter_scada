// ignore_for_file: use_build_context_synchronously

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/providers.dart';
import '../models/user_model.dart';
import '../models/enums.dart';
import '../utils/constants.dart';

class UserManagementScreen extends ConsumerStatefulWidget {
  const UserManagementScreen({super.key});

  @override
  ConsumerState<UserManagementScreen> createState() => _UserManagementScreenState();
}

class _UserManagementScreenState extends ConsumerState<UserManagementScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(adminUsersProvider.notifier).loadUsers();
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(adminUsersProvider);
    final themeId = ref.watch(currentThemeProvider);
    final colors = Constants.getTheme(themeId);
    final panelBg = colorFromHex(colors['panel']!);
    final textColor = colorFromHex(colors['text']!);
    final accentColor = colorFromHex(colors['accent']!);

    return Container(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(children: [
            Container(width: 40, height: 40,
              decoration: BoxDecoration(gradient: LinearGradient(colors: [accentColor, accentColor.withValues(alpha: 0.5)]), borderRadius: BorderRadius.circular(10)),
              child: const Icon(Icons.people, color: Colors.white, size: 22)),
            const SizedBox(width: 12),
            Text('User Management', style: TextStyle(color: textColor, fontSize: 20, fontWeight: FontWeight.bold)),
            const Spacer(),
            FilledButton.icon(
              onPressed: () => _showCreateDialog(context),
              icon: const Icon(Icons.person_add, size: 16),
              label: const Text('Add User', style: TextStyle(fontSize: 12)),
              style: FilledButton.styleFrom(backgroundColor: accentColor)),
          ]),
          const SizedBox(height: 16),

          // Search bar
          TextField(
            style: TextStyle(color: textColor, fontSize: 13),
            decoration: InputDecoration(
              hintText: 'Search users...',
              hintStyle: TextStyle(color: textColor.withValues(alpha: 0.3), fontSize: 13),
              prefixIcon: Icon(Icons.search, color: textColor.withValues(alpha: 0.3), size: 20),
              filled: true, fillColor: panelBg,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.1))),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.1))),
            ),
            onChanged: (q) => setState(() => _searchQuery = q),
          ),
          const SizedBox(height: 12),

          // Users list
          Expanded(
            child: state.isLoading
                ? const Center(child: CircularProgressIndicator())
                : state.users.isEmpty
                    ? Center(child: Text('No users found', style: TextStyle(color: textColor.withValues(alpha: 0.4))))
                    : Material(color: Colors.transparent, child: ListView.builder(
                        itemCount: _filtered(state.users).length,
                        itemBuilder: (ctx, i) => _userTile(_filtered(state.users)[i], panelBg, textColor, accentColor),
                      )),
          ),
        ],
      ),
    );
  }

  String _searchQuery = '';

  List<User> _filtered(List<User> users) {
    if (_searchQuery.isEmpty) return users;
    final q = _searchQuery.toLowerCase();
    return users.where((u) => u.username.toLowerCase().contains(q) || u.email.toLowerCase().contains(q) || (u.displayName ?? '').toLowerCase().contains(q)).toList();
  }

  Widget _userTile(User u, Color panelBg, Color textColor, Color accentColor) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(color: panelBg, borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.white.withValues(alpha: 0.06))),
      child: ListTile(
        leading: CircleAvatar(
          radius: 20,
          backgroundColor: _roleColor(u.role).withValues(alpha: 0.2),
          child: Text(u.username[0].toUpperCase(), style: TextStyle(color: _roleColor(u.role), fontWeight: FontWeight.bold, fontSize: 16)),
        ),
        title: Text(u.displayName ?? u.username, style: TextStyle(color: textColor, fontSize: 14, fontWeight: FontWeight.w500)),
        subtitle: Row(children: [
          Text(u.email, style: TextStyle(color: textColor.withValues(alpha: 0.5), fontSize: 11)),
          const SizedBox(width: 8),
          _roleBadge(u.role),
        ]),
        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
          _iconBtn(Icons.edit, const Color(0xFF3B82F6), 'Edit', () => _showEditDialog(context, u)),
          _iconBtn(Icons.delete, const Color(0xFFEF4444), 'Delete', () => _confirmDelete(context, u)),
          DropdownButton<UserRole>(
            value: u.role,
            dropdownColor: panelBg,
            style: const TextStyle(color: Colors.white, fontSize: 11),
            underline: const SizedBox(),
            icon: Icon(Icons.arrow_drop_down, color: textColor.withValues(alpha: 0.5), size: 20),
            items: UserRole.values.map((r) => DropdownMenuItem(value: r, child: Row(children: [
              Container(width: 8, height: 8, decoration: BoxDecoration(shape: BoxShape.circle, color: _roleColor(r))),
              const SizedBox(width: 6),
              Text(r.label.toUpperCase(), style: TextStyle(fontSize: 11, color: _roleColor(r))),
            ]))).toList(),
            onChanged: (r) {
              if (r != null) ref.read(adminUsersProvider.notifier).updateUser(u.id, {'role': r.name});
            },
          ),
        ]),
      ),
    );
  }

  Widget _roleBadge(UserRole role) {
    final c = _roleColor(role);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(color: c.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(4), border: Border.all(color: c.withValues(alpha: 0.3))),
      child: Text(role.label, style: TextStyle(color: c, fontSize: 9, fontWeight: FontWeight.w600)),
    );
  }

  Color _roleColor(UserRole role) {
    switch (role) {
      case UserRole.admin: return const Color(0xFFEF4444);
      case UserRole.designer: return const Color(0xFF3B82F6);
      case UserRole.viewer: return const Color(0xFF10B981);
    }
  }

  Widget _iconBtn(IconData icon, Color color, String tooltip, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(right: 4),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(6)),
          child: Icon(icon, size: 16, color: color),
        ),
      ),
    );
  }

  void _showCreateDialog(BuildContext context) {
    final nameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    final displayCtrl = TextEditingController();
    UserRole selectedRole = UserRole.viewer;

    showDialog(context: context, builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDState) => AlertDialog(
        backgroundColor: colorFromHex(Constants.getTheme(ref.watch(currentThemeProvider))['panel']!),
        title: const Text('Create User', style: TextStyle(color: Colors.white, fontSize: 16)),
        content: SizedBox(width: 350, child: Column(mainAxisSize: MainAxisSize.min, children: [
          _field('Username', nameCtrl, Icons.person),
          const SizedBox(height: 8),
          _field('Email', emailCtrl, Icons.email),
          const SizedBox(height: 8),
          _field('Password', passCtrl, Icons.lock, obscure: true),
          const SizedBox(height: 8),
          _field('Display Name', displayCtrl, Icons.badge),
          const SizedBox(height: 12),
          Row(children: [
            const Text('Role:', style: TextStyle(color: Colors.white70, fontSize: 12)),
            const SizedBox(width: 12),
            DropdownButton<UserRole>(
              value: selectedRole, dropdownColor: const Color(0xFF1E293B), style: const TextStyle(color: Colors.white, fontSize: 12),
              underline: const SizedBox(),
              items: UserRole.values.map((r) => DropdownMenuItem(value: r, child: Text(r.label))).toList(),
              onChanged: (r) { if (r != null) setDState(() => selectedRole = r); },
            ),
          ]),
        ])),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel', style: TextStyle(color: Colors.white54))),
          ElevatedButton(
            onPressed: () async {
              if (nameCtrl.text.isEmpty || emailCtrl.text.isEmpty || passCtrl.text.isEmpty) return;
              try {
                await ref.read(apiServiceProvider).register(nameCtrl.text, emailCtrl.text, passCtrl.text, displayCtrl.text.isNotEmpty ? displayCtrl.text : null);
                await ref.read(adminUsersProvider.notifier).loadUsers();
                if (ctx.mounted) Navigator.pop(ctx);
              } catch (e) {
                if (ctx.mounted) ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text('Failed: $e'), backgroundColor: Colors.red));
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF3B82F6), foregroundColor: Colors.white),
            child: const Text('Create'),
          ),
        ],
      ),
    ));
  }

  void _showEditDialog(BuildContext context, User u) {
    final displayCtrl = TextEditingController(text: u.displayName ?? '');
    final emailCtrl = TextEditingController(text: u.email);
    UserRole selectedRole = u.role;

    showDialog(context: context, builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDState) => AlertDialog(
        backgroundColor: colorFromHex(Constants.getTheme(ref.watch(currentThemeProvider))['panel']!),
        title: Text('Edit: ${u.username}', style: const TextStyle(color: Colors.white, fontSize: 16)),
        content: SizedBox(width: 350, child: Column(mainAxisSize: MainAxisSize.min, children: [
          _field('Email', emailCtrl, Icons.email),
          const SizedBox(height: 8),
          _field('Display Name', displayCtrl, Icons.badge),
          const SizedBox(height: 12),
          Row(children: [
            const Text('Role:', style: TextStyle(color: Colors.white70, fontSize: 12)),
            const SizedBox(width: 12),
            DropdownButton<UserRole>(
              value: selectedRole, dropdownColor: const Color(0xFF1E293B), style: const TextStyle(color: Colors.white, fontSize: 12),
              underline: const SizedBox(),
              items: UserRole.values.map((r) => DropdownMenuItem(value: r, child: Text(r.label))).toList(),
              onChanged: (r) { if (r != null) setDState(() => selectedRole = r); },
            ),
          ]),
        ])),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel', style: TextStyle(color: Colors.white54))),
          ElevatedButton(
            onPressed: () async {
              try {
                await ref.read(adminUsersProvider.notifier).updateUser(u.id, {
                  'email': emailCtrl.text,
                  'displayName': displayCtrl.text,
                  'role': selectedRole.name,
                });
                if (ctx.mounted) Navigator.pop(ctx);
              } catch (e) {
                if (ctx.mounted) ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text('Failed: $e'), backgroundColor: Colors.red));
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF3B82F6), foregroundColor: Colors.white),
            child: const Text('Save'),
          ),
        ],
      ),
    ));
  }

  void _confirmDelete(BuildContext context, User u) {
    showDialog(context: context, builder: (ctx) => AlertDialog(
      backgroundColor: const Color(0xFF1E293B),
      title: const Text('Delete User', style: TextStyle(color: Colors.white, fontSize: 16)),
      content: Text('Delete "${u.username}"? This cannot be undone.', style: const TextStyle(color: Colors.white70, fontSize: 13)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel', style: TextStyle(color: Colors.white54))),
        ElevatedButton(
          onPressed: () async {
            try {
              await ref.read(apiServiceProvider).del('/admin/users/${u.id}');
              await ref.read(adminUsersProvider.notifier).loadUsers();
              if (ctx.mounted) Navigator.pop(ctx);
            } catch (_) {}
          },
          style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
          child: const Text('Delete'),
        ),
      ],
    ));
  }

  Widget _field(String label, TextEditingController ctrl, IconData icon, {bool obscure = false}) {
    return TextField(
      controller: ctrl, obscureText: obscure,
      style: const TextStyle(color: Colors.white, fontSize: 13),
      decoration: InputDecoration(
        labelText: label, labelStyle: const TextStyle(color: Colors.white54, fontSize: 12),
        prefixIcon: Icon(icon, size: 18, color: Colors.white38),
        filled: true, fillColor: Colors.white.withValues(alpha: 0.05),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: Color(0xFF334155))),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: Color(0xFF334155))),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      ),
    );
  }
}
