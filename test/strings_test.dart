import 'dart:io';

import 'package:aus_citizenship_test/core/l10n/strings.dart';
import 'package:aus_citizenship_test/core/l10n/strings_hi.dart';
import 'package:aus_citizenship_test/core/l10n/strings_vi.dart';
import 'package:aus_citizenship_test/core/l10n/strings_zh.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final others = {'ar': arStrings, 'zh': zhStrings, 'vi': viStrings, 'hi': hiStrings};

  test('every language table has the English keys', () {
    for (final e in others.entries) {
      expect(e.value.keys.toSet(), enStrings.keys.toSet(), reason: e.key);
    }
  });

  test('every language is registered in L', () {
    expect(L.languages.map((e) => e.$1), ['en', ...others.keys]);
    for (final e in others.entries) {
      expect(L.forCode(e.key)('app_name'), e.value['app_name']);
    }
  });

  test('placeholders match between languages', () {
    final re = RegExp(r'\{(\w+)\}');
    for (final e in others.entries) {
      for (final k in enStrings.keys) {
        final a = re.allMatches(enStrings[k]!).map((m) => m[1]).toSet();
        final b = re.allMatches(e.value[k]!).map((m) => m[1]).toSet();
        expect(a, b, reason: '${e.key}.$k');
      }
    }
  });

  test('every key used in lib exists', () {
    final re = RegExp(r"\bl\(\s*'([a-z0-9_]+)'");
    final missing = <String>{};
    for (final f in Directory('lib').listSync(recursive: true).whereType<File>()) {
      if (!f.path.endsWith('.dart') || f.path.contains('l10n/')) continue;
      for (final m in re.allMatches(f.readAsStringSync())) {
        if (!enStrings.containsKey(m[1])) missing.add('${m[1]} in ${f.path}');
      }
    }
    expect(missing, isEmpty);
  });

  test('content names exist for every language', () {
    final topics = File('assets/data/topics.json').readAsStringSync();
    final glossary = File('assets/data/glossary.json').readAsStringSync();
    for (final code in others.keys) {
      final key = '"$code":';
      expect(RegExp(key).allMatches(topics).length, 36, reason: 'topics $code');
      expect(RegExp(key).allMatches(glossary).length, 47, reason: 'glossary $code');
    }
  });
}
