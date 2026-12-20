// Parcours fonctionnel complet sur émulateur Android, contre l'API réelle.
//
// Prérequis : backend FastAPI joignable depuis l'émulateur.
//   flutter test integration_test/android_full_flow_test.dart \
//     -d emulator-5554 --dart-define=API_BASE_URL=http://10.0.2.2:8001
//
// Les étapes suivent le scénario de validation : inscription, connexion,
// profil, modules, évaluations, séances, tableau de bord, recommandations,
// statistiques, modification, suppression, déconnexion/reconnexion,
// isolation entre comptes et préférences persistées.
import 'package:ai_learning_dashboard/main.dart' as app;
import 'package:ai_learning_dashboard/models/api/module_model.dart';
import 'package:ai_learning_dashboard/screens/login_screen.dart';
import 'package:ai_learning_dashboard/screens/module_details_screen.dart';
import 'package:ai_learning_dashboard/screens/register_screen.dart';
import 'package:ai_learning_dashboard/services/token_storage.dart';
import 'package:ai_learning_dashboard/widgets/module_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

const _password = 'MotDePasse123!';
const _captureDemo = bool.fromEnvironment('CAPTURE_DEMO');

Future<void> _capture(WidgetTester tester, String name) async {
  if (_captureDemo) {
    await tester.pumpAndSettle();
    await IntegrationTestWidgetsFlutterBinding.instance.takeScreenshot(name);
  }
}

Future<void> _waitFor(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = const Duration(seconds: 30),
}) async {
  final deadline = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(deadline)) {
    await tester.pump(const Duration(milliseconds: 120));
    if (finder.evaluate().isNotEmpty) return;
  }
  throw TestFailure('Élément introuvable après $timeout : $finder');
}

Future<void> _waitForGone(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = const Duration(seconds: 30),
}) async {
  final deadline = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(deadline)) {
    await tester.pump(const Duration(milliseconds: 120));
    if (finder.evaluate().isEmpty) return;
  }
  throw TestFailure('Élément toujours présent après $timeout : $finder');
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await _waitFor(tester, finder);
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  final target = finder.hitTestable();
  await _waitFor(tester, target);
  await tester.tap(target);
  await tester.pump(const Duration(milliseconds: 250));
}

Finder _field(String label) =>
    find.ancestor(of: find.text(label), matching: find.byType(TextFormField));

Finder _navLabel(String label) =>
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label));

Future<void> _openTab(WidgetTester tester, String label) async {
  await _tap(tester, _navLabel(label));
  await tester.pump(const Duration(milliseconds: 500));
}

Future<void> _openAlgorithmique(WidgetTester tester) async {
  await _openTab(tester, 'Modules');
  final card = find.widgetWithText(ModuleCard, 'Algorithmique');
  await _tap(
    tester,
    find.descendant(of: card, matching: find.text('Consulter les détails')),
  );
  await _tap(tester, find.text('Voir le détail du module'));
  await _waitFor(tester, find.text('Moyenne du module'));
}

Future<void> _scrollToAssessment(WidgetTester tester, String title) async {
  await tester.pumpAndSettle();
  final scrollable = find
      .descendant(
        of: find.byType(ModuleDetailsScreen),
        matching: find.byType(Scrollable),
      )
      .first;
  final position = tester.state<ScrollableState>(scrollable).position;
  position.jumpTo(position.maxScrollExtent);
  await _waitFor(tester, find.text(title));
}

Finder _tileMenu(String title) => find.descendant(
  of: find
      .ancestor(of: find.text(title), matching: find.byType(Container))
      .first,
  matching: find.byTooltip("Actions sur l'évaluation"),
);

Future<void> _register(
  WidgetTester tester, {
  required String name,
  required String email,
}) async {
  await _tap(tester, find.text('Créer un compte'));
  await _waitFor(tester, find.text('Nom complet'));
  await tester.pumpAndSettle();
  final fields = find.descendant(
    of: find.byType(RegisterScreen),
    matching: find.byType(TextFormField),
  );
  await tester.enterText(fields.at(0), name);
  await tester.enterText(fields.at(1), email);
  await tester.enterText(fields.at(2), _password);
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();
  await _tap(tester, find.text('S’inscrire'));
  await _waitFor(tester, find.widgetWithText(FilledButton, 'Se connecter'));
}

