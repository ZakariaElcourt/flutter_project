import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

import '../data/services/api_date.dart';
import '../l10n/app_localizations.dart';
import '../models/statistics_models.dart';

enum StatisticsCsv { grades, modules }

Future<Uri?> saveStatisticsCsv(
  StatisticsCsv type,
  StatisticsSnapshot snapshot,
  AppLocalizations labels,
) {
  return FilePicker.saveFile(
    fileName: type == StatisticsCsv.grades ? 'notes.csv' : 'statistiques.csv',
    mimeType: 'text/csv',
    bytes: encodeCsv(statisticsExportRows(type, snapshot, labels)),
  );
}

List<List<Object?>> statisticsExportRows(
  StatisticsCsv type,
  StatisticsSnapshot snapshot,
  AppLocalizations labels,
) {
  return switch (type) {
    StatisticsCsv.grades => [
      [
        labels.commonModuleLabel,
        labels.assessmentTitleLabel,
        labels.commonDate,
        labels.assessmentScoreLabel,
      ],
      for (final point in snapshot.gradeHistory)
        [point.moduleName, point.title, formatApiDate(point.date), point.score],
    ],
    StatisticsCsv.modules => [
      [
        labels.commonModuleLabel,
        labels.csvAverage,
        labels.commonAssessmentsLabel,
        labels.commonSessionsLabel,
        labels.csvStudyMinutes,
      ],
      [
        labels.statisticsPeriodAll,
        snapshot.overallAverage,
        snapshot.totalAssessments,
        snapshot.totalStudySessions,
        snapshot.totalStudyMinutes,
      ],
      for (final module in snapshot.modules)
        [
          module.name,
          module.average,
          module.assessmentCount,
          module.studySessionCount,
          module.totalStudyDuration,
        ],
    ],
  };
}

Uint8List encodeCsv(Iterable<List<Object?>> rows) {
  final output = StringBuffer(String.fromCharCode(0xfeff));
  final formula = RegExp(r'^[=+@-]');
  for (final row in rows) {
    output.write(
      row
          .map((value) {
            var text = value?.toString() ?? '';
            if (value is String && formula.hasMatch(value.trimLeft())) {
              text = "'$text";
            }
            return '"${text.replaceAll('"', '""')}"';
          })
          .join(','),
    );
    output.write(String.fromCharCodes([13, 10]));
  }
  return Uint8List.fromList(utf8.encode(output.toString()));
}
