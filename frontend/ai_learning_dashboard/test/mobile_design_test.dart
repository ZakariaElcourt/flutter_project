import 'package:ai_learning_dashboard/core/network/api_client.dart';
import 'package:ai_learning_dashboard/l10n/app_localizations.dart';
import 'package:ai_learning_dashboard/screens/ai_home.dart';
import 'package:ai_learning_dashboard/screens/assistant_chat_sheet.dart';
import 'package:ai_learning_dashboard/screens/dashboard_screen.dart';
import 'package:ai_learning_dashboard/screens/modules_screen.dart';
import 'package:ai_learning_dashboard/services/chat_repository.dart';
import 'package:ai_learning_dashboard/theme/app_theme.dart';
import 'package:ai_learning_dashboard/widgets/app_bottom_nav.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/dashboard_test_fixtures.dart';
import 'support/modules_test_fixtures.dart';

void main() {
  for (final (size, locale, dark, contrast, scale) in [
    (const Size(320, 690), 'fr', false, false, 1.0),
    (const Size(360, 780), 'ar', true, true, 1.3),
    (const Size(390, 844), 'en', false, true, 1.2),
    (const Size(430, 900), 'fr', true, false, 1.0),
    (const Size(740, 360), 'ar', false, false, 1.0),
  ]) {
    testWidgets('mobile layout $size $locale dark=$dark contrast=$contrast', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final repo = MemoryModulesRepository(
        modules: [
          testModule(
            name: 'Mathématiques appliquées et apprentissage automatique',
          ).copyWith(average: 8),
          testModule(id: '2', name: 'علوم البيانات').copyWith(average: 18),
        ],
      );
      Future<void> show(Widget screen, int index) async {
        await tester.pumpWidget(
          MaterialApp(
            locale: Locale(locale),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            theme: dark
                ? AppTheme.dark(highContrast: contrast)
                : AppTheme.light(highContrast: contrast),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: TextScaler.linear(scale),
                highContrast: contrast,
                disableAnimations: true,
              ),
              child: child!,
            ),
            home: Scaffold(
              body: screen,
              bottomNavigationBar: AppBottomNav(
                currentIndex: index,
                onDestinationSelected: (_) {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(
          Directionality.of(tester.element(find.byType(AppBottomNav))),
          locale == 'ar' ? TextDirection.rtl : TextDirection.ltr,
        );
      }

      await show(
        DashboardScreen(
          repository: TestDashboardRepository(),
          studentName: 'Alex',
          showBottomNavigationBar: false,
          onNavIndexChanged: (_) {},
        ),
        0,
      );
      expect(find.text('15,4'), findsOneWidget);
      await show(
        ModulesScreen(repository: repo, showBottomNavigationBar: false),
        1,
      );
      expect(find.byKey(const ValueKey('module-sort')), findsOneWidget);
      await show(
        AiHome(onChat: ([_]) {}, onInsights: () {}, onRecommendations: () {}),
        4,
      );
      expect(find.byIcon(Icons.chat_bubble_outline_rounded), findsOneWidget);
    });
  }
  testWidgets('Arabic assistant keeps composer reachable with keyboard', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    tester.view.viewInsets = const FakeViewPadding(bottom: 275);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetViewInsets);
    final client = ApiClient(
      client: MockClient((_) async => http.Response('[]', 200)),
    )..setAuthToken('synthetic');
    addTearDown(client.close);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: AppTheme.darkTheme,
        home: Scaffold(
          resizeToAvoidBottomInset: false,
          body: AssistantChatSheet(
            repository: ChatRepository(client),
            onConversationChanged: (_) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('كيف يمكنني مساعدتك؟'), findsOneWidget);
    final input = find.byKey(const ValueKey('assistant-chat-composer'));
    expect(input.hitTestable(), findsOneWidget);
    await tester.enterText(input, 'ما معدلي العام؟');
    expect(tester.takeException(), isNull);
  });
}
