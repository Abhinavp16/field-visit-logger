import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:field_visit_logger/models/visit.dart';
import 'package:field_visit_logger/ui/visit_card.dart';

void main() {
  Widget card(SyncStatus status, {required bool offline}) => MaterialApp(
    home: Scaffold(
      body: VisitCard(
        Visit(
          id: 'a',
          shopName: 'Sunrise',
          outcome: VisitOutcome.order,
          createdAt: DateTime(2026),
          syncStatus: status,
          nextRetryAt: DateTime(2026, 1, 1, 9, 15),
          lastError: 'Service unavailable',
        ),
        offline: offline,
      ),
    ),
  );

  testWidgets(
    'offline unsynced visits wait while delivered visits stay synced',
    (tester) async {
      for (final status in [
        SyncStatus.pending,
        SyncStatus.syncing,
        SyncStatus.failed,
      ]) {
        await tester.pumpWidget(card(status, offline: true));
        expect(find.text('Waiting for network'), findsOneWidget);
        expect(find.byIcon(Icons.cloud_off_outlined), findsOneWidget);
        expect(find.textContaining('Upload failed'), findsNothing);
      }
      await tester.pumpWidget(card(SyncStatus.synced, offline: true));
      expect(find.text('Synced'), findsOneWidget);
    },
  );
  testWidgets('online upload failure shows error and retry time', (
    tester,
  ) async {
    await tester.pumpWidget(card(SyncStatus.failed, offline: false));
    expect(
      find.textContaining('Upload failed \u00b7 retrying at 9:15'),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.error_outline), findsOneWidget);
    expect(find.text('Waiting for network'), findsNothing);
  });
}
