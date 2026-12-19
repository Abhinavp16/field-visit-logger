import 'package:field_visit_logger/ui/visit_card.dart';
import 'package:field_visit_logger/main.dart' as app;
import 'package:flutter/services.dart' show SystemChannels;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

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
      await tap(find.byType(CheckedPopupMenuItem<bool>));
    }

    Future<void> capture(String name) async {
      await tester.pumpAndSettle();
      await binding.takeScreenshot(name);
    }

    Future<void> fill(String shop, String outcome, String note) async {
      await tester.enterText(find.byType(TextFormField).first, shop);
      await tap(find.text(outcome));
      await tester.enterText(find.byType(TextFormField).last, note);
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
    }

    Future<void> prepareFormScreenshot() async {
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pump();
      Future<void> hideKeyboard() =>
          SystemChannels.textInput.invokeMethod<void>('TextInput.hide');
      await hideKeyboard();
      // Android may deliver a pending keyboard-show animation after unfocus.
      var clearFrames = 0;
      for (var i = 0; i < 50 && clearFrames < 8; i++) {
        await tester.pump(const Duration(milliseconds: 100));
        final context = tester.element(find.byType(Scaffold));
        if (MediaQuery.viewInsetsOf(context).bottom == 0) {
          clearFrames++;
        } else {
          clearFrames = 0;
          if (i % 5 == 0) await hideKeyboard();
        }
      }
      expect(clearFrames, 8, reason: 'Keyboard did not stay closed');
      final save = find.byType(FilledButton);
      final scroll = Scrollable.of(tester.element(save)).position;
      scroll.jumpTo(scroll.minScrollExtent);
      await tester.pumpAndSettle();

      final viewport = tester.getRect(find.byType(SingleChildScrollView));
      expect(
        tester.getTopLeft(find.byType(IconButton)).dy,
        greaterThanOrEqualTo(viewport.top),
      );
      expect(
        tester.getBottomRight(save).dy,
        lessThanOrEqualTo(viewport.bottom),
      );
    }

    await app.main();
    await waitFor(find.text('No visits yet today'));
    await binding.convertFlutterSurfaceToImage();
    await tester.pump();
    await capture('empty');
    await toggleOffline();
    await waitFor(find.text('Simulated offline'));
    await tap(find.text('Log your first visit'));
    await fill('Sunrise Stores', 'Order placed', 'Deliver tomorrow');
    await prepareFormScreenshot();
    await capture('form');
    await tap(find.text('Save visit'));
    await waitFor(find.text('Waiting for network'));
    await tester.pump(const Duration(seconds: 5));
    await capture('offline');

    await tester.pumpWidget(const SizedBox.shrink());
    await app.main();
    await waitFor(find.text('Sunrise Stores'));
    expect(find.text('Simulated offline'), findsOneWidget);
    await toggleOffline();
    await waitFor(
      find.descendant(
        of: find.byType(VisitCard),
        matching: find.text('Synced'),
      ),
    );
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text('Waiting for network'), findsNothing);
    await tap(find.byTooltip('Sync now'));
    expect(find.text('Sunrise Stores'), findsOneWidget);

    await tap(find.text('Log a visit'));
    await fill(
      'Lakeview Market',
      'Follow-up needed',
      'Call on Monday about stock.',
    );
    await tap(find.text('Save visit'));
    await waitFor(find.text('Lakeview Market'));
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.text('Synced'), findsNWidgets(3));
    await capture('list');
  });
}
