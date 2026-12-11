import 'dart:convert';

import 'package:ai_learning_dashboard/core/network/api_client.dart';
import 'package:ai_learning_dashboard/screens/assistant_chat_sheet.dart';
import 'package:ai_learning_dashboard/services/chat_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const _conversation = '/chat/conversations/c-1';

http.Response _json(Object? value) => http.Response(
  jsonEncode(value),
  200,
  headers: const {'content-type': 'application/json; charset=utf-8'},
);

void main() {
  testWidgets('creates a thread, sends with JWT, and can inspect a citation', (
    tester,
  ) async {
    final requests = <String>[];
    var created = false;
    var sent = false;
    String? selected;
    final question = 'What is the unique validation phrase?';
    final answer = 'The validation phrase is papaya 427. [1]';
    final api = ApiClient(
      baseUrl: 'http://localhost:8000',
      client: MockClient((request) async {
        requests.add('${request.method} ${request.url.path}');
        expect(request.headers['Authorization'], 'Bearer session-one');
        if (request.url.path == '/chat/conversations') {
          if (request.method == 'POST') {
            created = true;
            return _json({'id': 'c-1', 'title': 'Revision'});
          }
          return _json(
            created
                ? [
                    {'id': 'c-1', 'title': 'Revision'},
                  ]
                : [],
          );
        }
        if (request.url.path == '$_conversation/messages') {
          expect(jsonDecode(request.body), {
            'question': question,
            'mode': 'auto',
          });
          sent = true;
          return _json({'id': 2, 'role': 'assistant', 'content': answer});
        }
        expect(request.url.path, _conversation);
        return _json({
          'id': 'c-1',
          'title': 'Revision',
          'documents': [],
          'messages': sent
              ? [
                  {'id': 1, 'role': 'user', 'content': question},
                  {
                    'id': 2,
                    'role': 'assistant',
                    'content': answer,
                    'sources': [
                      {
                        'index': 1,
                        'filename': 'course.pdf',
                        'page': 2,
                        'excerpt': 'The phrase was papaya 427.',
                      },
                    ],
                  },
                ]
              : [],
        });
      }),
    )..setAuthToken('session-one');

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AssistantChatSheet(
            repository: ChatRepository(api),
            onConversationChanged: (id) => selected = id,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('assistant-chat-composer')),
      question,
    );
    await tester.tap(find.byTooltip('Send'));
    await tester.pumpAndSettle();
    expect(selected, 'c-1');
    expect(
      requests,
      containsAllInOrder([
        'GET /chat/conversations',
        'POST /chat/conversations',
        'GET /chat/conversations',
        'GET $_conversation',
        'POST $_conversation/messages',
        'GET /chat/conversations',
        'GET $_conversation',
      ]),
    );
    expect(find.text(answer), findsOneWidget);
    await tester.tap(find.text('[1] course.pdf · p. 2'));
    await tester.pumpAndSettle();
    expect(find.text('The phrase was papaya 427.'), findsOneWidget);
  });
}
