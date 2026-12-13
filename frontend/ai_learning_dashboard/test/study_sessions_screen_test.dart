import 'package:ai_learning_dashboard/l10n/app_localizations.dart';
import 'package:ai_learning_dashboard/controllers/study_sessions_controller.dart';
import 'package:ai_learning_dashboard/screens/study_sessions_screen.dart';
import 'package:ai_learning_dashboard/services/modules_repository.dart';
import 'package:ai_learning_dashboard/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/modules_test_fixtures.dart';
import 'support/study_sessions_test_fixtures.dart';

void main() {
  test('deleted module clears the session filter on return', () async {
    final modules = MemoryModulesRepository(modules: [testModule()]);
    final controller = StudySessionsController(
      repository: MemoryStudySessionsRepository(),
      modulesRepository: modules,
    );
    addTearDown(controller.dispose);
    await controller.load();
    await controller.setModuleFilter('1');
    await modules.deleteModule('1');
    await controller.load();
    expect(controller.selectedModuleId, isNull);
  });

  testWidgets('keeps the period filter usable at 360px and larger text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 820);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    final repository = MemoryStudySessionsRepository(
      sessions: [testStudySession()],
    );
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();
    expect(find.text('Historique des séances'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.date_range_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.text('7 derniers jours'));
    await tester.pumpAndSettle();
    expect(find.text('7 derniers jours'), findsOneWidget);
    expect(tester.takeException(), isNull);
    expect(repository.fetchCount, 1);
  });

  testWidgets('Shows zero sessions and zero minutes for an empty response', (
    WidgetTester tester,
  ) async {
    final repository = MemoryStudySessionsRepository();
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    expect(find.text('0 séances'), findsOneWidget);
    expect(find.text('0 min'), findsOneWidget);
    expect(find.text('Aucune séance enregistrée'), findsOneWidget);
    expect(find.text('Ajouter une séance'), findsWidgets);
    expect(repository.fetchCount, 1);
  });

  testWidgets('Loads sessions, filters by module and totals real durations', (
    WidgetTester tester,
  ) async {
    final repository = MemoryStudySessionsRepository(
      sessions: [
        testStudySession(title: 'Réseaux', durationMinutes: 45),
        testStudySession(
          id: 2,
          moduleId: 2,
          title: 'Bases de données',
          durationMinutes: 30,
        ),
      ],
    );
    final modulesRepository = MemoryModulesRepository(
      modules: [
        testModule(),
        testModule(id: '2', name: 'Bases de données', code: 'INFO-220'),
      ],
    );
    await tester.pumpWidget(_app(repository, modulesRepository));
    await tester.pumpAndSettle();

    expect(find.text('2 séances'), findsOneWidget);
    expect(find.text('75 min'), findsOneWidget);
    expect(find.text('Réseaux'), findsOneWidget);
    expect(find.text('Bases de données'), findsWidgets);

    await tester.tap(find.byType(DropdownButton<String?>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bases de données').last);
    await tester.pumpAndSettle();

    expect(repository.lastModuleId, 2);
    expect(find.text('1 séance'), findsOneWidget);
    expect(find.text('30 min'), findsNWidgets(2));
    expect(find.text('Réseaux'), findsNothing);
    expect(find.text('Bases de données'), findsWidgets);
  });

  testWidgets('Creates, edits and deletes sessions then refreshes the list', (
    WidgetTester tester,
  ) async {
    final repository = MemoryStudySessionsRepository();
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).at(0),
      'Lecture sur Flutter',
    );
    await tester.enterText(find.byType(TextFormField).at(1), '50');
    await tester.tap(find.widgetWithText(FilledButton, 'Ajouter'));
    await tester.pumpAndSettle();

    expect(find.text('Lecture sur Flutter'), findsOneWidget);
    expect(find.text('1 séance'), findsOneWidget);
    expect(find.text('50 min'), findsNWidgets(2));
    expect(repository.fetchCount, 2);

    await tester.tap(find.byTooltip('Modifier Lecture sur Flutter'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'Flutter avancé');
    await tester.enterText(find.byType(TextFormField).at(1), '65');
    await tester.tap(find.widgetWithText(FilledButton, 'Enregistrer'));
    await tester.pumpAndSettle();

    expect(find.text('Flutter avancé'), findsOneWidget);
    expect(find.text('65 min'), findsNWidgets(2));
    expect(repository.fetchCount, 3);

    await tester.tap(find.byTooltip('Supprimer Flutter avancé'));
    await tester.pumpAndSettle();
    expect(find.text('Supprimer cette séance ?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Supprimer'));
    await tester.pumpAndSettle();

    expect(find.text('Aucune séance enregistrée'), findsOneWidget);
    expect(find.text('0 min'), findsOneWidget);
    expect(repository.fetchCount, 4);
  });

  testWidgets('Shows an API error and a retry action', (
    WidgetTester tester,
  ) async {
    final repository = MemoryStudySessionsRepository(
      errorMessage: 'Serveur indisponible',
    );
    final controller = StudySessionsController(
      repository: repository,
      modulesRepository: MemoryModulesRepository(modules: [testModule()]),
    );
    await controller.load();
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('fr'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        theme: AppTheme.lightTheme,
        home: StudySessionsScreen(controller: controller),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Erreur de chargement'), findsOneWidget);
    expect(find.text('Serveur indisponible'), findsOneWidget);
    expect(find.text('Réessayer'), findsOneWidget);
  });
}

Widget _app(
  MemoryStudySessionsRepository repository, [
  ModulesRepository? modulesRepository,
]) {
  return MaterialApp(
    locale: const Locale('fr'),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    theme: AppTheme.lightTheme,
    home: StudySessionsScreen(
      repository: repository,
      modulesRepository:
          modulesRepository ?? MemoryModulesRepository(modules: [testModule()]),
    ),
  );
}
