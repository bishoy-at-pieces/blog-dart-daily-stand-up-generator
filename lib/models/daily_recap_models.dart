import 'package:hive/hive.dart';

part 'daily_recap_models.g.dart';

/// Data class for daily recap - stored in Hive
@HiveType(typeId: 0)
class DailyRecapData extends HiveObject {
  @HiveField(0)
  final DateTime date;

  @HiveField(1)
  final String summary;

  @HiveField(2)
  final List<String> people;

  @HiveField(3)
  final List<ProjectData> projects;

  @HiveField(4)
  final List<String> reminders;

  @HiveField(5)
  final List<String> notes;

  DailyRecapData({
    required this.date,
    required this.summary,
    required this.people,
    required this.projects,
    required this.reminders,
    required this.notes,
  });

  factory DailyRecapData.fromJson(DateTime date, Map<String, dynamic> json) {
    return DailyRecapData(
      date: date,
      summary: json['summary'] as String? ?? 'No summary available',
      people:
          (json['people'] as List?)?.map((e) => e.toString()).toList() ?? [],
      projects:
          (json['projects'] as List?)
              ?.map((e) => ProjectData.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      reminders:
          (json['reminders'] as List?)?.map((e) => e.toString()).toList() ?? [],
      notes: (json['notes'] as List?)?.map((e) => e.toString()).toList() ?? [],
    );
  }

  factory DailyRecapData.empty(DateTime date) {
    return DailyRecapData(
      date: date,
      summary: 'No activity recorded for this day',
      people: [],
      projects: [],
      reminders: [],
      notes: [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'summary': summary,
      'people': people,
      'projects': projects.map((p) => p.toJson()).toList(),
      'reminders': reminders,
      'notes': notes,
    };
  }
}

/// Project data from daily recap
@HiveType(typeId: 1)
class ProjectData {
  @HiveField(0)
  final String name;

  @HiveField(1)
  final String description;

  @HiveField(2)
  final ProjectStatus status;

  ProjectData({
    required this.name,
    required this.description,
    required this.status,
  });

  factory ProjectData.fromJson(Map<String, dynamic> json) {
    return ProjectData(
      name: json['name'] as String? ?? 'Unnamed Project',
      description: json['description'] as String? ?? 'No description',
      status: _parseStatus(json['status'] as String?),
    );
  }

  static ProjectStatus _parseStatus(String? status) {
    switch (status?.toLowerCase()) {
      case 'completed':
        return ProjectStatus.completed;
      case 'in_progress':
        return ProjectStatus.inProgress;
      case 'not_started':
        return ProjectStatus.notStarted;
      default:
        return ProjectStatus.inProgress;
    }
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'description': description,
      'status': status.toString().split('.').last,
    };
  }
}

@HiveType(typeId: 2)
enum ProjectStatus {
  @HiveField(0)
  completed,

  @HiveField(1)
  inProgress,

  @HiveField(2)
  notStarted,
}

/// Data class to hold a summary with its content
class SummaryWithContent {
  final String id;
  final String title;
  final String content;
  final DateTime timestamp;

  SummaryWithContent({
    required this.id,
    required this.title,
    required this.content,
    required this.timestamp,
  });
}
