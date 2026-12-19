import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:field_visit_logger/ui/log_visit_screen.dart';

void main() {
  testWidgets('rejects blank shop name and missing outcome', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: LogVisitScreen())),
    );
    await tester.enterText(find.byType(TextFormField).first, '   ');
    await tester.ensureVisible(find.text('Save visit'));
    await tester.tap(find.text('Save visit'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a shop name'), findsOneWidget);
    expect(find.text('Choose an outcome'), findsOneWidget);
  });
}
