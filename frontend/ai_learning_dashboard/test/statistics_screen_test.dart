import 'package:ai_learning_dashboard/l10n/app_localizations.dart';

import 'dart:convert';

import 'package:ai_learning_dashboard/core/network/api_client.dart';
import 'package:ai_learning_dashboard/screens/statistics_screen.dart';
import 'package:ai_learning_dashboard/services/fast_api_statistics_repository.dart';
import 'package:ai_learning_dashboard/services/statistics_repository.dart';
import 'package:ai_learning_dashboard/theme/app_theme.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  testWidgets('mobile export menu exposes both CSVs and PDF', (tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final client = _client(responseFor: _normalResponse);
    addTearDown(client.close);
    await tester.pumpWidget(_app(FastApiStatisticsRepository(client: client)));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Exporter les données'));
    await tester.pumpAndSettle();
    expect(find.text('Exporter les notes'), findsOneWidget);
    expect(find.text('Exporter les statistiques'), findsOneWidget);
    expect(find.text('Exporter les notes et statistiques en PDF'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Mes statistiques'), findsOneWidget);
  });

  testWidgets('deleted module restores the statistics filters', (tester) async {
    var removed = false;
    final requests = <http.Request>[];
    final client = _client(
      requests: requests,
      responseFor: (request) {
        if (removed && request.url.queryParameters['module_id'] == '1') {
          return http.Response('{"detail":"Module introuvable"}', 404);
        }
        if (removed && request.url.path == '/statistics/modules') {
          return http.Response(jsonEncode([_algebra()]), 200);
        }
        return _normalResponse(request);
      },
    );
    addTearDown(client.close);
    final repository = FastApiStatisticsRepository(client: client);
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();
    await tester.tap(find.text('7 jours'));
    await tester.pumpAndSettle();
    final filter = find.byType(DropdownButtonFormField<String?>);
    await tester.tap(filter);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Deep Learning').last);
    await tester.pumpAndSettle();
    removed = true;
    await tester.pumpWidget(_app(repository, refreshToken: 1));
    await tester.pumpAndSettle();
    expect(filter, findsOneWidget);
    expect(requests.last.url.queryParameters['module_id'], isNull);
    expect(requests.last.url.queryParameters['start_date'], isNotNull);
  });

  testWidgets('affiche les statistiques API et recharge les filtres', (
    WidgetTester tester,
  ) async {
    final requests = <http.Request>[];
    final client = _client(
      requests: requests,
      responseFor: (request) => _normalResponse(request),
    );
    addTearDown(client.close);
    final repository = FastApiStatisticsRepository(
      client: client,
      clock: () => DateTime(2026, 12, 9),
    );

    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    expect(find.text('Mes statistiques'), findsOneWidget);
    expect(find.byType(LineChart), findsOneWidget);
    expect(find.text('14,5'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);

    await tester.tap(find.text('7 jours'));
    await tester.pumpAndSettle();
    expect(requests[2].url.queryParameters['start_date'], '2026-12-03');
    expect(requests[2].url.queryParameters['end_date'], '2026-12-09');

    await tester.tap(find.byType(DropdownButtonFormField<String?>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Deep Learning').last);
    await tester.pumpAndSettle();

    expect(requests.last.url.path, '/statistics/modules/1');
    expect(requests[4].url.queryParameters['module_id'], '1');
    await tester.scrollUntilVisible(
      find.text('1h 30m'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('1h 30m'), findsOneWidget);
  });

  testWidgets('la comparaison filtre les barres sans recharger les données', (
    tester,
  ) async {
    final requests = <http.Request>[];
    final client = _client(
      requests: requests,
      responseFor: (request) {
        if (request.url.path == '/statistics/modules') {
          return http.Response(
            jsonEncode([
              _module(),
              {..._algebra(), 'average': 13.5},
            ]),
            200,
          );
        }
        return _normalResponse(request);
      },
    );
    addTearDown(client.close);
    await tester.pumpWidget(_app(FastApiStatisticsRepository(client: client)));
    await tester.pumpAndSettle();

    final chart = find.byType(BarChart);
    await tester.scrollUntilVisible(
      chart,
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(tester.widget<BarChart>(chart).data.barGroups, hasLength(2));

    final chip = find.widgetWithText(FilterChip, 'Deep Learning').last;
    await tester.drag(find.byType(ListView).first, const Offset(0, 150));
    await tester.pumpAndSettle();
    await tester.tap(chip.hitTestable());
    await tester.pumpAndSettle();
    expect(tester.widget<BarChart>(chart).data.barGroups, hasLength(1));
    expect(requests, hasLength(2));
  });

  testWidgets('zooms and resets the progression chart without an API reload', (
    tester,
  ) async {
    final requests = <http.Request>[];
    final client = _client(requests: requests, responseFor: _normalResponse);
    addTearDown(client.close);
    await tester.pumpWidget(_app(FastApiStatisticsRepository(client: client)));
    await tester.pumpAndSettle();

    final zoomIn = find.byTooltip('Agrandir le graphique');
    await tester.scrollUntilVisible(
      zoomIn,
      150,
      scrollable: find.byType(Scrollable).first,
    );
    final chart = tester.widget<LineChart>(find.byType(LineChart));
    final controller = chart.transformationConfig.transformationController!;
    final count = requests.length;
    expect(chart.transformationConfig.scaleAxis, FlScaleAxis.horizontal);
    expect(chart.data.minY, 0);
    expect(chart.data.maxY, 20);
    expect(controller.value.getMaxScaleOnAxis(), 1);

    await tester.tap(zoomIn);
    await tester.pumpAndSettle();
    expect(controller.value.getMaxScaleOnAxis(), 1.5);
    await tester.tap(find.byTooltip('Réduire le graphique'));
    await tester.pumpAndSettle();
    expect(controller.value.getMaxScaleOnAxis(), closeTo(1, 0.001));
    await tester.tap(zoomIn);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Réinitialiser le zoom'));
    await tester.pumpAndSettle();
    expect(controller.value.getMaxScaleOnAxis(), 1);
    expect(requests, hasLength(count));
  });

  testWidgets('une seule note est affichée sans courbe de tendance', (
    WidgetTester tester,
  ) async {
    final client = _client(
      responseFor: (request) => _singleGradeResponse(request),
    );
    addTearDown(client.close);
    final repository = FastApiStatisticsRepository(
      client: client,
      clock: () => DateTime(2026, 12, 9),
    );

    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    expect(
      find.text('Une seule évaluation : aucune tendance ne peut être tracée.'),
      findsOneWidget,
    );
    expect(find.byType(LineChart), findsNothing);
    expect(find.text('16,0 / 20'), findsWidgets);
  });

  testWidgets(
    'une seule séance reste un total sans série temporelle inventée',
    (WidgetTester tester) async {
      final client = _client(responseFor: _singleSessionResponse);
      addTearDown(client.close);
      final repository = FastApiStatisticsRepository(
        client: client,
        clock: () => DateTime(2026, 12, 9),
      );

      await tester.pumpWidget(_app(repository));
      await tester.pumpAndSettle();

      expect(find.text('1'), findsNWidgets(2));
      await tester.scrollUntilVisible(
        find.text('Aucune note pour cette période.'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Aucune note pour cette période.'), findsOneWidget);
      expect(find.byType(LineChart), findsNothing);
      expect(find.byType(BarChart), findsNothing);
      await tester.scrollUntilVisible(
        find.text('30m'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('30m'), findsWidgets);
    },
  );

  testWidgets('une réponse vide affiche zéro et des graphiques vides', (
    WidgetTester tester,
  ) async {
    final client = _client(responseFor: _emptyResponse);
    addTearDown(client.close);
    final repository = FastApiStatisticsRepository(
      client: client,
      clock: () => DateTime(2026, 12, 9),
    );

    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    expect(find.text('Aucune donnée statistique disponible'), findsOneWidget);
    expect(find.text('0'), findsNWidgets(3));
    await tester.scrollUntilVisible(
      find.text('Moyenne générale'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('--'), findsOneWidget);
    expect(find.byType(LineChart), findsNothing);
    expect(find.byType(BarChart), findsNothing);
    await tester.scrollUntilVisible(
      find.text('0m'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('0m'), findsOneWidget);
  });

  testWidgets('une erreur API affiche une action pour réessayer', (
    WidgetTester tester,
  ) async {
    final client = ApiClient(
      baseUrl: 'http://127.0.0.1:8000',
      client: MockClient((_) async => http.Response('server error', 500)),
    );
    addTearDown(client.close);
    final repository = FastApiStatisticsRepository(
      client: client,
      clock: () => DateTime(2026, 12, 9),
    );

    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    expect(find.text('Impossible de charger les statistiques'), findsOneWidget);
    expect(find.text('Réessayer'), findsOneWidget);
  });
}

Widget _app(StatisticsRepository repository, {int refreshToken = 0}) {
  return MaterialApp(
    locale: const Locale('fr'),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    theme: AppTheme.lightTheme,
    home: StatisticsScreen(repository: repository, refreshToken: refreshToken),
  );
}

ApiClient _client({
  List<http.Request>? requests,
  required http.Response Function(http.Request) responseFor,
}) {
  return ApiClient(
    baseUrl: 'http://127.0.0.1:8000',
    client: MockClient((request) async {
      requests?.add(request);
      return responseFor(request);
    }),
  );
}

http.Response _normalResponse(http.Request request) {
  if (request.url.path == '/statistics/') {
    final filtered = request.url.queryParameters.containsKey('module_id');
    return http.Response(
      jsonEncode(
        _statistics(
          totalModules: filtered ? 1 : 2,
          totalAssessments: filtered ? 1 : 2,
          totalSessions: filtered ? 2 : 3,
          average: filtered ? 15.5 : 14.5,
          duration: filtered ? 90 : 135,
          modules: filtered ? [_module()] : [_module(), _algebra()],
          evolution: filtered
              ? [_firstAssessment()]
              : [_firstAssessment(), _secondAssessment()],
        ),
      ),
      200,
    );
  }
  if (request.url.path == '/statistics/modules') {
    return http.Response(jsonEncode([_module(), _algebra()]), 200);
  }
  if (request.url.path == '/statistics/modules/1') {
    return http.Response(jsonEncode(_module()), 200);
  }
  return http.Response('Not found', 404);
}

http.Response _singleGradeResponse(http.Request request) {
  if (request.url.path == '/statistics/') {
    return http.Response(
      jsonEncode(
        _statistics(
          totalModules: 1,
          totalAssessments: 1,
          totalSessions: 0,
          average: 16,
          duration: 0,
          modules: [_module(average: 16, sessionCount: 0, duration: 0)],
          evolution: [_firstAssessment(score: 16)],
        ),
      ),
      200,
    );
  }
  if (request.url.path == '/statistics/modules') {
    return http.Response(
      jsonEncode([_module(average: 16, sessionCount: 0, duration: 0)]),
      200,
    );
  }
  return http.Response('Not found', 404);
}

http.Response _singleSessionResponse(http.Request request) {
  final module = _module(
    average: null,
    assessmentCount: 0,
    sessionCount: 1,
    duration: 30,
  );
  if (request.url.path == '/statistics/') {
    return http.Response(
      jsonEncode(
        _statistics(
          totalModules: 1,
          totalAssessments: 0,
          totalSessions: 1,
          average: null,
          duration: 30,
          modules: [module],
          evolution: [],
        ),
      ),
      200,
    );
  }
  if (request.url.path == '/statistics/modules') {
    return http.Response(jsonEncode([module]), 200);
  }
  return http.Response('Not found', 404);
}

http.Response _emptyResponse(http.Request request) {
  return http.Response(
    jsonEncode(
      request.url.path == '/statistics/'
          ? _statistics(
              totalModules: 0,
              totalAssessments: 0,
              totalSessions: 0,
              average: null,
              duration: 0,
              modules: [],
              evolution: [],
            )
          : [],
    ),
    200,
  );
}

Map<String, dynamic> _statistics({
  required int totalModules,
  required int totalAssessments,
  required int totalSessions,
  required double? average,
  required int duration,
  required List<Map<String, dynamic>> modules,
  required List<Map<String, dynamic>> evolution,
}) {
  return {
    'total_modules': totalModules,
    'total_assessments': totalAssessments,
    'total_study_sessions': totalSessions,
    'overall_average': average,
    'total_study_duration': duration,
    'study_hours': duration ~/ 60,
    'study_minutes': duration % 60,
    'modules': modules,
    'evolution': evolution,
  };
}

Map<String, dynamic> _module({
  double? average = 15.5,
  int assessmentCount = 1,
  int sessionCount = 2,
  int duration = 90,
}) {
  return {
    'id': 1,
    'name': 'Deep Learning',
    'code': 'IA-405',
    'coefficient': 3,
    'assessment_count': assessmentCount,
    'study_session_count': sessionCount,
    'average': average,
    'evolution': null,
    'total_study_duration': duration,
    'best_score': average,
    'lowest_score': average,
  };
}

Map<String, dynamic> _algebra() {
  return {
    'id': 2,
    'name': 'Algèbre',
    'code': 'MAT-101',
    'coefficient': 2,
    'assessment_count': 1,
    'study_session_count': 1,
    'average': null,
    'evolution': null,
    'total_study_duration': 45,
    'best_score': null,
    'lowest_score': null,
  };
}

Map<String, dynamic> _firstAssessment({double score = 13.5}) {
  return {
    'id': 8,
    'title': 'Contrôle continu',
    'assessment_date': '2026-12-01',
    'score': score,
    'module_id': 1,
    'module_name': 'Deep Learning',
    'study_duration': 600,
  };
}

Map<String, dynamic> _secondAssessment() {
  return {
    'id': 9,
    'title': 'Examen final',
    'assessment_date': '2026-12-07',
    'score': 15.5,
    'module_id': 1,
    'module_name': 'Deep Learning',
    'study_duration': 400,
  };
}
