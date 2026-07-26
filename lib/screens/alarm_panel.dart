// ignore_for_file: unused_import

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/providers.dart';
import '../models/enums.dart';
import '../models/alarm_model.dart';

class AlarmPanel extends ConsumerWidget {
  const AlarmPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final alarmState = ref.watch(alarmProvider);

    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFF1E293B),
        border: Border(top: BorderSide(color: Color(0xFF334155))),
      ),
      constraints: const BoxConstraints(maxHeight: 256),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: Color(0xFF334155))),
            ),
            child: Row(
              children: [
                const Icon(Icons.notifications, color: Colors.white, size: 16),
                const SizedBox(width: 8),
                const Text('Alarms & Logs', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.red,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text('${alarmState.unacknowledged}',
                      style: const TextStyle(color: Colors.white, fontSize: 11)),
                ),
                const Spacer(),
                if (alarmState.unacknowledged > 0)
                  TextButton(
                    onPressed: () async {
                      await ref.read(alarmProvider.notifier).acknowledgeAllAlarms();
                    },
                    style: TextButton.styleFrom(
                      backgroundColor: Colors.blue.withValues(alpha: 0.2),
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    ),
                    child: Text('ACK All (${alarmState.unacknowledged})',
                        style: const TextStyle(fontSize: 10, color: Colors.blueAccent)),
                  ),
                const SizedBox(width: 4),
                TextButton(
                  onPressed: () async {
                    await ref.read(alarmProvider.notifier).loadAlarms();
                  },
                  child: const Text('Refresh', style: TextStyle(fontSize: 11)),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.white54, size: 16),
                  onPressed: () {
                    ref.read(panelsVisibleProvider.notifier).update((state) => {
                      ...state,
                      'alarmPanel': false,
                    });
                  },
                ),
              ],
            ),
          ),
          Expanded(
            child: alarmState.alarms.isEmpty
                ? const Center(
                    child: Text('No alarms', style: TextStyle(color: Color(0xFF64748B))),
                  )
                : ListView.separated(
                    itemCount: alarmState.alarms.length,
                    separatorBuilder: (_, __) => const Divider(height: 1, color: Color(0xFF334155)),
                    itemBuilder: (ctx, i) {
                      final alarm = alarmState.alarms[i];
                      return Container(
                        color: alarm.acknowledged ? null : Colors.red.withValues(alpha: 0.1),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        child: Row(
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: alarm.acknowledged ? Colors.grey : Colors.red,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Text(alarm.widgetLabel ?? alarm.widgetId,
                                          style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w500)),
                                      const SizedBox(width: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                                        decoration: BoxDecoration(
                                          color: _alarmColor(alarm.alarmType),
                                          borderRadius: BorderRadius.circular(4),
                                        ),
                                        child: Text(alarm.alarmType.toUpperCase(),
                                            style: const TextStyle(color: Colors.white, fontSize: 9)),
                                      ),
                                    ],
                                  ),
                                  Text(
                                    'Value: ${alarm.value?.toStringAsFixed(1) ?? '-'} | Threshold: ${alarm.threshold?.toStringAsFixed(1) ?? '-'}',
                                    style: TextStyle(color: Colors.white.withValues(alpha: 0.4), fontSize: 11),
                                  ),
                                ],
                              ),
                            ),
                            Text(_timeString(alarm.createdAt),
                                style: TextStyle(color: Colors.white.withValues(alpha: 0.3), fontSize: 11)),
                            const SizedBox(width: 8),
                            if (!alarm.acknowledged)
                              TextButton(
                                onPressed: () => ref.read(alarmProvider.notifier).acknowledgeAlarm(alarm.id ?? -1),
                                style: TextButton.styleFrom(
                                  backgroundColor: Colors.grey[700],
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                ),
                                child: const Text('ACK', style: TextStyle(fontSize: 10, color: Colors.white)),
                              ),
                            IconButton(
                              icon: const Icon(Icons.edit_outlined, color: Colors.blueAccent, size: 16),
                              onPressed: () => _showEditDialog(context, ref, alarm),
                              tooltip: 'Edit alarm',
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 16),
                              onPressed: () => ref.read(alarmProvider.notifier).deleteAlarm(alarm.id ?? -1),
                              tooltip: 'Delete alarm',
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Color _alarmColor(String type) {
    if (type.contains('high')) return Colors.red;
    if (type.contains('low')) return Colors.orange;
    return Colors.amber;
  }

  String _timeString(DateTime dt) {
    return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}:${dt.second.toString().padLeft(2, '0')}';
  }
}

Future<void> _showEditDialog(BuildContext context, WidgetRef ref, AlarmLog alarm) async {
  final thresholdController = TextEditingController(
    text: alarm.threshold?.toStringAsFixed(1) ?? '',
  );
  final messageController = TextEditingController(
    text: alarm.message ?? '',
  );

  final saved = await showDialog<bool>(
    context: context,
    builder: (ctx) {
      return AlertDialog(
        backgroundColor: const Color(0xFF1E293B),
        title: const Text('Edit Alarm', style: TextStyle(color: Colors.white, fontSize: 14)),
        content: SizedBox(
          width: 300,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: thresholdController,
                style: const TextStyle(color: Colors.white, fontSize: 13),
                decoration: const InputDecoration(
                  labelText: 'Threshold',
                  labelStyle: TextStyle(color: Colors.white54, fontSize: 12),
                  hintText: 'e.g. 150.0',
                  hintStyle: TextStyle(color: Colors.white24, fontSize: 12),
                  enabledBorder: OutlineInputBorder(
                    borderSide: BorderSide(color: Color(0xFF334155)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderSide: BorderSide(color: Color(0xFF3B82F6)),
                  ),
                  contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                ),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: messageController,
                style: const TextStyle(color: Colors.white, fontSize: 13),
                decoration: const InputDecoration(
                  labelText: 'Message',
                  labelStyle: TextStyle(color: Colors.white54, fontSize: 12),
                  hintText: 'Alarm description',
                  hintStyle: TextStyle(color: Colors.white24, fontSize: 12),
                  enabledBorder: OutlineInputBorder(
                    borderSide: BorderSide(color: Color(0xFF334155)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderSide: BorderSide(color: Color(0xFF3B82F6)),
                  ),
                  contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                ),
                maxLines: 2,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel', style: TextStyle(color: Colors.white54, fontSize: 12)),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: TextButton.styleFrom(
              backgroundColor: Colors.blue.withValues(alpha: 0.2),
            ),
            child: const Text('Save', style: TextStyle(color: Colors.blueAccent, fontSize: 12)),
          ),
        ],
      );
    },
  );

  if (saved == true) {
    final thresholdText = thresholdController.text.trim();
    final threshold = thresholdText.isNotEmpty ? double.tryParse(thresholdText) : null;
    final message = messageController.text.trim();
    await ref.read(alarmProvider.notifier).updateAlarm(
      alarm.id ?? -1,
      threshold: threshold,
      message: message.isNotEmpty ? message : null,
    );
  }
}

