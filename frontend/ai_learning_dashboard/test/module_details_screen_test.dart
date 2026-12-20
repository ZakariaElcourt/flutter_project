import 'package:ai_learning_dashboard/l10n/app_localizations.dart';
import 'package:ai_learning_dashboard/controllers/module_details_controller.dart';
import 'package:ai_learning_dashboard/models/module_details_models.dart';
import 'package:ai_learning_dashboard/screens/module_details_screen.dart';
import 'package:ai_learning_dashboard/services/module_details_repository.dart';
import 'package:ai_learning_dashboard/theme/app_theme.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('back during a module load ignores late completion', () async {
    final controller = ModuleDetailsController(
      repository: _MemoryModuleDetailsRepository(_module()),
      moduleId: '1',
    );
    final load = controller.loadModule();
    controller.dispose();
    await load;
  });

  testWidgets('Un module sans évaluation propose l’ajout d’une note', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final repository = _MemoryModuleDetailsRepository(_module());
    await tester.pumpWidget(_app(repository.module, repository));
    await tester.pumpAndSettle();

    expect(find.text('Aucune évaluation pour ce module'), findsOneWidget);
    expect(find.byType(LineChart), findsNothing);

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'Projet IA');
    await tester.enterText(find.byType(TextFormField).at(1), '16,5');
    expect(find.text("Durée d'étude (minutes)"), findsOneWidget);
    expect(find.text('0'), findsWidgets);
    await tester.enterText(find.byType(TextFormField).at(2), '25');
    final submitButton = find.widgetWithText(FilledButton, 'Ajouter');
    await tester.ensureVisible(submitButton);
    await tester.tap(submitButton);
    await tester.pumpAndSettle();

    expect(find.text('Projet IA'), findsOneWidget);
    expect(repository.module.assessments.single.studyDuration, 25);
    expect(repository.module.statistics.assessmentsCount, 1);
    expect(find.byType(LineChart), findsNothing);
    expect(find.text('Temps d’étude'), findsNothing);
    expect(find.textContaining('d’étude'), findsNothing);
  });

  testWidgets('Valide le titre et la note avant la création', (
    WidgetTester tester,
  ) async {
    final repository = _MemoryModuleDetailsRepository(_module());
    await tester.pumpWidget(_app(repository.module, repository));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(1), '21');
    await tester.enterText(find.byType(TextFormField).at(2), '-1');
    await tester.tap(find.widgetWithText(FilledButton, 'Ajouter'));
    await tester.pumpAndSettle();

    expect(find.text('Saisissez un intitulé.'), findsOneWidget);
    expect(find.text('Entier positif ou nul'), findsOneWidget);
    expect(
      find.text('La note doit être comprise entre 0 et 20.'),
      findsOneWidget,
    );
    expect(repository.module.assessments, isEmpty);
  });

  testWidgets('Recharge après modification et suppression d’une évaluation', (
    WidgetTester tester,
  ) async {
    final repository = _MemoryModuleDetailsRepository(
      _module(assessments: [_assessment('15', 12, DateTime(2026, 12, 1))]),
    );
    await tester.pumpWidget(_app(repository.module, repository));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.byTooltip("Actions sur l'évaluation"),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byTooltip("Actions sur l'évaluation"));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Modifier'));
    await tester.pumpAndSettle();

    final minutes = find.byType(TextFormField).at(2);
    expect(tester.widget<TextFormField>(minutes).controller!.text, '25');
    await tester.enterText(minutes, '40');
    await tester.tap(find.widgetWithText(FilledButton, 'Enregistrer'));
    await tester.pumpAndSettle();
    expect(repository.module.assessments.single.studyDuration, 40);
    await tester.ensureVisible(find.byTooltip("Actions sur l'évaluation"));
    await tester.tap(find.byTooltip("Actions sur l'évaluation"));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Modifier'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextFormField>(minutes).controller!.text, '40');
    await tester.enterText(find.byType(TextFormField).at(1), '18');
    await tester.tap(find.widgetWithText(FilledButton, 'Enregistrer'));
    await tester.pumpAndSettle();

    expect(repository.module.assessments.single.score, 18);
    expect(repository.module.assessments.single.studyDuration, 40);
    expect(repository.fetchCount, 2);

    await tester.scrollUntilVisible(
      find.byTooltip("Actions sur l'évaluation"),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byTooltip("Actions sur l'évaluation"));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Supprimer'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Supprimer'));
    await tester.pumpAndSettle();

    expect(find.text('Aucune évaluation pour ce module'), findsOneWidget);
    expect(repository.fetchCount, 3);
  });

  testWidgets('Affiche une erreur de chargement et permet de réessayer', (
    WidgetTester tester,
  ) async {
    final repository = _MemoryModuleDetailsRepository(
      _module(),
      failedFetches: 1,
    );
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('fr'),
        theme: AppTheme.lightTheme,
        home: ModuleDetailsScreen(moduleId: 'module-1', repository: repository),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Impossible de charger le module'), findsOneWidget);
    expect(find.text('Serveur temporairement indisponible'), findsOneWidget);
    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();

    expect(find.text('Intelligence artificielle'), findsOneWidget);
  });

  testWidgets('Une évaluation affiche la note sans courbe de tendance', (
    WidgetTester tester,
  ) async {
    final repository = _MemoryModuleDetailsRepository(
      _module(assessments: [_assessment('first', 12, DateTime(2026, 12, 1))]),
    );
    await tester.pumpWidget(_app(repository.module, repository));
    await tester.pumpAndSettle();

    expect(find.text('12,0 / 20'), findsWidgets);
    expect(find.textContaining('pas encore de tendance'), findsNothing);
    final hint = find.textContaining('voir une tendance');
    await tester.scrollUntilVisible(
      hint,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(hint, findsOneWidget);
    expect(find.byType(LineChart), findsNothing);
  });

  testWidgets('Plusieurs évaluations affichent la courbe chronologique', (
    WidgetTester tester,
  ) async {
    final repository = _MemoryModuleDetailsRepository(
      _module(
        assessments: [
          _assessment('later', 14, DateTime(2026, 12, 8)),
          _assessment('earlier', 10, DateTime(2026, 12, 1)),
        ],
      ),
    );
    await tester.pumpWidget(_app(repository.module, repository));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.byType(LineChart),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.byType(LineChart), findsOneWidget);
    expect(repository.module.chronologicalAssessments.map((item) => item.id), [
      'earlier',
      'later',
    ]);
    expect(repository.module.statistics.average, 12);
    expect(repository.module.statistics.lastScore, 14);
  });
}

