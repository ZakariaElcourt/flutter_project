import 'package:ai_learning_dashboard/l10n/app_localizations.dart';

import 'dart:convert';

import 'package:ai_learning_dashboard/core/network/api_client.dart';
import 'package:ai_learning_dashboard/models/module_details_models.dart';
import 'package:ai_learning_dashboard/screens/recommendations_screen.dart';
import 'package:ai_learning_dashboard/services/fast_api_recommendations_repository.dart';
import 'package:ai_learning_dashboard/services/module_details_repository.dart';
import 'package:ai_learning_dashboard/services/modules_repository.dart';
import 'package:ai_learning_dashboard/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  for (final language in ['en', 'ar']) {
    testWidgets('translates recommendation reasons in $language', (
      tester,
    ) async {
      final locale = Locale(language);
      final copy = await AppLocalizations.delegate.load(locale);
      final client = _client((request) async => _responseFor(request));
      addTearDown(client.close);
      await tester.pumpWidget(
        _app(client, _MemoryModuleDetailsRepository(), locale: locale),
      );
      await tester.pumpAndSettle();
      expect(
        find.text(switch (language) {
          'ar' => 'نتيجة توضيحية · نصيحة تستند إلى قواعد تربوية',
          _ => 'Illustrative result · Advice based on educational rules',
        }),
        findsOneWidget,
      );
      expect(find.text(copy.recommendationTitlePerformance), findsOneWidget);
      expect(find.textContaining('La moyenne réelle'), findsNothing);
      final reasonPrefix = copy
          .recommendationReasonBelowTwelve('NUMBER')
          .split('NUMBER')
          .first;
      expect(find.textContaining(reasonPrefix), findsOneWidget);
    });
  }
  testWidgets('affiche les champs explicatifs retournés par FastAPI', (
    WidgetTester tester,
  ) async {
    final client = _client((request) async => _responseFor(request));
    addTearDown(client.close);

    await tester.pumpWidget(_app(client, _MemoryModuleDetailsRepository()));
    await tester.pumpAndSettle();

    expect(find.text('Recommandations pédagogiques'), findsOneWidget);
    expect(
      find.text(
        'Résultat illustratif · Conseil fondé sur des règles pédagogiques',
      ),
      findsOneWidget,
    );
    expect(find.textContaining('Simulation locale'), findsNothing);
    expect(find.text('2 recommandation(s)'), findsOneWidget);
    expect(find.text('Élevée · 1'), findsOneWidget);
    expect(find.text('Info · 1'), findsOneWidget);
    expect(find.text('Renforcer les acquis'), findsOneWidget);
    expect(find.text('Priorité élevée'), findsOneWidget);
    expect(find.text('La moyenne réelle est de 8.50/20.'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Révisez les chapitres concernés.'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Révisez les chapitres concernés.'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Information'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Information'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Aucune évaluation enregistrée pour ce module.'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.text('Aucune évaluation enregistrée pour ce module.'),
      findsOneWidget,
    );
    expect(find.textContaining('Règle appliquée'), findsNothing);
    expect(find.textContaining('difficulté'), findsNothing);
  });

  testWidgets('le filtre utilise la route des recommandations par module', (
    WidgetTester tester,
  ) async {
    final requests = <http.Request>[];
    final client = _client((request) async {
      requests.add(request);
      return _responseFor(request);
    });
    addTearDown(client.close);

    await tester.pumpWidget(_app(client, _MemoryModuleDetailsRepository()));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(DropdownButtonFormField<String?>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Algorithmes Avancés').last);
    await tester.pumpAndSettle();

    expect(requests[0].url.path, '/recommendations/');
    expect(requests[1].url.path, '/modules/');
    expect(requests[2].url.path, '/recommendations/4');
  });

  testWidgets('le bouton ouvre les détails du module réel', (
    WidgetTester tester,
  ) async {
    final moduleDetailsRepository = _MemoryModuleDetailsRepository();
    var corrected = false;
    final client = _client(
      (request) async => _responseFor(request, empty: corrected),
    );
    addTearDown(client.close);

    await tester.pumpWidget(_app(client, moduleDetailsRepository));
    await tester.pumpAndSettle();

    final button = find.widgetWithText(FilledButton, 'Voir le module').first;
    await tester.drag(find.byType(ListView).first, const Offset(0, -320));
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pumpAndSettle();

    expect(moduleDetailsRepository.requestedModuleId, '4');
    expect(find.text('Détails du module'), findsOneWidget);
    expect(find.text('Algorithmes Avancés'), findsOneWidget);
    corrected = true;
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('0 recommandation(s)'), findsOneWidget);
    expect(find.text('Renforcer les acquis'), findsNothing);
  });

  testWidgets('un compte sans module indique comment démarrer', (tester) async {
    final client = _client(
      (request) async => request.url.path == '/modules/'
          ? http.Response('[]', 200)
          : _responseFor(request, empty: true),
    );
    addTearDown(client.close);
    await tester.pumpWidget(_app(client, _MemoryModuleDetailsRepository()));
    await tester.pumpAndSettle();
    expect(find.text('Aucun module enregistré'), findsWidgets);
    expect(find.text('Aucun conseil prioritaire'), findsNothing);
  });

  testWidgets('une réponse vide affiche les compteurs API et un état vide', (
    WidgetTester tester,
  ) async {
    final client = _client(
      (request) async => _responseFor(request, empty: true),
    );
    addTearDown(client.close);

    await tester.pumpWidget(_app(client, _MemoryModuleDetailsRepository()));
    await tester.pumpAndSettle();

    expect(find.text('0 recommandation(s)'), findsOneWidget);
    expect(find.textContaining('Résultat illustratif'), findsOneWidget);
    expect(find.text('Aucun conseil prioritaire'), findsOneWidget);
    expect(find.text('Renforcer les acquis'), findsNothing);
  });

  testWidgets('une erreur HTTP peut être retentée', (
    WidgetTester tester,
  ) async {
    var recommendationRequests = 0;
    final client = _client((request) async {
      if (request.url.path == '/recommendations/' &&
          recommendationRequests++ == 0) {
        return http.Response(
          jsonEncode({'detail': 'Service momentanément indisponible.'}),
          503,
        );
      }
      return _responseFor(request);
    });
    addTearDown(client.close);

    await tester.pumpWidget(_app(client, _MemoryModuleDetailsRepository()));
    await tester.pumpAndSettle();

    expect(
      find.text('Impossible de charger les recommandations'),
      findsOneWidget,
    );
    expect(
      find.textContaining('Service momentanément indisponible.'),
      findsOneWidget,
    );

    expect(find.textContaining('Résultat illustratif'), findsNothing);
    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Résultat illustratif'), findsOneWidget);

    expect(find.text('Renforcer les acquis'), findsOneWidget);
    expect(recommendationRequests, 2);
  });
}

