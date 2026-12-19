import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'sync/sync_controller.dart';
import 'ui/visits_list_screen.dart';

void main() => runApp(const ProviderScope(child: VisitApp()));

class VisitApp extends StatelessWidget {
  const VisitApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Field visits',
    theme: ThemeData(
      useMaterial3: true,
      fontFamily: 'Cabinet Grotesk',
      colorSchemeSeed: const Color(0xff00695c),
    ),
    home: Consumer(
      builder: (context, ref, _) => ref
          .watch(syncStartupProvider)
          .when(
            data: (_) => const VisitsListScreen(),
            loading: () => const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            ),
            error: (_, _) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () => ref.invalidate(syncStartupProvider),
                  child: const Text('Could not open local storage. Retry'),
                ),
              ),
            ),
          ),
    ),
  );
}