Widget _app(LearningModule module, ModuleDetailsRepository repository) {
  return MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    locale: const Locale('fr'),
    theme: AppTheme.lightTheme,
    home: ModuleDetailsScreen(module: module, repository: repository),
  );
}

LearningModule _module({List<ModuleAssessment> assessments = const []}) {
  return LearningModule(
    id: 'module-1',
    name: 'Intelligence artificielle',
    code: 'IA-001',
    coefficient: 3,
    assessments: assessments,
  );
}

ModuleAssessment _assessment(String id, double score, DateTime date) {
  return ModuleAssessment(
    id: id,
    title: 'Évaluation $id',
    studyDuration: 25,
    score: score,
    date: date,
  );
}

class _MemoryModuleDetailsRepository implements ModuleDetailsRepository {
  _MemoryModuleDetailsRepository(this.module, {this.failedFetches = 0});

  LearningModule module;
  final int failedFetches;
  int fetchCount = 0;

  @override
  Future<LearningModule> fetchModuleDetails(String moduleId) async {
    fetchCount++;
    if (fetchCount <= failedFetches) {
      throw const ModuleDetailsRepositoryException(
        'Serveur temporairement indisponible',
      );
    }
    return module.copyWith(id: moduleId);
  }

  @override
  Future<ModuleAssessment> createAssessment(
    String moduleId,
    ModuleAssessmentInput input,
  ) async {
    final assessment = ModuleAssessment(
      studyDuration: input.studyDuration ?? 0,
      id: 'created',
      title: input.title,
      score: input.score,
      date: input.date,
      notes: input.notes,
    );
    module = module.copyWith(
      id: moduleId,
      assessments: [...module.assessments, assessment],
    );
    return assessment;
  }

  @override
  Future<void> deleteAssessment(String moduleId, String assessmentId) async {
    module = module.copyWith(
      id: moduleId,
      assessments: module.assessments
          .where((item) => item.id != assessmentId)
          .toList(),
    );
  }

  @override
  Future<ModuleAssessment> updateAssessment(
    String moduleId,
    String assessmentId,
    ModuleAssessmentInput input,
  ) async {
    final updated = ModuleAssessment(
      studyDuration:
          input.studyDuration ??
          module.assessments
              .firstWhere((a) => a.id == assessmentId)
              .studyDuration,
      id: assessmentId,
      title: input.title,
      score: input.score,
      date: input.date,
      notes: input.notes,
    );
    module = module.copyWith(
      id: moduleId,
      assessments: [
        for (final item in module.assessments)
          if (item.id == assessmentId) updated else item,
      ],
    );
    return updated;
  }
}
