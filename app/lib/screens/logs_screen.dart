import 'dart:async';

import 'package:flutter/material.dart';

import '../main.dart';
import '../models/agent.dart';
import '../services/api.dart';
import '../services/notifications.dart';

/// Logs screen: live-ish log tail for one agent (or all).
/// Polls every 5 seconds in v0.1; the SSE stream replaces polling
/// once the relay's /api/events subscription is wired in the app.
class LogsScreen extends StatefulWidget {
  final RelaySettings settings;

  const LogsScreen({super.key, required this.settings});

  @override
  State<LogsScreen> createState() => _LogsScreenState();
}

class _LogsScreenState extends State<LogsScreen> {
  List<Agent> _agents = [];
  String? _selectedAgentId; // null = all agents
  List<LogLine> _lines = [];
  bool _loading = true;
  String? _error;
  Timer? _timer;
  bool _autoScroll = true;
  final ScrollController _scroll = ScrollController();
  final Set<String> _notifiedFinished = {};

  @override
  void initState() {
    super.initState();
    _loadAgentsThenLogs();
    _timer = Timer.periodic(const Duration(seconds: 5), (_) => _loadLogs());
  }

  @override
  void dispose() {
    _timer?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _loadAgentsThenLogs() async {
    final api = widget.settings.api;
    if (api == null) return;
    try {
      _agents = await api.listAgents();
      await _loadLogs();
      _checkFinished();
    } on RelayException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  Future<void> _loadLogs() async {
    final api = widget.settings.api;
    if (api == null) return;
    try {
      final lines = await api.listLogs(
        agentId: _selectedAgentId,
        limit: 200,
      );
      if (!mounted) return;
      setState(() {
        _lines = lines;
        _loading = false;
        _error = null;
      });
      if (_autoScroll && _scroll.hasClients) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (_scroll.hasClients) {
            _scroll.jumpTo(_scroll.position.maxScrollExtent);
          }
        });
      }
    } on RelayException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  void _checkFinished() {
    for (final agent in _agents) {
      if (agent.status == AgentStatus.finished &&
          !_notifiedFinished.contains(agent.id)) {
        _notifiedFinished.add(agent.id);
        LocalNotifier.agentFinished(agent.name);
      }
    }
  }

  Color _levelColor(String level) {
    switch (level) {
      case 'error':
        return Colors.red;
      case 'warn':
        return Colors.orange;
      default:
        return Colors.grey;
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
            FilledButton(onPressed: _loadLogs, child: const Text('إعادة المحاولة')),
          ],
        ),
      );
    }
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Expanded(
                child: DropdownButton<String?>(
                  value: _selectedAgentId,
                  isExpanded: true,
                  hint: const Text('كل الوكلاء'),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('كل الوكلاء')),
                    for (final a in _agents)
                      DropdownMenuItem(value: a.id, child: Text(a.name)),
                  ],
                  onChanged: (value) {
                    setState(() => _selectedAgentId = value);
                    _loadLogs();
                  },
                ),
              ),
              const SizedBox(width: 8),
              FilterChip(
                label: const Text('تمرير تلقائي'),
                selected: _autoScroll,
                onSelected: (v) => setState(() => _autoScroll = v),
              ),
              IconButton(
                icon: const Icon(Icons.refresh),
                tooltip: 'تحديث الآن',
                onPressed: _loadLogs,
              ),
            ],
          ),
        ),
        Expanded(
          child: _lines.isEmpty
              ? const Center(child: Text('لا توجد سطور سجل بعد.'))
              : ListView.builder(
                  controller: _scroll,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  itemCount: _lines.length,
                  itemBuilder: (context, index) {
                    final line = _lines[index];
                    final time =
                        '${line.time.hour.toString().padLeft(2, '0')}:'
                        '${line.time.minute.toString().padLeft(2, '0')}:'
                        '${line.time.second.toString().padLeft(2, '0')}';
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(time,
                              style: TextStyle(
                                  fontFamily: 'monospace',
                                  color: Colors.grey[600],
                                  fontSize: 12)),
                          const SizedBox(width: 8),
                          Container(
                            width: 8,
                            height: 8,
                            margin: const EdgeInsets.only(top: 5),
                            decoration: BoxDecoration(
                              color: _levelColor(line.level),
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              line.message,
                              textDirection: TextDirection.ltr,
                              textAlign: TextAlign.left,
                              style: const TextStyle(
                                  fontFamily: 'monospace', fontSize: 13),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
