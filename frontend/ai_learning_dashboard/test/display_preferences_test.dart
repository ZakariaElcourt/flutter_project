import 'package:ai_learning_dashboard/controllers/app_preferences_controller.dart';
import 'package:ai_learning_dashboard/models/api/user_preferences_model.dart';

import 'package:ai_learning_dashboard/services/settings_repository.dart';
import 'package:ai_learning_dashboard/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

class _EmptyRepository implements SettingsRepository {
  @override
  Future<UserPreferencesModel?> fetchPreferences() async => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('display choices persist locally and isolate accounts', () async {
    FlutterSecureStorage.setMockInitialValues({});
    final first = AppPreferencesController(repository: _EmptyRepository());
    addTearDown(first.dispose);
    await first.loadForAuthenticatedUser(userId: 10);
    expect(await first.setAccent(AccentChoice.teal), isTrue);
    expect(await first.setFontSize(AppFontSize.extraLarge), isTrue);
    expect(await first.setHighContrast(true), isTrue);
    first.reset();
    expect(first.accent, AccentChoice.blue);
    expect(first.fontSize, AppFontSize.system);
    expect(first.highContrast, isFalse);

    final restored = AppPreferencesController(repository: _EmptyRepository());
    addTearDown(restored.dispose);
    await restored.loadForAuthenticatedUser(userId: 11);
    expect(restored.accent, AccentChoice.blue);
    expect(restored.highContrast, isFalse);
    await restored.loadForAuthenticatedUser(userId: 10);
    expect(restored.accent, AccentChoice.teal);
    expect(restored.fontSize, AppFontSize.extraLarge);
    expect(restored.highContrast, isTrue);
  });

  test('high contrast primary and on-primary meet 7:1 in both themes', () {
    double ratio(Color a, Color b) {
      final x = a.computeLuminance();
      final y = b.computeLuminance();
      return x > y ? (x + 0.05) / (y + 0.05) : (y + 0.05) / (x + 0.05);
    }

    final defaultPrimary = AppTheme.lightTheme.colorScheme.primary;
    for (final accent in AccentChoice.values) {
      for (final theme in [
        AppTheme.light(accent: accent, highContrast: true),
        AppTheme.dark(accent: accent, highContrast: true),
      ]) {
        final scheme = theme.colorScheme;
        expect(
          ratio(scheme.primary, scheme.onPrimary),
          greaterThanOrEqualTo(7),
        );
        final semantic = theme.extension<AppSemanticColors>()!;
        expect(
          ratio(semantic.textMuted, semantic.surface),
          greaterThanOrEqualTo(7),
        );
        expect(semantic.blue, scheme.primary);
      }
    }
    expect(
      AppTheme.light(accent: AccentChoice.violet).colorScheme.primary,
      isNot(defaultPrimary),
    );
  });

  testWidgets('enlarged text compounds the platform setting', (tester) async {
    final controller = AppPreferencesController(repository: _EmptyRepository());
    addTearDown(controller.dispose);
    await controller.setFontSize(AppFontSize.large);
    var reportedScale = 0.0;
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(1.2)),
        child: Builder(
          builder: (context) => controller.wrapTextScale(
            context,
            Builder(
              builder: (context) {
                reportedScale = MediaQuery.textScalerOf(context).scale(20);
                return const SizedBox();
              },
            ),
          ),
        ),
      ),
    );
    expect(reportedScale, closeTo(27.6, 0.01));
  });
}
