import 'package:abdfaith_agent_remote/models/agent.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Agent', () {
    test('parses status and task from JSON', () {
      final agent = Agent.fromJson({
        'id': 'agent-1',
        'name': 'opencode — my-app',
        'kind': 'opencode',
        'project': 'my-app',
        'status': 'running',
        'currentTask': 'إضافة صفحة الإعدادات',
        'startedAt': '2026-11-30T10:00:00.000Z',
      });
      expect(agent.status, AgentStatus.running);
      expect(agent.status.arabicLabel, 'يعمل');
      expect(agent.currentTask, 'إضافة صفحة الإعدادات');
    });

    test('unknown status falls back to idle', () {
      final agent = Agent.fromJson({
        'id': 'agent-9',
        'name': 'x',
        'kind': 'cli',
        'project': 'p',
        'status': 'something-new',
      });
      expect(agent.status, AgentStatus.idle);
    });
  });

  group('Diff', () {
    test('sums additions and deletions across files', () {
      final diff = Diff.fromJson({
        'id': 'diff-001',
        'agentId': 'agent-1',
        'title': 'إضافة شاشة الإعدادات',
        'summary': 'شاشة جديدة مع حفظ محلي',
        'status': 'pending',
        'createdAt': '2026-11-30T10:05:00.000Z',
        'files': [
          {'path': 'lib/settings.dart', 'additions': 120, 'deletions': 4},
          {'path': 'lib/main.dart', 'additions': 8, 'deletions': 2},
        ],
      });
      expect(diff.totalAdditions, 128);
      expect(diff.totalDeletions, 6);
      expect(diff.status.arabicLabel, 'بانتظار المراجعة');
    });
  });

  group('LogLine', () {
    test('defaults level to info', () {
      final line = LogLine.fromJson({
        'time': '2026-11-30T10:06:00.000Z',
        'agentId': 'agent-1',
        'message': 'done',
      });
      expect(line.level, 'info');
      expect(line.message, 'done');
    });
  });
}
