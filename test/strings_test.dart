import 'dart:io';

import 'package:aus_citizenship_test/core/l10n/strings.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('English and Arabic tables have the same keys', () {
    expect(enStrings.keys.toSet(), arStrings.keys.toSet());
  });

  test('placeholders match between languages', () {
    final re = RegExp(r'\{(\w+)\}');
    for (final k in enStrings.keys) {
      final a = re.allMatches(enStrings[k]!).map((m) => m[1]).toSet();
      final b = re.allMatches(arStrings[k]!).map((m) => m[1]).toSet();
      expect(a, b, reason: k);
    }
  });

  test('every key used in lib exists', () {
    final re = RegExp(r"\bl\(\s*'([a-z0-9_]+)'");
    final missing = <String>{};
    for (final f in Directory('lib').listSync(recursive: true).whereType<File>()) {
      if (!f.path.endsWith('.dart') || f.path.endsWith('strings.dart')) continue;
      for (final m in re.allMatches(f.readAsStringSync())) {
        if (!enStrings.containsKey(m[1])) missing.add('${m[1]} in ${f.path}');
      }
    }
    expect(missing, isEmpty);
  });
}
