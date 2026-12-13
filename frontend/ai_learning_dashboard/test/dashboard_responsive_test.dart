import 'package:ai_learning_dashboard/l10n/app_localizations.dart';
import 'package:ai_learning_dashboard/screens/dashboard_screen.dart';
import 'package:ai_learning_dashboard/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/dashboard_test_fixtures.dart';

void main() {
  for (final width in [360.0, 390.0, 430.0, 768.0, 1024.0, 1440.0]) {
    testWidgets('dashboard remains readable at $width logical pixels', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, 950);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      int? destination;
      final highScale = width == 360;
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('fr'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: width >= 1024 ? AppTheme.darkTheme : AppTheme.lightTheme,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(highScale ? 1.3 : 1)),
            child: child!,
          ),
          home: DashboardScreen(
            studentName: 'Alex',
            repository: TestDashboardRepository(),
            showBottomNavigationBar: false,
            onNavIndexChanged: (index) => destination = index,
          ),
        ),
      );
      await tester.pumpAndSettle();
      final labels = AppLocalizations.of(
        tester.element(find.byType(DashboardScreen)),
      )!;
      expect(find.text(labels.dashboardTitle), findsOneWidget);
      expect(find.text('Alex'), findsOneWidget);
      await tester.tap(
        find.widgetWithText(OutlinedButton, labels.modulesTitle),
      );
      expect(destination, 1);
      final average = find.text(labels.dashboardOverallAverage);
      final chart = find.text(labels.chartDefaultTitle);
      if (width >= 768) {
        expect(
          tester.getTopLeft(chart).dx,
          greaterThan(tester.getTopLeft(average).dx),
        );
      }
      final scrollable = find.byType(Scrollable).first;
      for (final title in [
        labels.statisticsAveragesByModule,
        labels.dashboardLatestAssessments,
        labels.dashboardRecentSessions,
      ]) {
        await tester.scrollUntilVisible(
          find.text(title),
          200,
          scrollable: scrollable,
        );
        expect(find.text(title), findsOneWidget);
      }
    });
  }
}
