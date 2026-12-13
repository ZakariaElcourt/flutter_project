import 'dart:convert';

import 'package:ai_learning_dashboard/l10n/app_localizations.dart';
import 'package:ai_learning_dashboard/models/statistics_models.dart';
import 'package:ai_learning_dashboard/services/statistics_pdf.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final language in ['fr', 'en', 'ar']) {
    test('exports a multipage PDF report in $language', () async {
      final labels = await AppLocalizations.delegate.load(Locale(language));
      final snapshot = StatisticsSnapshot(
        availableModules: const [],
        totalModules: 1,
        totalAssessments: 100,
        totalStudySessions: 0,
        totalStudyMinutes: 0,
        studyHours: 0,
        studyMinutes: 0,
        modules: const [],
        gradeHistory: List.generate(
          100,
          (id) => StatisticsGradePoint(
            id: id,
            title: 'اختبار $id',
            moduleId: 1,
            moduleName: 'Analyse numérique',
            date: DateTime(2026, 12, 11),
            score: 16,
          ),
        ),
      );

      final bytes = await buildStatisticsPdf(
        snapshot,
        labels,
        labels.statisticsPeriod30d,
      );
      final pdf = latin1.decode(bytes);
      expect(pdf, startsWith('%PDF-'));
      expect(RegExp(r'/Type\s*/Page\b').allMatches(pdf).length, greaterThan(1));
    });
  }
}
