import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:pdf/widgets.dart' as pw;

import '../l10n/app_localizations.dart';
import '../models/statistics_models.dart';
import 'statistics_csv.dart';

Future<Uri?> saveStatisticsPdf(
  StatisticsSnapshot snapshot,
  AppLocalizations labels,
  String periodLabel,
) async {
  return FilePicker.saveFile(
    fileName: 'statistiques.pdf',
    mimeType: 'application/pdf',
    bytes: await buildStatisticsPdf(snapshot, labels, periodLabel),
  );
}

Future<Uint8List> buildStatisticsPdf(
  StatisticsSnapshot snapshot,
  AppLocalizations labels,
  String periodLabel,
) async {
  final rtl = labels.localeName.startsWith('ar');
  final direction = rtl ? pw.TextDirection.rtl : pw.TextDirection.ltr;
  final latin = pw.Font.ttf(
    await rootBundle.load('assets/fonts/NotoSans-Regular.ttf'),
  );
  final arabic = pw.Font.ttf(
    await rootBundle.load('assets/fonts/NotoSansArabic-Regular.ttf'),
  );
  final base = rtl ? arabic : latin;
  final theme = pw.ThemeData.withFont(
    base: base,
    bold: base,
    fontFallback: [rtl ? latin : arabic],
  );
  final document = pw.Document(title: labels.statisticsTitle, theme: theme);
  pw.Widget table(pw.Context context, StatisticsCsv type) {
    final rows = statisticsExportRows(type, snapshot, labels)
        .map(
          (row) => (rtl ? row.reversed : row)
              .map((cell) => cell?.toString() ?? '—')
              .toList(),
        )
        .toList();
    return pw.TableHelper.fromTextArray(
      context: context,
      headers: rows.first,
      data: rows.skip(1).toList(),
      headerDirection: direction,
      tableDirection: direction,
      cellAlignment: const pw.AlignmentDirectional(-1, 0),
      headerAlignment: const pw.AlignmentDirectional(-1, 0),
    );
  }

  document.addPage(
    pw.MultiPage(
      maxPages: 1000,
      textDirection: direction,
      header: (_) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            labels.statisticsTitle,
            style: const pw.TextStyle(fontSize: 18),
          ),
          pw.Text(periodLabel),
          pw.SizedBox(height: 12),
        ],
      ),
      build: (context) => [
        table(context, StatisticsCsv.modules),
        pw.SizedBox(height: 18),
        pw.Text(
          labels.statisticsPdfGrades,
          style: const pw.TextStyle(fontSize: 14),
        ),
        table(context, StatisticsCsv.grades),
      ],
    ),
  );
  return document.save();
}
