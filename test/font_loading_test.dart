import 'package:flutter/foundation.dart';
import 'package:field_visit_logger/main.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

class _MissingFonts extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async => throw FlutterError('Missing $key');
}

void main() {
  test('missing fonts select the default family without throwing', () async {
    expect(await loadCabinetGrotesk(_MissingFonts()), isFalse);
  });
}
