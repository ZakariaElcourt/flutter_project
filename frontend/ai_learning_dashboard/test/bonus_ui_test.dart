import 'package:ai_learning_dashboard/widgets/app_loading_skeleton.dart';
import 'package:ai_learning_dashboard/widgets/motion_indexed_stack.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('animated navigation preserves input and honors reduce motion', (
    tester,
  ) async {
    Future<void> show(int index, {bool reduce = false}) => tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: reduce),
          child: Scaffold(
            body: MotionIndexedStack(
              index: index,
              children: const [
                TextField(key: ValueKey('memo')),
                Text('Other tab'),
              ],
            ),
          ),
        ),
      ),
    );
    final fade = find.descendant(
      of: find.byType(MotionIndexedStack),
      matching: find.byType(FadeTransition),
    );
    await show(0);
    expect(find.text('Other tab', skipOffstage: false), findsNothing);
    await tester.enterText(find.byKey(const ValueKey('memo')), 'Memo');
    await show(1);
    expect(tester.widget<FadeTransition>(fade).opacity.value, lessThan(1));
    await tester.pumpAndSettle();
    expect(find.text('Other tab'), findsOneWidget);
    await show(0, reduce: true);
    expect(tester.widget<FadeTransition>(fade).opacity.value, 1);
    expect(find.text('Memo'), findsOneWidget);
  });

  testWidgets('skeleton exposes a single live loading announcement', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: AppLoadingSkeleton(label: 'Loading data')),
      ),
    );
    expect(find.bySemanticsLabel('Loading data'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });
}
