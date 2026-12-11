import 'package:ai_learning_dashboard/l10n/app_localizations.dart';
import 'package:ai_learning_dashboard/controllers/settings_controller.dart';
import 'package:ai_learning_dashboard/screens/settings_screen.dart';
import 'package:ai_learning_dashboard/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/settings_test_fixtures.dart';

void main() {
  testWidgets('Displays only the profile and preferences returned by API', (
    WidgetTester tester,
  ) async {
    final repository = MemorySettingsRepository(
      profile: testStudentProfile(),
      preferences: testUserPreferences(),
    );
    await tester.pumpWidget(_app(repository));
    expect(find.text('Chargement du profil...'), findsOneWidget);
    await tester.pumpAndSettle();

    expect(find.text('Samira El Amrani'), findsOneWidget);
    expect(find.text('samira@example.com'), findsOneWidget);
    expect(find.text('STU-001'), findsOneWidget);
    expect(find.text('Informatique'), findsOneWidget);
    expect(find.text('Sombre'), findsOneWidget);
    expect(find.text('Désactivées'), findsOneWidget);
    expect(find.text('Anglais'), findsOneWidget);
  });

  testWidgets('Shows profile-absent state and creates only after submission', (
    WidgetTester tester,
  ) async {
    final repository = MemorySettingsRepository();
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    expect(find.text('Aucun profil étudiant'), findsOneWidget);
    expect(
      find.text('Les préférences ne sont pas disponibles sans profil chargé.'),
      findsOneWidget,
    );
    expect(repository.profileCreateCount, 0);

    await tester.tap(find.text('Créer le profil'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'Nadia Benali');
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'nadia@example.com',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Enregistrer'));
    await tester.pumpAndSettle();

    expect(repository.profileCreateCount, 1);
    expect(find.text('Nadia Benali'), findsOneWidget);
    expect(find.text('Aucune préférence configurée'), findsOneWidget);
    expect(repository.preferencesCreateCount, 0);
  });

  testWidgets('Updates the profile only after a successful API response', (
    WidgetTester tester,
  ) async {
    final repository = MemorySettingsRepository(profile: testStudentProfile());
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Modifier le profil'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).at(0),
      'Samira El Amrani Benali',
    );
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'samira.benali@example.com',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Enregistrer'));
    await tester.pumpAndSettle();

    expect(repository.profileUpdateCount, 1);
    expect(find.text('Samira El Amrani Benali'), findsOneWidget);
    expect(find.text('samira.benali@example.com'), findsOneWidget);
  });

  testWidgets('Validates required profile fields and email before sending', (
    WidgetTester tester,
  ) async {
    final repository = MemorySettingsRepository();
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Créer le profil'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(1), 'invalid-email');
    await tester.tap(find.widgetWithText(FilledButton, 'Enregistrer'));
    await tester.pumpAndSettle();

    expect(find.text('Ce champ est obligatoire.'), findsOneWidget);
    expect(find.text('Saisissez une adresse e-mail valide.'), findsOneWidget);
    expect(repository.profileCreateCount, 0);
  });

  testWidgets('Creates then updates preferences only after successful saves', (
    WidgetTester tester,
  ) async {
    final repository = MemorySettingsRepository(profile: testStudentProfile());
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    expect(find.text('Aucune préférence configurée'), findsOneWidget);
    final createButton = find.text('Configurer les préférences');
    await tester.ensureVisible(createButton);
    await tester.pumpAndSettle();
    await tester.tap(createButton);
    await tester.pumpAndSettle();
    await _selectDropdownOption(tester, index: 0, newValue: 'Sombre');
    await tester.tap(find.byType(SwitchListTile));
    await tester.tap(find.byType(DropdownButtonFormField<String>).at(1));
    await tester.pumpAndSettle();
    await tester.tap(find.text('العربية').last);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Enregistrer'));
    await tester.pumpAndSettle();

    expect(repository.preferencesCreateCount, 1);
    expect(repository.preferences!.profileId, 1);
    expect(repository.preferences!.theme, 'dark');
    expect(repository.preferences!.notificationsEnabled, isFalse);
    expect(repository.preferences!.language, 'ar');
    expect(find.text('Sombre'), findsOneWidget);
    expect(find.text('Désactivées'), findsOneWidget);
    expect(find.text('Arabe'), findsOneWidget);

    await tester.tap(find.text('Modifier'));
    await tester.pumpAndSettle();
    await _selectDropdownOption(tester, index: 0, newValue: 'Clair');
    await tester.tap(find.byType(SwitchListTile));
    await tester.tap(find.byType(DropdownButtonFormField<String>).at(1));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Français').last);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Enregistrer'));
    await tester.pumpAndSettle();

    expect(repository.preferencesUpdateCount, 1);
    expect(repository.preferences!.theme, 'light');
    expect(repository.preferences!.notificationsEnabled, isTrue);
    expect(repository.preferences!.language, 'fr');
    expect(find.text('Clair'), findsOneWidget);
    expect(find.text('Activées'), findsOneWidget);
    expect(find.text('Français'), findsOneWidget);
  });

  testWidgets('Does not show failed preference changes as saved', (
    WidgetTester tester,
  ) async {
    final repository = MemorySettingsRepository(
      profile: testStudentProfile(),
      preferencesSaveError: 'Erreur interne du serveur (HTTP 500).',
    );
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    final createButton = find.text('Configurer les préférences');
    await tester.ensureVisible(createButton);
    await tester.pumpAndSettle();
    await tester.tap(createButton);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButtonFormField<String>).at(0));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sombre').last);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Enregistrer'));
    await tester.pumpAndSettle();

    expect(find.text('Erreur interne du serveur (HTTP 500).'), findsOneWidget);
    expect(find.text('Aucune préférence configurée'), findsOneWidget);
    expect(repository.preferences, isNull);
    expect(repository.preferencesCreateCount, 1);
  });

  testWidgets('Displays profile load errors and retry action', (
    WidgetTester tester,
  ) async {
    final controller = SettingsController(
      repository: MemorySettingsRepository(
        profileLoadError: 'Serveur indisponible',
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('fr'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        theme: AppTheme.lightTheme,
        home: SettingsScreen(controller: controller),
      ),
    );
    await controller.load();
    await tester.pumpAndSettle();

    expect(find.text('Erreur de chargement'), findsOneWidget);
    expect(find.text('Serveur indisponible'), findsOneWidget);
    expect(find.text('Réessayer'), findsOneWidget);
  });
}

Future<void> _selectDropdownOption(
  WidgetTester tester, {
  required int index,
  required String newValue,
}) async {
  await tester.tap(find.byType(DropdownButtonFormField<String>).at(index));
  await tester.pumpAndSettle();
  await tester.tap(find.text(newValue).last);
  await tester.pumpAndSettle();
}

Widget _app(MemorySettingsRepository repository) {
  return MaterialApp(
    locale: const Locale('fr'),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    theme: AppTheme.lightTheme,
    home: SettingsScreen(repository: repository),
  );
}
