// Vérifie l'affichage d'une erreur réseau réelle sur l'émulateur Android.
//
// Lancer avec une API injoignable :
//   flutter test integration_test/android_network_error_test.dart \
//     -d emulator-5554 --dart-define=API_BASE_URL=http://10.0.2.2:9
import 'package:ai_learning_dashboard/main.dart' as app;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

Future<void> _waitFor(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = const Duration(seconds: 25),
}) async {
  final deadline = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(deadline)) {
    await tester.pump(const Duration(milliseconds: 150));
    if (finder.evaluate().isNotEmpty) return;
  }
  throw TestFailure('Élément introuvable après $timeout : $finder');
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('la connexion affiche une erreur réseau explicite', (tester) async {
    app.main();
    await tester.pump();

    await _waitFor(tester, find.text('Se connecter'));

    final fields = find.byType(TextFormField);
    expect(fields, findsNWidgets(2));
    await tester.enterText(fields.at(0), 'reseau@example.com');
    await tester.enterText(fields.at(1), 'MotDePasse123!');
    await tester.pump();

    await tester.tap(find.text('Se connecter'));
    await tester.pump();

    await _waitFor(
      tester,
      find.textContaining('Impossible de se connecter'),
    );
    expect(find.textContaining('Impossible de se connecter'), findsWidgets);
  });
}
