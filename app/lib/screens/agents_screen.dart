import 'package:flutter/material.dart';

import '../main.dart';
import '../models/agent.dart';
import '../services/api.dart';
import '../services/discovery.dart';
import '../widgets/status_chip.dart';

/// Agents screen: who is running, on which project, and what it is doing.
/// Pull-to-refresh re-fetches from the relay; the stop button asks first.
class AgentsScreen extends StatefulWidget {
  final RelaySettings settings;

  const AgentsScreen({super.key, required this.settings});

  @override
  State<AgentsScreen> createState() => _AgentsScreenState();
}

class _AgentsScreenState extends State<AgentsScreen> {
  List<Agent> _agents = [];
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
      final agents = await api.listAgents();
      if (!mounted) return;
      setState(() {
        _agents = agents;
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

  Future<void> _stop(Agent agent) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('إيقاف الوكيل؟'),
        content: Text('سيتم إيقاف "${agent.name}" فوراً.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('إيقاف'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await widget.settings.api!.stopAgent(agent.id);
      await _load();
    } on RelayException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }

  Future<void> _rediscover() async {
    final found = await RelayDiscovery().discover();
    if (!mounted) return;
    if (found.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('لم يتم العثور على وسيط آخر.')),
      );
      return;
    }
    final picked = await showDialog<DiscoveredRelay>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('وسيط مكتشف'),
        children: [
          for (final r in found)
            SimpleDialogOption(
              onPressed: () => Navigator.of(ctx).pop(r),
              child: Text('${r.name} — ${r.baseUrl}'),
            ),
        ],
      ),
    );
    if (picked != null) {
      await widget.settings.save(picked.baseUrl, widget.settings.token);
      await _load();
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
    if (_agents.isEmpty) {
      return const Center(child: Text('لا يوجد وكلاء معروفون حالياً.'));
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: _agents.length + 1,
        itemBuilder: (context, index) {
          if (index == 0) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: OutlinedButton.icon(
                onPressed: _rediscover,
                icon: const Icon(Icons.radar),
                label: const Text('بحث عن وسيط آخر في الشبكة'),
              ),
            );
          }
          final agent = _agents[index - 1];
          return Card(
            child: ListTile(
              leading: const Icon(Icons.smart_toy_outlined, size: 32),
              title: Text(agent.name),
              subtitle: Text(
                '${agent.kind} • ${agent.project}\n'
                '${agent.currentTask ?? 'لا توجد مهمة حالية'}',
              ),
              isThreeLine: true,
              trailing: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  StatusChip.forAgent(agent.status),
                  if (agent.status == AgentStatus.running)
                    TextButton(
                      onPressed: () => _stop(agent),
                      child: const Text('إيقاف'),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
