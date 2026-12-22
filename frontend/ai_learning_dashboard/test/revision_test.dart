import 'package:ai_learning_dashboard/services/focus_service.dart';
import 'package:ai_learning_dashboard/l10n/app_localizations.dart';

import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'package:ai_learning_dashboard/core/network/api_client.dart';
import 'package:ai_learning_dashboard/screens/revision_activity.dart';
import 'package:ai_learning_dashboard/screens/revision_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  for (final locale in ['en', 'ar']) {
    testWidgets('Focus timer in $locale', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          locale: Locale(locale),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const FocusSession(moduleId: 1, name: 'ML'),
        ),
      );
      await tester.pump();
      expect(
        find.text(locale == 'en' ? 'Pause' : 'إيقاف مؤقت'),
        findsOneWidget,
      );
      await tester.pumpWidget(const SizedBox());
    });
  }
  testWidgets('Agenda, planning, bibliothèque et coach', (tester) async {
    FlutterSecureStorage.setMockInitialValues({});
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    int saves = 0;
    bool stopped = false;
    messenger.setMockMethodCallHandler(FocusService.channel, (call) async {
      if (call.method == 'state' && !stopped) {
        return {
          'owner': '42',
          'module': 1,
          'end': 1000,
          'rest': false,
          'minutes': 40,
        };
      }
      if (call.method == 'stop') stopped = true;
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(FocusService.channel, null),
    );
    final api = ApiClient(
      client: MockClient((request) async {
        if (request.url.path == '/revision/focus') {
          saves++;
          expect(jsonDecode(request.body)['minutes'], 40);
          if (saves == 1) throw http.ClientException('offline');
          expect(jsonDecode(request.body)['end_ms'], 1000);
          return http.Response('{"recorded":true}', 200);
        }
        return http.Response(
          jsonEncode({
            'owner': 42,
            'modules': [
              {'id': 1, 'name': 'Calcul'},
            ],
            'semesters': [
              {
                'id': 2,
                'title': 'Semestre 2',
                'start': '2026-01-01',
                'end': '2026-06-30',
              },
            ],
            'exams': [
              {
                'id': 3,
                'title': 'Partiel',
                'day': '2026-05-11',
                'semester_id': 2,
                'module_id': 1,
              },
            ],
            'plan': [
              {
                'day': '2026-05-10',
                'deadline': '2026-05-11',
                'module_id': 1,
                'title': 'Partiel',
              },
            ],
            'current': 75,
            'previous': 25,
            'completed': 1,
            'attempts': 1,
            'accuracy': 50,
            'weakest': 1,
            'averages': {'1': 10},
            'decks': [],
            'history': [],
          }),
          200,
        );
      }),
    );
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('fr'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: RevisionScreen(client: api),
      ),
    );
    await tester.pumpAndSettle();
    expect(saves, 1);
    expect(stopped, isFalse);
    await tester.tap(find.byIcon(Icons.refresh).first);
    await tester.pumpAndSettle();
    expect(saves, 2);
    expect(stopped, isTrue);
    expect(find.text('Semestre 2'), findsOneWidget);
    await tester.tap(find.text('Partiel'));
    await tester.pumpAndSettle();
    expect(find.text('Enregistrer'), findsOneWidget);
    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();
    for (final item in {
      'Planning': 'Pomodoro libre',
      'Cours PDF': 'Importer un PDF',
      'Coach': '75 min',
    }.entries) {
      await tester.tap(find.text(item.key));
      await tester.pumpAndSettle();
      expect(find.text(item.value), findsOneWidget);
      if (item.key == 'Planning') {
        expect(find.text('Durée de concentration'), findsOneWidget);
        expect(find.text('Durée de pause'), findsOneWidget);
      }
    }
  });
  testWidgets('Retourner une carte sans dévoiler la réponse au départ', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        locale: Locale('fr'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: PracticeSession(
          deckId: 1,
          mode: 'cards',
          cards: [
            {'prompt': 'Une ____', 'answer': 'réponse', 'page': 1},
          ],
        ),
      ),
    );
    expect(find.text('réponse'), findsNothing);
    await tester.tap(find.text('Retourner la carte'));
    await tester.pump();
    expect(find.text('réponse'), findsOneWidget);
  });
  testWidgets('Pause et reprise du Pomodoro', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        locale: Locale('fr'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: FocusSession(moduleId: 1, name: 'Calcul'),
      ),
    );
    await tester.tap(find.text('Suspendre'));
    await tester.pump();
    expect(find.text('Reprendre'), findsOneWidget);
    await tester.tap(find.text('Reprendre'));
    await tester.pump();
    expect(find.text('Suspendre'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Arabic custom timer remains readable at double text size', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(2)),
          child: FocusSession(
            moduleId: 1,
            name: 'حساب',
            minutes: 40,
            pauseMinutes: 10,
          ),
        ),
      ),
    );
    expect(find.text('40:00'), findsOneWidget);
    expect(find.bySemanticsLabel('الوقت المتبقي'), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.text('40:00'))),
      TextDirection.rtl,
    );
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Review rating keeps original card index after reordering', (
    tester,
  ) async {
    final api = ApiClient(
      client: MockClient((request) async {
        expect(request.url.path, '/revision/decks/3/review');
        expect(jsonDecode(request.body)['index'], 7);
        expect(jsonDecode(request.body)['remembered'], false);
        return http.Response('{}', 200);
      }),
    );
    addTearDown(api.close);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('fr'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: PracticeSession(
          deckId: 3,
          client: api,
          mode: 'cards',
          cards: const [
            {'prompt': 'A', 'answer': 'B', 'page': 1, 'originalIndex': 7},
            {'prompt': 'C', 'answer': 'D', 'page': 2, 'originalIndex': 2},
          ],
        ),
      ),
    );
    await tester.tap(find.text('Retourner la carte'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('À revoir demain'));
    await tester.tap(find.text('À revoir demain'));
    await tester.pumpAndSettle();
    expect(find.text('C'), findsOneWidget);
    expect(find.text('D'), findsNothing);
  });
}
