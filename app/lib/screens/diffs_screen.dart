import 'package:flutter/material.dart';

import '../main.dart';
import '../models/agent.dart';
import '../services/api.dart';
import '../widgets/status_chip.dart';

/// Diffs screen — the heart of the app.
///
/// Pending diffs first. Every approve / reject asks for confirmation:
/// nothing is applied without an explicit tap from the user.
class DiffsScreen extends StatefulWidget {
  final RelaySettings settings;

  const DiffsScreen({super.key, required this.settings});

  @override
  State<DiffsScreen> createState() => _DiffsScreenState();
}

class _DiffsScreenState extends State<DiffsScreen> {
  List<Diff> _diffs = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final api = widget.settings.api;
    if (api == null) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final diffs = await api.listDiffs();
      diffs.sort((a, b) {
        // Pending first, then newest first.
        final aPending = a.status == DiffStatus.pending ? 0 : 1;
        final bPending = b.status == DiffStatus.pending ? 0 : 1;
        if (aPending != bPending) return aPending - bPending;
        return b.createdAt.compareTo(a.createdAt);
      });
      if (!mounted) return;
      setState(() {
        _diffs = diffs;
        _loading = false;
      });
    } on RelayException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  Future<void> _approve(Diff diff) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('الموافقة على التعديل؟'),
        content: Text(
          '"${diff.title}"\n\n'
          '${diff.files.length} ملفات • +${diff.totalAdditions} −${diff.totalDeletions}\n\n'
          'سيتم تطبيق هذا التعديل على جهازك.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('موافقة وتطبيق'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await widget.settings.api!.approveDiff(diff.id);
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تمت الموافقة وتطبيق التعديل.')),
        );
      }
    } on RelayException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }

  Future<void> _reject(Diff diff) async {
    final reasonController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('رفض التعديل؟'),
        content: TextField(
          controller: reasonController,
          decoration: const InputDecoration(
            labelText: 'سبب الرفض (اختياري)',
            hintText: 'مثال: غيّر اسم الدالة فقط',
          ),
          maxLines: 2,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('رفض'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await widget.settings.api!.rejectDiff(
        diff.id,
        reason: reasonController.text.isEmpty ? null : reasonController.text,
      );
      await _load();
    } on RelayException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error!, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton(onPressed: _load, child: const Text('إعادة المحاولة')),
          ],
        ),
      );
    }
    if (_diffs.isEmpty) {
      return const Center(
        child: Text('لا توجد تعديلات مقترحة حالياً.\nسيظهر هنا كل تعديل يقترحه الوكيل.'),
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: _diffs.length,
        itemBuilder: (context, index) {
          final diff = _diffs[index];
          final pending = diff.status == DiffStatus.pending;
          return Card(
            child: ExpansionTile(
              title: Text(diff.title),
              subtitle: Text(
                '${diff.files.length} ملفات • +${diff.totalAdditions} −${diff.totalDeletions}',
              ),
              trailing: StatusChip.forDiff(diff.status),
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(diff.summary),
                      const SizedBox(height: 8),
                      for (final file in diff.files)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: Row(
                            children: [
                              const Icon(Icons.insert_drive_file_outlined,
                                  size: 16),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  file.path,
                                  textDirection: TextDirection.ltr,
                                  style: const TextStyle(fontFamily: 'monospace'),
                                ),
                              ),
                              Text(
                                '+${file.additions} −${file.deletions}',
                                style: const TextStyle(fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                      if (diff.rejectReason != null) ...[
                        const SizedBox(height: 8),
                        Text('سبب الرفض: ${diff.rejectReason}'),
                      ],
                      if (pending) ...[
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: FilledButton.icon(
                                onPressed: () => _approve(diff),
                                icon: const Icon(Icons.check),
                                label: const Text('موافقة'),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () => _reject(diff),
                                icon: const Icon(Icons.close),
                                label: const Text('رفض'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
