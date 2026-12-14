import 'package:ai_learning_dashboard/models/api/assessment_model.dart';
import 'package:ai_learning_dashboard/models/api/module_model.dart';
import 'package:ai_learning_dashboard/models/api/statistics_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ModuleModel', () {
    test('parses the FastAPI module response', () {
      final module = ModuleModel.fromJson({
        'id': 12,
        'name': 'Machine Learning',
        'code': 'IA-401',
        'coefficient': 2.5,
        'description': null,
        'created_at': '2026-02-10T09:30:00',
      });

      expect(module.id, 12);
      expect(module.name, 'Machine Learning');
      expect(module.code, 'IA-401');
      expect(module.coefficient, 2.5);
      expect(module.description, isNull);
      expect(module.createdAt, DateTime(2026, 2, 10, 9, 30));
    });
  });

  group('AssessmentModel', () {
    test('null and zero durations both display as zero minutes', () {
      for (final duration in [null, 0]) {
        final grade = AssessmentModel.fromJson({
          'id': 1,
          'module_id': 1,
          'title': 'Quiz',
          'score': 12,
          'assessment_date': '2026-05-01',
          'study_duration': duration,
        });
        expect(grade.studyDuration, 0);
      }
    });

    test('parses API field names, nullable values, and dates', () {
      final assessment = AssessmentModel.fromJson({
        'id': 7,
        'module_id': 12,
        'title': 'Examen final',
        'score': 16.25,
        'assessment_date': '2026-05-21',
        'study_duration': 95,
        'notes': null,
        'created_at': '2026-05-21T11:00:00',
      });

      expect(assessment.id, 7);
      expect(assessment.moduleId, 12);
      expect(assessment.assessmentDate, DateTime(2026, 5, 21));
      expect(assessment.studyDuration, 95);
      expect(assessment.notes, isNull);
      expect(assessment.createdAt, DateTime(2026, 5, 21, 11));
    });
  });

  test('statistics preserves unavailable averages and trends as null', () {
    final statistics = ModuleStatisticsModel.fromJson({
      'id': 3,
      'name': 'Algèbre',
      'code': 'MAT-101',
      'coefficient': 1,
      'assessment_count': 0,
      'study_session_count': 0,
      'average': null,
      'evolution': null,
      'total_study_duration': 0,
      'best_score': null,
      'lowest_score': null,
    });

    expect(statistics.average, isNull);
    expect(statistics.evolution, isNull);
    expect(statistics.bestScore, isNull);
    expect(statistics.lowestScore, isNull);
  });

  test(
    'statistics parses FastAPI counts and chronological evolution fields',
    () {
      final statistics = StatisticsModel.fromJson({
        'total_modules': 1,
        'total_assessments': 1,
        'total_study_sessions': 2,
        'overall_average': 15.5,
        'total_study_duration': 90,
        'study_hours': 1,
        'study_minutes': 30,
        'modules': [
          {
            'id': 12,
            'name': 'Machine Learning',
            'code': 'IA-401',
            'coefficient': 2.5,
            'assessment_count': 1,
            'study_session_count': 2,
            'average': 15.5,
            'evolution': null,
            'total_study_duration': 90,
            'best_score': 15.5,
            'lowest_score': 15.5,
          },
        ],
        'evolution': [
          {
            'id': 7,
            'title': 'Examen final',
            'assessment_date': '2026-05-21',
            'score': 15.5,
            'module_id': 12,
            'module_name': 'Machine Learning',
            'study_duration': 120,
          },
        ],
      });

      expect(statistics.totalStudySessions, 2);
      expect(statistics.totalStudyDuration, 90);
      expect(statistics.modules.single.studySessionCount, 2);
      expect(statistics.evolution.single.moduleId, 12);
      expect(statistics.evolution.single.assessmentDate, DateTime(2026, 5, 21));
      expect(statistics.evolution.single.historicalStudyDuration, 120);
    },
  );
}
