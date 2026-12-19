import 'package:field_visit_logger/ui/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  for (final useCabinet in [true, false]) {
    testWidgets('buttons follow the theme family (Cabinet: $useCabinet)', (
      tester,
    ) async {
      final theme = AppTheme.create(useCabinet: useCabinet);
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: Scaffold(
            body: FilledButton(
              onPressed: () {},
              child: const Text('Save visit'),
            ),
            floatingActionButton: FloatingActionButton.extended(
              onPressed: () {},
              label: const Text('Log a visit'),
            ),
          ),
        ),
      );
      final expected = useCabinet
          ? 'Cabinet Grotesk'
          : theme.textTheme.labelLarge!.fontFamily;
      for (final label in ['Save visit', 'Log a visit']) {
        final context = tester.element(find.text(label));
        expect(DefaultTextStyle.of(context).style.fontFamily, expected);
      }
    });
  }
}
