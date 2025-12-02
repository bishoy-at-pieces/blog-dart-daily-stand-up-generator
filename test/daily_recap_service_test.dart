import 'package:flutter_test/flutter_test.dart';
import 'package:daily_recap_app/models/daily_recap_models.dart';

void main() {
  group('DailyRecapData', () {
    test('fromJson creates valid DailyRecapData object', () {
      final date = DateTime(2025, 11, 4);
      final json = {
        'summary': 'Test summary',
        'people': ['Alice', 'Bob'],
        'projects': [
          {
            'name': 'Project A',
            'description': 'Test project',
            'status': 'completed',
          }
        ],
        'reminders': ['Test reminder'],
        'notes': ['Test note'],
      };

      final recap = DailyRecapData.fromJson(date, json);

      expect(recap.date, date);
      expect(recap.summary, 'Test summary');
      expect(recap.people, ['Alice', 'Bob']);
      expect(recap.projects.length, 1);
      expect(recap.projects.first.name, 'Project A');
      expect(recap.projects.first.status, ProjectStatus.completed);
      expect(recap.reminders, ['Test reminder']);
      expect(recap.notes, ['Test note']);
    });

    test('empty creates DailyRecapData with empty fields', () {
      final date = DateTime(2025, 11, 4);
      final recap = DailyRecapData.empty(date);

      expect(recap.date, date);
      expect(recap.summary, 'No activity recorded for this day');
      expect(recap.people, isEmpty);
      expect(recap.projects, isEmpty);
      expect(recap.reminders, isEmpty);
      expect(recap.notes, isEmpty);
    });

    test('toJson returns correct format', () {
      final date = DateTime(2025, 11, 4);
      final recap = DailyRecapData(
        date: date,
        summary: 'Test',
        people: ['Alice'],
        projects: [
          ProjectData(
            name: 'Test Project',
            description: 'Description',
            status: ProjectStatus.inProgress,
          ),
        ],
        reminders: ['Reminder'],
        notes: ['Note'],
      );

      final json = recap.toJson();

      expect(json['summary'], 'Test');
      expect(json['people'], ['Alice']);
      expect(json['projects'], isA<List>());
      expect((json['projects'] as List).length, 1);
      expect(json['reminders'], ['Reminder']);
      expect(json['notes'], ['Note']);
    });
  });

  group('ProjectData', () {
    test('fromJson parses project correctly', () {
      final json = {
        'name': 'Test Project',
        'description': 'Test Description',
        'status': 'in_progress',
      };

      final project = ProjectData.fromJson(json);

      expect(project.name, 'Test Project');
      expect(project.description, 'Test Description');
      expect(project.status, ProjectStatus.inProgress);
    });

    test('fromJson handles completed status', () {
      final json = {
        'name': 'Done',
        'description': 'Finished',
        'status': 'completed',
      };

      final project = ProjectData.fromJson(json);
      expect(project.status, ProjectStatus.completed);
    });

    test('fromJson handles not_started status', () {
      final json = {
        'name': 'Future',
        'description': 'Not yet',
        'status': 'not_started',
      };

      final project = ProjectData.fromJson(json);
      expect(project.status, ProjectStatus.notStarted);
    });

    test('fromJson defaults to inProgress for invalid status', () {
      final json = {
        'name': 'Test',
        'description': 'Desc',
        'status': 'invalid_status',
      };

      final project = ProjectData.fromJson(json);
      expect(project.status, ProjectStatus.inProgress);
    });

    test('toJson returns correct format', () {
      final project = ProjectData(
        name: 'Test',
        description: 'Desc',
        status: ProjectStatus.completed,
      );

      final json = project.toJson();

      expect(json['name'], 'Test');
      expect(json['description'], 'Desc');
      expect(json['status'], 'completed');
    });
  });

  group('SummaryWithContent', () {
    test('creates object with all fields', () {
      final timestamp = DateTime.now();
      final summary = SummaryWithContent(
        id: 'test-id',
        title: 'Test Title',
        content: 'Test Content',
        timestamp: timestamp,
      );

      expect(summary.id, 'test-id');
      expect(summary.title, 'Test Title');
      expect(summary.content, 'Test Content');
      expect(summary.timestamp, timestamp);
    });
  });
}