Widget _app(
  ApiClient client,
  ModuleDetailsRepository moduleDetailsRepository, {
  Locale locale = const Locale('fr'),
}) {
  return MaterialApp(
    locale: locale,
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    theme: AppTheme.lightTheme,
    home: RecommendationsScreen(
      repository: FastApiRecommendationsRepository(client: client),
      modulesRepository: FastApiModulesRepository(client: client),
      moduleDetailsRepository: moduleDetailsRepository,
    ),
  );
}

ApiClient _client(Future<http.Response> Function(http.Request) handler) {
  return ApiClient(
    baseUrl: 'http://127.0.0.1:8000',
    client: MockClient(handler),
  );
}

http.Response _responseFor(http.Request request, {bool empty = false}) {
  if (request.url.path == '/modules/') {
    return http.Response(
      jsonEncode([
        {
          'id': 4,
          'name': 'Algorithmes Avancés',
          'code': 'INFO-402',
          'coefficient': 2.5,
          'description': null,
        },
        {
          'id': 7,
          'name': 'Algèbre',
          'code': 'MAT-101',
          'coefficient': 1,
          'description': null,
        },
      ]),
      200,
    );
  }

  if (request.url.path == '/recommendations/4') {
    return http.Response(
      jsonEncode(
        _result(
          recommendations: [_highRecommendation()],
          highCount: 1,
          infoCount: 0,
        ),
      ),
      200,
    );
  }

  if (request.url.path == '/recommendations/') {
    return http.Response(
      jsonEncode(
        empty
            ? _result(recommendations: [], highCount: 0, infoCount: 0)
            : _result(
                recommendations: [_highRecommendation(), _infoRecommendation()],
                highCount: 1,
              ),
      ),
      200,
    );
  }

  return http.Response('Not found', 404);
}

Map<String, dynamic> _result({
  required List<Map<String, dynamic>> recommendations,
  required int highCount,
  int infoCount = 1,
}) {
  return {
    'recommendations': recommendations,
    'summary': {
      'total_recommendations': recommendations.length,
      'high_priority_count': highCount,
      'medium_priority_count': 0,
      'low_priority_count': 0,
      'info_count': infoCount,
    },
  };
}

Map<String, dynamic> _highRecommendation() {
  return {
    'id': 4,
    'module_name': 'Algorithmes Avancés',
    'priority': 'HIGH',
    'category': 'PERFORMANCE',
    'title': 'Renforcer les acquis',
    'message': 'Révisez les chapitres concernés.',
    'reasons': ['La moyenne réelle est de 8.50/20.'],
    'reason_codes': ['BELOW_TWELVE'],
    'average': 8.5,
    'trend': -2,
    'generated_at': '2026-12-09T00:30:00Z',
  };
}

Map<String, dynamic> _infoRecommendation() {
  return {
    'id': 7,
    'module_name': 'Algèbre',
    'priority': 'INFO',
    'category': 'INSUFFICIENT_DATA',
    'title': 'Données insuffisantes',
    'message': 'Ajoutez une première évaluation pour ce module.',
    'reasons': ['Aucune évaluation enregistrée pour ce module.'],
    'average': null,
    'trend': null,
    'generated_at': '2026-12-09T00:30:00Z',
  };
}

class _MemoryModuleDetailsRepository implements ModuleDetailsRepository {
  String? requestedModuleId;

  @override
  Future<LearningModule> fetchModuleDetails(String moduleId) async {
    requestedModuleId = moduleId;
    return LearningModule(
      id: moduleId,
      name: 'Algorithmes Avancés',
      code: 'INFO-402',
      coefficient: 2.5,
    );
  }

  @override
  Future<ModuleAssessment> createAssessment(
    String moduleId,
    ModuleAssessmentInput input,
  ) {
    throw UnimplementedError();
  }

  @override
  Future<void> deleteAssessment(String moduleId, String assessmentId) {
    throw UnimplementedError();
  }

  @override
  Future<ModuleAssessment> updateAssessment(
    String moduleId,
    String assessmentId,
    ModuleAssessmentInput input,
  ) {
    throw UnimplementedError();
  }
}
