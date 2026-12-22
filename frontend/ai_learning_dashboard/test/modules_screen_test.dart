import 'package:ai_learning_dashboard/l10n/app_localizations.dart';

import 'dart:convert';

import 'package:ai_learning_dashboard/models/api/statistics_model.dart';
import 'package:ai_learning_dashboard/widgets/module_card.dart';
import 'package:ai_learning_dashboard/controllers/modules_controller.dart';
import 'package:ai_learning_dashboard/core/network/api_client.dart';
import 'package:ai_learning_dashboard/screens/modules_screen.dart';
import 'package:ai_learning_dashboard/services/modules_repository.dart';
import 'package:ai_learning_dashboard/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/modules_test_fixtures.dart';
import 'support/module_details_test_fixtures.dart';

void main() {
  testWidgets('dashboard warns only below twelve, including zero', (
    tester,
  ) async {
    for (final average in <double?>[null, 0, 9.99, 10, 11.99, 12, 12.01, 20]) {
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('fr'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: ModuleCard.statistics(
              module: ModuleStatisticsModel(
                id: 1,
                name: 'Dart',
                code: 'DA',
                coefficient: 1,
                assessmentCount: average == null ? 0 : 1,
                studySessionCount: 0,
                totalStudyDuration: 0,
                average: average,
              ),
            ),
          ),
        ),
      );
      if (average == 11.99) expect(find.text('11,99 / 20'), findsOneWidget);
      if (average == 12.01) expect(find.text('12,01 / 20'), findsOneWidget);
      expect(
        find.bySemanticsLabel(RegExp('Dart.*À retravailler')),
        average != null && average < 12 ? findsOneWidget : findsNothing,
      );
    }
  });

  testWidgets('returning from full details refreshes the module list', (
    tester,
  ) async {
    final repository = MemoryModulesRepository(modules: [testModule()]);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('fr'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        theme: AppTheme.lightTheme,
        home: ModulesScreen(
          repository: repository,
          moduleDetailsRepository: MemoryModuleDetailsRepository(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.visibility_outlined));
    await tester.pumpAndSettle();
    final fullDetails = find.text('Voir le détail du module');
    await tester.ensureVisible(fullDetails);
    await tester.pumpAndSettle();
    await tester.tap(fullDetails);
    await tester.pumpAndSettle();
    expect(find.byType(BackButton), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(repository.fetchCount, 2);
  });

  testWidgets('orders real modules by average at 360px with larger text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 820);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    final repository = MemoryModulesRepository(
      modules: [
        testModule(id: '1', name: 'Algorithmique').copyWith(average: 8),
        testModule(id: '2', name: 'Bases de données').copyWith(average: 18),
      ],
    );
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();
    expect(
      find.text('À retravailler · Moyenne inférieure à 12/20'),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey('module-sort')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.ancestor(
        of: find.text('Meilleure moyenne'),
        matching: find.byWidgetPredicate((w) => w is CheckedPopupMenuItem),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      tester.getTopLeft(find.text('Bases de données')).dy,
      lessThan(tester.getTopLeft(find.text('Algorithmique')).dy),
    );
    expect(repository.fetchCount, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('shows both cascade counts before confirmation', (tester) async {
    final module = testModule().copyWith(
      assessmentsCount: 3,
      studySessionsCount: 5,
      revisionCounts: const {"exams": 2, "decks": 4, "attempts": 7},
    );
    await tester.pumpWidget(_app(MemoryModulesRepository(modules: [module])));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.more_vert_rounded).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Supprimer'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining(
        '2 examen(s), 4 paquet(s) de fiches et 7 tentative(s)',
      ),
      findsOneWidget,
    );
    expect(
      find.text('Évaluations supprimées : 3. Séances supprimées : 5.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();
    expect(find.text(module.name), findsOneWidget);
  });
  testWidgets('Affiche les modules reçus de la réponse API simulée', (
    WidgetTester tester,
  ) async {
    final client = ApiClient(
      baseUrl: 'http://127.0.0.1:8000',
      client: MockClient((_) async {
        return http.Response(
          jsonEncode([
            {
              'id': 42,
              'name': 'Systèmes distribués',
              'code': 'INFO-420',
              'coefficient': 2.5,
              'description': 'Architecture et cohérence.',
              'created_at': '2026-03-01T10:00:00',
            },
          ]),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
    addTearDown(client.close);

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('fr'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        theme: AppTheme.lightTheme,
        home: ModulesScreen(
          repository: FastApiModulesRepository(client: client),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Systèmes distribués'), findsOneWidget);
    expect(find.text('INFO-420'), findsOneWidget);
    expect(find.text('Coeff. 2,5'), findsOneWidget);
    expect(find.text('Moyenne actuelle'), findsNothing);
    expect(find.text('0 évaluations'), findsNothing);
  });

  testWidgets('Filtre les modules affichés par recherche', (
    WidgetTester tester,
  ) async {
    final repository = MemoryModulesRepository(
      modules: [
        testModule(),
        testModule(
          id: '2',
          name: 'Algorithmes Avancés',
          code: 'INFO-402',
          coefficient: 2.5,
        ),
      ],
    );
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    expect(find.text('Deep Learning'), findsOneWidget);
    expect(find.text('Algorithmes Avancés'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Algorithmes');
    await tester.pumpAndSettle();

    expect(find.text('Algorithmes Avancés'), findsOneWidget);
    expect(find.text('Deep Learning'), findsNothing);
  });

  testWidgets('Ajoute, modifie et supprime un module via le repository', (
    WidgetTester tester,
  ) async {
    final repository = MemoryModulesRepository();
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    expect(find.text('Aucun module enregistré'), findsOneWidget);
    await tester.tap(
      find.widgetWithText(FilledButton, 'Ajouter un module').first,
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(0), 'Vision IA');
    await tester.enterText(find.byType(TextFormField).at(1), 'IA-450');
    await tester.enterText(find.byType(TextFormField).at(2), '3.5');
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();

    expect(find.text('Vision IA'), findsOneWidget);
    expect(find.text('IA-450'), findsOneWidget);
    expect(find.text('Coeff. 3,5'), findsOneWidget);
    expect(repository.fetchCount, 2);

    await tester.tap(find.byIcon(Icons.more_vert_rounded).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Modifier'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(0), 'Vision et IA');
    await tester.enterText(find.byType(TextFormField).at(1), 'IA-451');
    await tester.enterText(find.byType(TextFormField).at(2), '4');
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();

    expect(find.text('Vision et IA'), findsOneWidget);
    expect(find.text('IA-451'), findsOneWidget);
    expect(find.text('Coeff. 4,0'), findsOneWidget);
    expect(repository.fetchCount, 3);

    await tester.tap(find.byIcon(Icons.more_vert_rounded).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Supprimer'));
    await tester.pumpAndSettle();

    expect(find.text('Supprimer le module ?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Supprimer'));
    await tester.pumpAndSettle();

    expect(find.text('Aucun module enregistré'), findsOneWidget);
    expect(repository.fetchCount, 4);
  });

  testWidgets('Affiche chargement, liste vide et erreur avec reprise', (
    WidgetTester tester,
  ) async {
    final emptyRepository = MemoryModulesRepository();
    final emptyController = ModulesController(repository: emptyRepository);

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('fr'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        theme: AppTheme.lightTheme,
        home: ModulesScreen(controller: emptyController),
      ),
    );

    expect(find.text('Chargement des modules...'), findsOneWidget);
    await emptyController.loadModules();
    await tester.pumpAndSettle();
    expect(find.text('Aucun module enregistré'), findsOneWidget);

    final failingRepository = MemoryModulesRepository(
      errorMessage: 'Serveur indisponible',
    );
    final errorController = ModulesController(repository: failingRepository);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('fr'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        theme: AppTheme.lightTheme,
        home: ModulesScreen(
          key: const ValueKey('error-modules'),
          controller: errorController,
        ),
      ),
    );

    await errorController.loadModules();
    await tester.pumpAndSettle();

    expect(find.text('Erreur de chargement'), findsOneWidget);
    expect(find.text('Serveur indisponible'), findsOneWidget);
    expect(find.text('Réessayer'), findsOneWidget);
  });
}

Widget _app(ModulesRepository repository) {
  return MaterialApp(
    locale: const Locale('fr'),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    theme: AppTheme.lightTheme,
    home: ModulesScreen(repository: repository),
  );
}
