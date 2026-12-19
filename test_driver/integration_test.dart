import 'dart:io';

import 'package:integration_test/integration_test_driver_extended.dart';

Future<void> main() async {
  final directory = await Directory('build/screenshots')
      .create(recursive: true);
  await integrationDriver(
    onScreenshot:
        (String name, List<int> bytes, [Map<String, Object?>? args]) async {
          await File('${directory.path}/$name.png').writeAsBytes(bytes);
          return bytes.isNotEmpty;
        },
  );
}
