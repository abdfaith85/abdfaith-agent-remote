import 'package:flutter/material.dart';

import '../models/agent.dart';

/// Small coloured chip showing an agent or diff status in Arabic.
class StatusChip extends StatelessWidget {
  final String label;
  final Color color;

  const StatusChip({super.key, required this.label, required this.color});

  factory StatusChip.forAgent(AgentStatus status) {
    switch (status) {
      case AgentStatus.running:
        return StatusChip(label: status.arabicLabel, color: Colors.green);
      case AgentStatus.idle:
        return StatusChip(label: status.arabicLabel, color: Colors.grey);
      case AgentStatus.finished:
        return StatusChip(label: status.arabicLabel, color: Colors.blue);
      case AgentStatus.error:
        return StatusChip(label: status.arabicLabel, color: Colors.red);
      case AgentStatus.stopped:
        return StatusChip(label: status.arabicLabel, color: Colors.orange);
    }
  }

  factory StatusChip.forDiff(DiffStatus status) {
    switch (status) {
      case DiffStatus.pending:
        return StatusChip(label: status.arabicLabel, color: Colors.amber);
      case DiffStatus.approved:
        return StatusChip(label: status.arabicLabel, color: Colors.green);
      case DiffStatus.rejected:
        return StatusChip(label: status.arabicLabel, color: Colors.red);
      case DiffStatus.applied:
        return StatusChip(label: status.arabicLabel, color: Colors.blue);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Chip(
      label: Text(label, style: const TextStyle(fontSize: 12)),
      backgroundColor: color.withOpacity(0.15),
      side: BorderSide(color: color.withOpacity(0.4)),
      visualDensity: VisualDensity.compact,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );
  }
}
