import 'package:field_visit_logger/sync/sync_controller.dart';
import 'package:field_visit_logger/ui/visit_summary.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('offline banner explains future saves when all visits synced', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: VisitSummary(
            total: 2,
            synced: 2,
            olderCount: 0,
            status: SyncState(isDisconnected: true),
          ),
        ),
      ),
    );

    expect(
      find.text(
        "New visits will be saved on this phone and sync when you're back online.",
      ),
      findsOneWidget,
    );
    expect(find.textContaining('0 visits are saved'), findsNothing);
  });
}