Future<void> _login(WidgetTester tester, {required String email}) async {
  final submit = find.widgetWithText(FilledButton, 'Se connecter');
  await _waitFor(tester, submit);
  await tester.pumpAndSettle();
  final fields = find.descendant(
    of: find.byType(LoginScreen),
    matching: find.byType(TextFormField),
  );
  await tester.enterText(fields.at(0), email);
  await tester.enterText(fields.at(1), _password);
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();
  await _tap(tester, submit);
  await _waitFor(tester, find.byType(NavigationBar));
}

Future<void> _pumpUntilDashboardReady(WidgetTester tester) async {
  await _waitFor(tester, find.text('Ajouter une évaluation'));
}

Future<void> _logout(WidgetTester tester, String tooltip) async {
  await _openTab(tester, tooltip == 'Log out' ? 'Profile' : 'Profil');
  await _tap(tester, find.byTooltip(tooltip));
  await _waitFor(tester, find.widgetWithText(FilledButton, 'Se connecter'));
}

Future<void> _createModule(
  WidgetTester tester, {
  required String name,
  required String code,
  required String coefficient,
}) async {
  await _tap(tester, find.text('Ajouter un module').first);
  await _waitFor(tester, find.text('Nom du module'));
  final fields = find.byType(TextFormField);
  await tester.enterText(fields.at(0), name);
  await tester.enterText(fields.at(1), code);
  await tester.enterText(fields.at(2), coefficient);
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();
  await _tap(tester, find.text('Enregistrer'));
  await _waitFor(tester, find.text(name));
}

