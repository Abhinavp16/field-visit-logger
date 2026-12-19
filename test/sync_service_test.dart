import 'package:flutter_test/flutter_test.dart';

import 'sync_cases.dart';

void main() {
  for (final entry in cases.entries) {
    test(entry.key, entry.value);
  }
}
