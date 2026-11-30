/// Data models for Abdfaith Agent Remote.
///
/// All models are plain Dart classes with explicit `fromJson` / `toJson`.
/// No code generation, no telemetry, no device identifiers.

enum AgentStatus { running, idle, finished, error, stopped }

extension AgentStatusLabel on AgentStatus {
  String get arabicLabel {
    switch (this) {
      case AgentStatus.running:
        return 'يعمل';
      case AgentStatus.idle:
        return 'خامل';
      case AgentStatus.finished:
        return 'انتهى';
      case AgentStatus.error:
        return 'خطأ';
      case AgentStatus.stopped:
        return 'متوقف';
    }
  }
}

AgentStatus agentStatusFromString(String value) {
  return AgentStatus.values.firstWhere(
    (s) => s.name == value,
    orElse: () => AgentStatus.idle,
  );
}

class Agent {
  final String id;
  final String name;
  final String kind; // e.g. "opencode", "codex", "cli"
  final String project;
  final AgentStatus status;
  final String? currentTask;
  final DateTime? startedAt;

  const Agent({
    required this.id,
    required this.name,
    required this.kind,
    required this.project,
    required this.status,
    this.currentTask,
    this.startedAt,
  });

  factory Agent.fromJson(Map<String, dynamic> json) => Agent(
        id: json['id'] as String,
        name: json['name'] as String,
        kind: json['kind'] as String? ?? 'cli',
        project: json['project'] as String? ?? '',
        status: agentStatusFromString(json['status'] as String? ?? 'idle'),
        currentTask: json['currentTask'] as String?,
        startedAt: json['startedAt'] == null
            ? null
            : DateTime.tryParse(json['startedAt'] as String),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'kind': kind,
        'project': project,
        'status': status.name,
        'currentTask': currentTask,
        'startedAt': startedAt?.toIso8601String(),
      };
}

enum DiffStatus { pending, approved, rejected, applied }

extension DiffStatusLabel on DiffStatus {
  String get arabicLabel {
    switch (this) {
      case DiffStatus.pending:
        return 'بانتظار المراجعة';
      case DiffStatus.approved:
        return 'تمت الموافقة';
      case DiffStatus.rejected:
        return 'مرفوض';
      case DiffStatus.applied:
        return 'تم التطبيق';
    }
  }
}

DiffStatus diffStatusFromString(String value) {
  return DiffStatus.values.firstWhere(
    (s) => s.name == value,
    orElse: () => DiffStatus.pending,
  );
}

class DiffFile {
  final String path;
  final int additions;
  final int deletions;

  const DiffFile({
    required this.path,
    required this.additions,
    required this.deletions,
  });

  factory DiffFile.fromJson(Map<String, dynamic> json) => DiffFile(
        path: json['path'] as String,
        additions: (json['additions'] as num?)?.toInt() ?? 0,
        deletions: (json['deletions'] as num?)?.toInt() ?? 0,
      );
}

class Diff {
  final String id;
  final String agentId;
  final String title;
  final String summary;
  final List<DiffFile> files;
  final DiffStatus status;
  final DateTime createdAt;
  final String? rejectReason;

  const Diff({
    required this.id,
    required this.title,
    required this.agentId,
    required this.summary,
    required this.files,
    required this.status,
    required this.createdAt,
    this.rejectReason,
  });

  int get totalAdditions =>
      files.fold(0, (sum, f) => sum + f.additions);
  int get totalDeletions =>
      files.fold(0, (sum, f) => sum + f.deletions);

  factory Diff.fromJson(Map<String, dynamic> json) => Diff(
        id: json['id'] as String,
        agentId: json['agentId'] as String? ?? '',
        title: json['title'] as String? ?? '',
        summary: json['summary'] as String? ?? '',
        files: (json['files'] as List<dynamic>? ?? [])
            .map((e) => DiffFile.fromJson(e as Map<String, dynamic>))
            .toList(),
        status: diffStatusFromString(json['status'] as String? ?? 'pending'),
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
            DateTime.now(),
        rejectReason: json['rejectReason'] as String?,
      );
}

class LogLine {
  final DateTime time;
  final String agentId;
  final String level; // info | warn | error
  final String message;

  const LogLine({
    required this.time,
    required this.agentId,
    required this.level,
    required this.message,
  });

  factory LogLine.fromJson(Map<String, dynamic> json) => LogLine(
        time: DateTime.tryParse(json['time'] as String? ?? '') ??
            DateTime.now(),
        agentId: json['agentId'] as String? ?? '',
        level: json['level'] as String? ?? 'info',
        message: json['message'] as String? ?? '',
      );
}
