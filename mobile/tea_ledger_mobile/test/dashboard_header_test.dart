import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tea_ledger_mobile/shared/widgets/dashboard_header.dart';

void main() {
  Future<void> pumpHeader(
    WidgetTester tester, {
    required double width,
    required double textScale,
  }) async {
    tester.view
      ..physicalSize = Size(width, 640)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              DashboardHeader(
                roleLabel: 'Collector Portal',
                fullName: 'Test Collector',
                onNotifications: () {},
                onSyncStatus: () {},
                onProfile: () {},
              ),
            ],
          ),
        ),
      ),
    );
  }

  testWidgets('keeps its height at the normal text size', (tester) async {
    await pumpHeader(tester, width: 412, textScale: 1);

    expect(tester.getSize(find.byType(DashboardHeader)).height, 60);
  });

  for (final width in [320.0, 412.0, 800.0]) {
    for (final textScale in [1.3, 1.6, 2.0]) {
      testWidgets('fits ${textScale}x text on a $width wide screen', (
        tester,
      ) async {
        await pumpHeader(tester, width: width, textScale: textScale);

        expect(tester.takeException(), isNull);
        expect(find.text('COLLECTOR PORTAL'), findsOneWidget);
      });
    }
  }
}
