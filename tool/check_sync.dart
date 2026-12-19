import '../test/sync_cases.dart';

Future<void> main() async {
  for (final entry in cases.entries) {
    await entry.value();
    print('PASS ${entry.key}');
  }
}
