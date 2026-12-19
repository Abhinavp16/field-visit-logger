import 'package:field_visit_logger/main.dart' as app;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('log offline, reopen the app and reconnect', (tester) async {
    Future<void> waitFor(Finder finder) async {
      for (var i = 0; i < 100 && finder.evaluate().isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(finder, findsOneWidget);
      await tester.pumpAndSettle();
    }

    Future<void> tap(Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    Future<void> toggleOffline() async {
      await tap(find.byTooltip('Offline settings'));
      await tap(find.text('Simulate offline'));
    }

    app.main();
    await waitFor(find.text('No visits yet today'));
    await tester.pump(const Duration(seconds: 2));
    await toggleOffline();
    await waitFor(find.text('Simulated offline'));
    await tester.pump(const Duration(seconds: 1));
    await tap(find.text('Log a visit'));
    await tester.enterText(find.byType(TextFormField).first, 'Sunrise Stores');
    await tester.pump(const Duration(seconds: 1));
    await tap(find.text('Outcome'));
    await tap(find.text('Order placed').last);
    await tester.enterText(find.byType(TextFormField).last, 'Deliver tomorrow');
    await tester.pump(const Duration(seconds: 2));
    await tap(find.text('Save visit'));
    await waitFor(find.textContaining('Failed'));
    await tester.pump(const Duration(seconds: 3));

    await tester.pumpWidget(const SizedBox.shrink());
    app.main();
    await waitFor(find.text('Sunrise Stores'));
    expect(find.text('Simulated offline'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    await toggleOffline();
    await waitFor(find.text('Synced'));
    await tester.pump(const Duration(seconds: 2));
    await tap(find.byTooltip('Sync now'));
    expect(find.text('Sunrise Stores'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
  });
}
