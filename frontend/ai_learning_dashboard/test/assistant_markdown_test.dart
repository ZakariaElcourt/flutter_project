import 'package:ai_learning_dashboard/widgets/assistant_markdown.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'renders local rich study content without launching remote links',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 350,
              child: AssistantMarkdown(
                '## Study plan\nA **bold** term\n- First\n2. Second\n'
                '```dart\nfinal result = 42;\n```\n'
                '| Topic | Score |\n| --- | --- |\n| Maths | 16 |\n'
                '[External](https://example.com)\n',
              ),
            ),
          ),
        ),
      );
      expect(find.text('Study plan'), findsOneWidget);
      final rich = tester.widgetList<SelectableText>(
        find.byType(SelectableText),
      );
      expect(
        rich.any(
          (widget) =>
              widget.textSpan?.children?.any(
                (span) =>
                    span is TextSpan &&
                    span.text == 'bold' &&
                    span.style?.fontWeight == FontWeight.w700,
              ) ??
              false,
        ),
        isTrue,
      );
      expect(find.text('First'), findsOneWidget);
      expect(find.text('Second'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('assistant-markdown-code')),
        findsOneWidget,
      );
      expect(find.text('final result = 42;'), findsOneWidget);
      expect(find.byType(DataTable), findsOneWidget);
      expect(find.text('Maths'), findsOneWidget);
      expect(find.text('[External](https://example.com)'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
