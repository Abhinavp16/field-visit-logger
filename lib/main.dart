import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'sync/sync_controller.dart';
import 'ui/theme/app_theme.dart';
import 'ui/visits_list_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  final loaded = await loadCabinetGrotesk(rootBundle);
  runApp(ProviderScope(child: VisitApp(useCabinet: loaded)));
}

Future<bool> loadCabinetGrotesk(AssetBundle bundle) async {
  try {
    final files = await Future.wait([
      for (final weight in ['Regular', 'Medium', 'Bold', 'Extrabold'])
        bundle.load('assets/fonts/CabinetGrotesk-$weight.otf'),
    ]);
    final loader = FontLoader('Cabinet Grotesk');
    for (final file in files) {
      loader.addFont(Future.value(file));
    }
    await loader.load();
    return true;
  } on Exception {
    return false;
  } on FlutterError {
    return false;
  }
}

class VisitApp extends StatelessWidget {
  const VisitApp({super.key, this.useCabinet = false});
  final bool useCabinet;
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.overlay,
      child: child!,
    ),
    title: 'Field visits',
    theme: AppTheme.create(useCabinet: useCabinet),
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
