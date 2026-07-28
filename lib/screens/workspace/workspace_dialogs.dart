import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/providers.dart';
import '../../utils/constants.dart';

void showPageSettings(BuildContext context, WidgetRef ref) {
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
        title: const Text('Page Settings',
            style: TextStyle(color: Colors.white, fontSize: 14)),
        content: SizedBox(
          width: 400,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _dialogField('Title', titleCtrl, (v) {
                  ref
                      .read(currentPageProvider.notifier)
                      .updatePage(page.copyWith(title: v));
                }),
                const SizedBox(height: 12),
                _dialogField('Background Color (hex)', bgColorCtrl, (v) {
                  ref.read(currentPageProvider.notifier).updatePage(
                      page.copyWith(backgroundColor: v));
                }),
                const SizedBox(height: 8),
                _dialogField('Background Image URL', bgImageCtrl, (v) {
                  ref.read(currentPageProvider.notifier).updatePage(
                      page.copyWith(
                          backgroundImage: v.isEmpty ? null : v));
                }, hint: 'https://example.com/bg.jpg'),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        decoration: _inputDec('Width'),
                        controller: TextEditingController(
                            text: page.width.toInt().toString()),
                        style: const TextStyle(
                            color: Colors.white, fontSize: 12),
                        keyboardType: TextInputType.number,
                        onChanged: (v) {
                          final w = double.tryParse(v) ?? page.width;
                          ref.read(currentPageProvider.notifier).updatePage(
                              page.copyWith(width: w.clamp(100, 10000)));
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        decoration: _inputDec('Height'),
                        controller: TextEditingController(
                            text: page.height.toInt().toString()),
                        style: const TextStyle(
                            color: Colors.white, fontSize: 12),
                        keyboardType: TextInputType.number,
                        onChanged: (v) {
                          final h = double.tryParse(v) ?? page.height;
                          ref.read(currentPageProvider.notifier).updatePage(
                              page.copyWith(height: h.clamp(100, 10000)));
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Text('Quick background colors:',
                    style: TextStyle(
                        color: Color(0xFF94A3B8), fontSize: 10)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    '#1A1A2E',
                    '#0F172A',
                    '#1E293B',
                    '#111827',
                    '#0B1120',
                    '#1a1a2e',
                    '#16213E',
                    '#0F3460',
                    '#1B1B2F',
                    '#2C3E50',
                    '#34495E',
                    '#2d3436'
                  ].map((hex) {
                    final isSelected = page.backgroundColor
                            .toLowerCase() ==
                        hex.toLowerCase();
                    return GestureDetector(
                      onTap: () {
                        ref.read(currentPageProvider.notifier).updatePage(
                            page.copyWith(backgroundColor: hex));
                        bgColorCtrl.text = hex;
                        setDialogState(() {});
                      },
                      child: Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: colorFromHex(hex),
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(
                            color: isSelected
                                ? Colors.white
                                : Colors.white24,
                            width: isSelected ? 2 : 1,
                          ),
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
            child: const Text('Close',
                style: TextStyle(color: Colors.white70)),
          ),
        ],
      ),
    ),
  );
}

InputDecoration _inputDec(String hint) {
  return InputDecoration(
    hintText: hint,
    hintStyle:
        const TextStyle(color: Color(0xFF64748B), fontSize: 11),
    contentPadding:
        const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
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

Widget _dialogField(String label, TextEditingController ctrl,
    Function(String) onChanged,
    {String? hint}) {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label,
          style:
              const TextStyle(color: Color(0xFF94A3B8), fontSize: 10)),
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