Future<void> _addAssessment(
  WidgetTester tester, {
  required String title,
  required String moduleCode,
  required String score,
  required String minutes,
  required int daysAgo,
}) async {
  await _tap(
    tester,
    find.widgetWithText(FloatingActionButton, 'Ajouter une évaluation'),
  );
  await _waitFor(tester, find.text('Enregistrer la note'));
  if (title == 'Partiel') {
    await _capture(tester, '02-formulaire');
  }

  await tester.enterText(_field("Intitulé de l'évaluation"), title);
  await _tap(tester, find.byType(DropdownButtonFormField<ModuleModel>));
  await _tap(tester, find.textContaining(moduleCode).last);
  await tester.enterText(_field('Note (/ 20)'), score);
  await tester.enterText(_field("Durée d'étude (minutes)"), minutes);
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();

  await _tap(tester, find.text("Date de l'évaluation"));
  await _waitFor(tester, find.text('Valider'));
  final today = DateTime.now();
  final date = today.subtract(Duration(days: daysAgo));
  if (date.month != today.month) {
    final picker = tester.element(find.byType(DatePickerDialog));
    final previousMonth = MaterialLocalizations.of(picker).previousMonthTooltip;
    await _tap(tester, find.byTooltip(previousMonth));
  }
  await _tap(tester, find.text('${date.day}').hitTestable());
  await tester.pump(const Duration(milliseconds: 200));
  await _tap(tester, find.text('Valider'));

  await _tap(tester, find.text('Enregistrer la note'));
  await _waitForGone(tester, find.text('Enregistrer la note'));
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized().framePolicy =
      LiveTestWidgetsFlutterBindingFramePolicy.onlyPumps;

  testWidgets(
    'parcours complet Android : comptes, notes, séances, statistiques',
    (tester) async {
      final runId = DateTime.now().millisecondsSinceEpoch;
      final emailA = 'android.a.$runId@example.com';
      final emailB = 'android.b.$runId@example.com';

      tester.testTextInput.register();
      await SecureTokenStorage().deleteToken();
      app.main();
      await tester.pump();

      // 1. Inscription d'un nouvel utilisateur.
      await _waitFor(tester, find.text('Se connecter'));
      if (_captureDemo) {
        await IntegrationTestWidgetsFlutterBinding.instance
            .convertFlutterSurfaceToImage();
        await tester.pumpAndSettle();
      }
      await _register(tester, name: 'Étudiant Alpha', email: emailA);

      // 2. Connexion.
      await _login(tester, email: emailA);

      // 3. Vérification du profil (créé avec le compte).
      await _openTab(tester, 'Profil');
      await _waitFor(tester, find.text('Profil et paramètres'));
      await _waitFor(tester, find.text('Étudiant Alpha'));
      await _waitFor(tester, find.text(emailA));

      // Préférence de thème : sombre.
      await _tap(tester, find.text('Modifier'));
      await _waitFor(tester, find.text('Modifier les préférences'));
      await _tap(tester, find.byType(DropdownButtonFormField<String>).first);
      await _tap(tester, find.text('Sombre').last);
      await _tap(tester, find.text('Enregistrer'));
      await _waitForGone(tester, find.text('Modifier les préférences'));
      await _waitFor(tester, find.text('Sombre'));
      expect(
        Theme.of(tester.element(find.text('Préférences').first)).brightness,
        Brightness.dark,
      );

      // 4. Création de deux modules.
      await _openTab(tester, 'Modules');
      await _waitFor(tester, find.text('Ajouter un module'));
      await _createModule(
        tester,
        name: 'Algorithmique',
        code: 'ALGO-101',
        coefficient: '2',
      );
      await _createModule(
        tester,
        name: 'Base de donnees',
        code: 'BDD-202',
        coefficient: '1',
      );

      // 5-6. Deux évaluations par module, avec date et durée d'étude.
      await _capture(tester, "01-modules");
      await _openTab(tester, "Accueil");
      await _pumpUntilDashboardReady(tester);
      await _addAssessment(
        tester,
        title: 'Partiel',
        moduleCode: 'ALGO-101',
        score: '14',
        minutes: '90',
        daysAgo: 4,
      );
      await _addAssessment(
        tester,
        title: 'TP1',
        moduleCode: 'ALGO-101',
        score: '10',
        minutes: '30',
        daysAgo: 1,
      );
      await _addAssessment(
        tester,
        title: 'Examen',
        moduleCode: 'BDD-202',
        score: '16',
        minutes: '60',
        daysAgo: 3,
      );
      await _addAssessment(
        tester,
        title: 'TP2',
        moduleCode: 'BDD-202',
        score: '8',
        minutes: '45',
        daysAgo: 2,
      );

      // 7. Les séances sont créées automatiquement (90 + 30 + 60 + 45 = 225).
      await _openTab(tester, 'Séances');
      await _waitFor(tester, find.text('Séances de révision'));
      await _waitFor(tester, find.text('4 séances'));
      await _waitFor(tester, find.text('225 min'));
      await _waitFor(tester, find.text('Révision — Partiel'));
      await _waitFor(tester, find.text('Révision — TP1'));
      await _waitFor(tester, find.text('Révision — Examen'));
      await _waitFor(tester, find.text('Révision — TP2'));

      // 8. Tableau de bord et moyenne pondérée : (12×2 + 12×1) / 3 = 12,0.
      await _openTab(tester, 'Accueil');
      await _waitFor(tester, find.text('225 minutes au total'));
      await _waitFor(tester, find.text('12,0'));

      // 9. Recommandations.
      await _openTab(tester, 'IA');
      await _waitFor(tester, find.text('Intelligence artificielle'));
      await _tap(tester, find.byTooltip('Recommandations'));
      await _waitFor(tester, find.text('Recommandations pédagogiques'));
      await _waitFor(
        tester,
        find.text(
          'Résultat illustratif · Conseil fondé sur des règles pédagogiques',
        ),
      );
      await _capture(tester, '03-recommandations');

      // 10. Statistiques.
      await _openTab(tester, 'Statistiques');
      await _waitFor(tester, find.text('Mes statistiques'));
      await _waitFor(tester, find.text('Progression des notes'));
      final week = find.widgetWithText(ChoiceChip, '7 jours');
      await _tap(tester, week);
      expect(tester.widget<ChoiceChip>(week).selected, isTrue);
      await _tap(tester, find.byType(DropdownButtonFormField<String?>));
      await _tap(tester, find.text('Algorithmique').hitTestable().last);
      await _waitFor(tester, find.text('Progression des notes'));

      // 11. Modification d'une note (Partiel 14 → 18) et recalcul :
      //     (14×2 + 12×1) / 3 = 13,3.
      await _openAlgorithmique(tester);
      await _scrollToAssessment(tester, 'Partiel');
      await _tap(tester, _tileMenu('Partiel'));
      await _tap(tester, find.text('Modifier'));
      await _waitFor(tester, find.text("Modifier l'évaluation"));
      await tester.enterText(_field('Note sur 20'), '18');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await _tap(tester, find.text('Enregistrer'));
      await _waitForGone(tester, find.text("Modifier l'évaluation"));
      Navigator.of(tester.element(find.text('Détails du module'))).pop();
      await tester.pump(const Duration(milliseconds: 500));

      await _openTab(tester, 'Accueil');
      await _waitFor(tester, find.text('13,3'));
      await _waitFor(tester, find.text('225 minutes au total'));

      // 12. Suppression d'une évaluation et synchronisation de la séance :
      //     (18×2 + 12×1) / 3 = 16,0 et 195 minutes restantes.
      await _openAlgorithmique(tester);
      await _scrollToAssessment(tester, 'TP1');
      await _tap(tester, _tileMenu('TP1'));
      await _tap(tester, find.text('Supprimer'));
      await _waitFor(tester, find.text('Supprimer cette évaluation ?'));
      await _tap(tester, find.widgetWithText(FilledButton, 'Supprimer'));
      await _waitForGone(tester, find.text('TP1'));
      Navigator.of(tester.element(find.text('Détails du module'))).pop();
      await tester.pump(const Duration(milliseconds: 500));

      await _openTab(tester, 'Accueil');
      await _waitFor(tester, find.text('16,0'));
      await _waitFor(tester, find.text('195 minutes au total'));

      await _openTab(tester, 'Séances');
      await _waitFor(tester, find.text('3 séances'));
      await _waitFor(tester, find.text('195 min'));
      await _waitForGone(tester, find.text('Révision — TP1'));

      // 13. Déconnexion et reconnexion : données et thème conservés.
      await _logout(tester, 'Déconnexion');
      await _login(tester, email: emailA);
      await _waitFor(tester, find.text('16,0'));
      await _openTab(tester, 'Profil');
      await _waitFor(tester, find.text('Profil et paramètres'));
      await _waitFor(tester, find.text('Sombre'));
      await _waitFor(tester, find.text('Français'));

      // Isolation : un second compte ne voit aucune donnée du premier.
      await _logout(tester, 'Déconnexion');
      await _register(tester, name: 'Étudiant Beta', email: emailB);
      await _login(tester, email: emailB);
      await _waitFor(tester, find.text('Aucun module ou résultat disponible'));
      await _openTab(tester, 'Modules');
      await _waitFor(tester, find.text('Aucun module enregistré'));
      await _openTab(tester, 'Séances');
      await _waitFor(tester, find.text('Aucune séance enregistrée'));
      await _openTab(tester, 'Statistiques');
      await _waitFor(tester, find.text('Aucune donnée statistique disponible'));

      // Préférences du second compte : thème sombre + langue anglaise,
      // puis vérification après reconnexion.
      await _openTab(tester, 'Profil');
      await _waitFor(tester, find.text('Étudiant Beta'));
      await _tap(tester, find.text('Modifier'));
      await _waitFor(tester, find.text('Modifier les préférences'));
      await _tap(tester, find.byType(DropdownButtonFormField<String>).first);
      await _tap(tester, find.text('Sombre').last);
      await _tap(tester, find.byType(DropdownButtonFormField<String>).last);
      await _tap(tester, find.text('English'));
      await _tap(tester, find.text('Enregistrer'));
      await _waitFor(tester, find.text('Profile & Settings'));
      await _waitFor(tester, find.text('Dark'));
      await _waitFor(tester, find.text('English'));

      await _logout(tester, 'Log out');
      await _login(tester, email: emailB);
      await _openTab(tester, 'Profile');
      await _waitFor(tester, find.text('Dark'));
      await _waitFor(tester, find.text('English'));
      await _logout(tester, 'Log out');
    },
    timeout: const Timeout(Duration(minutes: 15)),
  );
}
