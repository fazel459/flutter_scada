// ignore_for_file: use_build_context_synchronously

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../providers/providers.dart';
import '../models/enums.dart';
import '../models/template_model.dart';
import '../utils/constants.dart';

class TemplateSystemScreen extends ConsumerStatefulWidget {
  const TemplateSystemScreen({super.key});

  @override
  ConsumerState<TemplateSystemScreen> createState() => _TemplateSystemScreenState();
}

class _TemplateSystemScreenState extends ConsumerState<TemplateSystemScreen> {
  List<WidgetTemplate> _templates = [];
  bool _loading = true;
  String? _error;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadTemplates();
  }

  Future<void> _loadTemplates() async {
    try {
      final api = ref.read(apiServiceProvider);
      final res = await api.get('/templates');
      if (mounted) {
        setState(() {
          _templates = (res['templates'] as List? ?? [])
              .map((t) => WidgetTemplate.fromJson(t as Map<String, dynamic>))
              .toList();
          _loading = false;
        });
        ref.read(templateProvider.notifier).loadTemplates(_templates);
      }
    } catch (e) {
      if (mounted) setState(() { _loading = false; _error = e.toString(); });
    }
  }

  List<WidgetTemplate> get _filtered {
    if (_searchQuery.isEmpty) return _templates;
    final q = _searchQuery.toLowerCase();
    return _templates.where((t) => t.name.toLowerCase().contains(q) || (t.description ?? '').toLowerCase().contains(q)).toList();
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
            child: const Icon(Icons.widgets, color: Colors.white, size: 22)),
          const SizedBox(width: 12),
          Text('Widget Templates', style: TextStyle(color: textColor, fontSize: 20, fontWeight: FontWeight.bold)),
          const Spacer(),
          Text('${_filtered.length} templates', style: TextStyle(color: textColor.withValues(alpha: 0.4), fontSize: 11, fontFamily: 'monospace')),
          const SizedBox(width: 12),
          FilledButton.icon(
            onPressed: _showCreateTemplateDialog,
            icon: const Icon(Icons.add, size: 16),
            label: const Text('Create Template', style: TextStyle(fontSize: 12)),
            style: FilledButton.styleFrom(backgroundColor: accentColor)),
        ]),
        const SizedBox(height: 12),

        // Search
        TextField(
          style: TextStyle(color: textColor, fontSize: 13),
          decoration: InputDecoration(
            hintText: 'Search templates...', hintStyle: TextStyle(color: textColor.withValues(alpha: 0.3), fontSize: 13),
            prefixIcon: Icon(Icons.search, color: textColor.withValues(alpha: 0.3), size: 20),
            filled: true, fillColor: bgColor,
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
          ),
          onChanged: (v) => setState(() => _searchQuery = v),
        ),
        const SizedBox(height: 12),

        // Template grid
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
                  ? Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Icon(Icons.error_outline, color: textColor.withValues(alpha: 0.3), size: 40),
                      const SizedBox(height: 8),
                      Text('Failed to load templates', style: TextStyle(color: textColor.withValues(alpha: 0.5))),
                    ]))
                  : _filtered.isEmpty
                      ? Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                          const Text('📦', style: TextStyle(fontSize: 48)),
                          const SizedBox(height: 12),
                          Text('No templates yet', style: TextStyle(color: textColor.withValues(alpha: 0.4), fontSize: 16)),
                          const SizedBox(height: 4),
                          Text('Create your first template to reuse widget groups', style: TextStyle(color: textColor.withValues(alpha: 0.3), fontSize: 12)),
                        ]))
                      : GridView.builder(
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 4,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                            childAspectRatio: 1.2,
                          ),
                          itemCount: _filtered.length,
                          itemBuilder: (ctx, i) => _templateCard(_filtered[i], textColor, panelBg, bgColor),
                        ),
        ),
      ]),
    );
  }

  Widget _templateCard(WidgetTemplate t, Color textColor, Color panelBg, Color bgColor) {
    return Container(
      decoration: BoxDecoration(
        color: panelBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => _showTemplateDetail(t),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Icon
                Container(
                  width: 44, height: 44,
                  decoration: BoxDecoration(
                    color: const Color(0xFF3B82F6).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Center(child: Text(t.icon, style: const TextStyle(fontSize: 24))),
                ),
                const SizedBox(height: 12),
                // Name
                Text(t.name, style: TextStyle(color: textColor, fontSize: 14, fontWeight: FontWeight.w600), maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 4),
                // Description
                Text(t.description ?? '${t.widgets.length} widgets', style: TextStyle(color: textColor.withValues(alpha: 0.4), fontSize: 10), maxLines: 2, overflow: TextOverflow.ellipsis),
                const Spacer(),
                // Stats row
                Row(children: [
                  Icon(Icons.widgets, size: 12, color: textColor.withValues(alpha: 0.3)),
                  const SizedBox(width: 4),
                  Text('${t.widgets.length} widgets', style: TextStyle(color: textColor.withValues(alpha: 0.3), fontSize: 9)),
                  const Spacer(),
                  Text('${t.width.toInt()}x${t.height.toInt()}', style: TextStyle(color: textColor.withValues(alpha: 0.2), fontSize: 9, fontFamily: 'monospace')),
                ]),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showCreateTemplateDialog() {
    final nameCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final iconCtrl = TextEditingController(text: '📦');

    showDialog(context: context, builder: (ctx) => AlertDialog(
      backgroundColor: colorFromHex(Constants.getTheme(ref.watch(currentThemeProvider))['panel']!),
      title: const Text('Create Template', style: TextStyle(color: Colors.white, fontSize: 16)),
      content: SizedBox(width: 350, child: Column(mainAxisSize: MainAxisSize.min, children: [
        _field('Template Name', nameCtrl, Icons.label),
        const SizedBox(height: 8),
        _field('Description', descCtrl, Icons.description),
        const SizedBox(height: 8),
        _field('Icon (emoji)', iconCtrl, Icons.emoji_emotions),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: const Color(0xFF3B82F6).withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFF3B82F6).withValues(alpha: 0.2))),
          child: const Row(children: [
            Icon(Icons.info_outline, size: 14, color: Color(0xFF3B82F6)),
            SizedBox(width: 8),
            Expanded(child: Text('Create a template from selected widgets on a page, or define widgets programmatically.',
                style: TextStyle(color: Color(0xFF3B82F6), fontSize: 10))),
          ]),
        ),
      ])),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel', style: TextStyle(color: Colors.white54))),
        ElevatedButton(
          onPressed: () async {
            if (nameCtrl.text.isEmpty) return;
            final api = ref.read(apiServiceProvider);
            try {
              await api.post('/templates', {
                'id': const Uuid().v4(),
                'name': nameCtrl.text,
                'description': descCtrl.text.isNotEmpty ? descCtrl.text : null,
                'icon': iconCtrl.text.isNotEmpty ? iconCtrl.text : '📦',
                'width': 200,
                'height': 200,
                'widgets': [],
              });
              if (ctx.mounted) Navigator.pop(ctx);
              _loadTemplates();
            } catch (e) {
              if (ctx.mounted) ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text('$e'), backgroundColor: Colors.red));
            }
          },
          style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF3B82F6), foregroundColor: Colors.white),
          child: const Text('Create'),
        ),
      ],
    ));
  }

  void _showTemplateDetail(WidgetTemplate t) {
    final themeId = ref.watch(currentThemeProvider);
    final panelBgColor = colorFromHex(Constants.getTheme(themeId)['panel']!);

    showDialog(context: context, builder: (ctx) => AlertDialog(
      backgroundColor: panelBgColor,
      title: Row(children: [
        Text(t.icon, style: const TextStyle(fontSize: 24)),
        const SizedBox(width: 12),
        Expanded(child: Text(t.name, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold))),
      ]),
      content: SizedBox(
        width: 400,
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (t.description != null && t.description!.isNotEmpty) ...[
            Text(t.description!, style: const TextStyle(color: Colors.white70, fontSize: 12)),
            const SizedBox(height: 12),
          ],
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: panelBgColor,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
            ),
            child: Column(children: [
              _detailRow('Widgets', '${t.widgets.length}'),
              _detailRow('Dimensions', '${t.width.toInt()} x ${t.height.toInt()}'),
              _detailRow('Created', t.createdAt.toString().substring(0, 10)),
            ]),
          ),
          const SizedBox(height: 12),
          if (t.widgets.isNotEmpty) ...[
            const Text('Widgets in template:', style: TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.w500)),
            const SizedBox(height: 8),
            SizedBox(
              height: 100,
              child: ListView.separated(
                itemCount: t.widgets.length,
                separatorBuilder: (_, __) => const Divider(height: 1, color: Color(0xFF334155)),
                itemBuilder: (_, i) {
                  final w = t.widgets[i];
                  return Padding(padding: const EdgeInsets.symmetric(vertical: 2), child: Row(children: [
                    Text(w.type.icon, style: const TextStyle(fontSize: 14)),
                    const SizedBox(width: 8),
                    Text(w.label, style: const TextStyle(color: Colors.white70, fontSize: 11)),
                    const Spacer(),
                    Text('${w.x.toInt()},${w.y.toInt()}', style: TextStyle(color: Colors.white.withValues(alpha: 0.3), fontSize: 9, fontFamily: 'monospace')),
                  ]));
                },
              ),
            ),
          ],
        ]),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close', style: TextStyle(color: Colors.white54))),
        TextButton.icon(
          onPressed: () async {
            try {
              await ref.read(apiServiceProvider).del('/templates/${t.id}');
              if (ctx.mounted) Navigator.pop(ctx);
              _loadTemplates();
            } catch (_) {}
          },
          icon: const Icon(Icons.delete, size: 14, color: Colors.redAccent),
          label: const Text('Delete', style: TextStyle(color: Colors.redAccent)),
        ),
      ],
    ));
  }

  Widget _detailRow(String label, String value) {
    return Padding(padding: const EdgeInsets.only(bottom: 4), child: Row(children: [
      Text(label, style: const TextStyle(color: Colors.white54, fontSize: 11)),
      const Spacer(),
      Text(value, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w500, fontFamily: 'monospace')),
    ]));
  }

  Widget _field(String label, TextEditingController ctrl, IconData icon) {
    return TextField(
      controller: ctrl,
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
