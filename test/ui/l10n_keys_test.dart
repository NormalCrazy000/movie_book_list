import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// Every UI string exists in both languages (docs/architecture.md §7).
void main() {
  Set<String> keysOf(String path) =>
      (jsonDecode(File(path).readAsStringSync()) as Map<String, Object?>).keys
          .where((k) => !k.startsWith('@'))
          .toSet();

  test('app_en.arb and app_it.arb have the same keys', () {
    final en = keysOf('lib/ui/l10n/app_en.arb');
    final it = keysOf('lib/ui/l10n/app_it.arb');

    expect(en.difference(it), isEmpty, reason: 'missing in app_it.arb');
    expect(it.difference(en), isEmpty, reason: 'missing in app_en.arb');
  });
}
