import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/widget_model.dart';
import '../../models/page_model.dart';
import '../../providers/providers.dart';
import 'workspace_actions.dart';

class LayerPanel extends ConsumerWidget {
  final ScadaPage page;
  final VoidCallback onClose;

  const LayerPanel({super.key, required this.page, required this.onClose});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600)),
                const Spacer(),
                Text('${sortedWidgets.length} items',
                    style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.4),
                        fontSize: 9)),
                const SizedBox(width: 4),
                GestureDetector(
                  onTap: onClose,
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child:
                        const Icon(Icons.close, color: Colors.white54, size: 12),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: sortedWidgets.isEmpty
                ? const Center(
                    child: Text('No widgets',
                        style: TextStyle(
                            color: Color(0xFF64748B), fontSize: 11)),
                  )
                : ListView.separated(
                    itemCount: sortedWidgets.length,
                    separatorBuilder: (_, __) =>
                        const Divider(height: 1, color: Color(0xFF334155)),
                    itemBuilder: (ctx, i) {
                      final w = sortedWidgets[sortedWidgets.length - 1 - i];
                      final isSelected = w.id == selectedId;
                      return InkWell(
                        onTap: () {
                          ref.read(selectedWidgetIdProvider.notifier).state =
                              w.id;
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 6),
                          color: isSelected
                              ? const Color(0xFF3B82F6).withValues(alpha: 0.2)
                              : null,
                          child: Row(
                            children: [
                              Container(
                                width: 20,
                                height: 20,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? const Color(0xFF3B82F6)
                                          .withValues(alpha: 0.3)
                                      : Colors.white.withValues(alpha: 0.05),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  '${w.zOrder}',
                                  style: TextStyle(
                                    color: isSelected
                                        ? Colors.blue.shade300
                                        : Colors.white54,
                                    fontSize: 9,
                                    fontFamily: 'monospace',
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  w.label,
                                  style: TextStyle(
                                    color: isSelected
                                        ? Colors.white
                                        : Colors.white70,
                                    fontSize: 11,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (isSelected) ...[
                                _layerBtn(
                                    Icons.vertical_align_top, 'Bring to Front',
                                    () {
                                  ref
                                      .read(currentPageProvider.notifier)
                                      .updateWidget(
                                    w.copyWith(zOrder: maxZ + 1),
                                  );
                                  WorkspaceActions.pushUndoStatic(ref);
                                }),
                                _layerBtn(
                                    Icons.keyboard_arrow_up, 'Bring Forward',
                                    () {
                                  ref
                                      .read(currentPageProvider.notifier)
                                      .updateWidget(
                                    w.copyWith(zOrder: w.zOrder + 1),
                                  );
                                  WorkspaceActions.pushUndoStatic(ref);
                                }),
                                _layerBtn(Icons.keyboard_arrow_down,
                                    'Send Backward', () {
                                  ref
                                      .read(currentPageProvider.notifier)
                                      .updateWidget(
                                    w.copyWith(
                                        zOrder: math.max(0, w.zOrder - 1)),
                                  );
                                  WorkspaceActions.pushUndoStatic(ref);
                                }),
                                _layerBtn(Icons.vertical_align_bottom,
                                    'Send to Back', () {
                                  ref
                                      .read(currentPageProvider.notifier)
                                      .updateWidget(
                                    w.copyWith(zOrder: 0),
                                  );
                                  WorkspaceActions.pushUndoStatic(ref);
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

  Widget _layerBtn(IconData icon, String tooltip, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 1),
      child: Tooltip(
        message: tooltip,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(4),
          child: Container(
            padding: const EdgeInsets.all(2),
            child: Icon(icon, size: 14, color: Colors.white54),
          ),
        ),
      ),
    );
  }
}
