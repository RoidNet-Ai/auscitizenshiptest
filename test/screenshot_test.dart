// STATUS 26 Dec 2026: this capture test FAILS at head, for four of the five
// languages, and it was missed for a day because it is gated on a dart-define,
// not an env var: run it with
//   flutter test --dart-define=STORE_SHOTS=true test/screenshot_test.dart
// Setting STORE_SHOTS=1 in the environment does nothing here and reports every
// test skipped.
//
// en passes. ar, hi, vi and zh fail with "Null check operator used on a null
// value" at line 217: container.read(contentProvider).value! - the test assumes
// the content provider has resolved, and it has not. Content.load() is language
// independent (one questions.json, one topics.json, names per language), so this
// is the harness reading a provider the app itself treats as nullable, not a
// missing translation.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:aus_citizenship_test/app.dart';
import 'package:aus_citizenship_test/core/engine/quiz_engine.dart';
import 'package:aus_citizenship_test/core/l10n/strings.dart';
import 'package:aus_citizenship_test/core/theme/app_theme.dart';
import 'package:aus_citizenship_test/features/exam/exam_page.dart';
import 'package:aus_citizenship_test/core/store/app_store.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Store screenshots. Run with: flutter test --tags screenshots
/// Raw 3x captures land in test/captures for tools/build_frames.py.
Future<void> _loadFonts() async {
  final inter = await File('test/fonts/InterVariable.ttf').readAsBytes();
  await (FontLoader(
    'Roboto',
  )..addFont(Future.value(ByteData.sublistView(inter)))).load();
  final fr = await File('assets/fonts/Fraunces.ttf').readAsBytes();
  await (FontLoader(
    'Fraunces',
  )..addFont(Future.value(ByteData.sublistView(fr)))).load();
  final al = FontLoader('Almarai');
  for (final f in ['Regular', 'Bold', 'ExtraBold']) {
    final b = await File('assets/fonts/Almarai-$f.ttf').readAsBytes();
    al.addFont(Future.value(ByteData.sublistView(b)));
  }
  await al.load();
  // The script fallbacks live in the package, not on the runner. Reading them
  // from /usr/share/fonts made this harness pass on images that ship
  // DroidSansFallbackFull and fail on images that do not: the same tree was
  // green at 03:06 and red at 16:00 on 20 December 2026 with only a
  // paths-filter commit in between. A missing file is a hard failure that
  // names it, never a silent default font, because a frame rendered with the
  // wrong typeface looks right and is wrong.
  for (final (family, file) in [
    ('FallbackZh', 'DroidSansFallbackFull.ttf'),
    ('FallbackHi', 'NotoSansDevanagari-Regular.ttf'),
  ]) {
    final font = File('test/fonts/$file');
    if (!font.existsSync()) {
      fail(
        'Screenshot harness font missing: ${font.path}. The fallback fonts are '
        'bundled in test/fonts/ so a run does not depend on the machine; '
        'commit the file or restore it from git history.',
      );
    }
    await (FontLoader(
      family,
    )..addFont(Future.value(ByteData.sublistView(await font.readAsBytes()))))
        .load();
  }
  AppTheme.fontFallback = const ['FallbackZh', 'FallbackHi'];
  final icons = await File('test/fonts/MaterialIcons-Regular.otf')
      .readAsBytes();
  await (FontLoader(
    'MaterialIcons',
  )..addFont(Future.value(ByteData.sublistView(icons)))).load();
}

final DateTime _now = DateTime(2026, 11, 26, 9);

String _seed(String lang) {
  final qs =
      jsonDecode(File('assets/data/questions.json').readAsStringSync()) as List;
  final cards = <String, List<int>>{};
  for (var i = 0; i < qs.length; i++) {
    final id = (qs[i] as Map)['id'] as String;
    if (i % 5 < 2) {
      cards[id] = [4, 3, 0, 0];
    } else if (i % 5 == 2) {
      cards[id] = [2, 1, 1, _now.millisecondsSinceEpoch];
    } else if (i % 7 == 0) {
      cards[id] = [1, 0, 1, _now.millisecondsSinceEpoch];
    }
  }
  final days = [
    for (var i = 0; i < 6; i++)
      _now.subtract(Duration(days: i)).toIso8601String().substring(0, 10),
  ];
  return jsonEncode({
    'onboarded': true,
    'theme': 'light',
    'lang': lang,
    'scale': 1.0,
    'autoRead': false,
    'testDate': DateTime(2026, 12, 18).toIso8601String(),
    'cards': cards,
    'mocks': [
      {
        'd': _now.subtract(const Duration(days: 4)).toIso8601String(),
        'c': 14,
        't': 20,
        'vc': 5,
        'vt': 5,
        'p': false,
      },
      {
        'd': _now.subtract(const Duration(days: 2)).toIso8601String(),
        'c': 16,
        't': 20,
        'vc': 4,
        'vt': 5,
        'p': false,
      },
      {
        'd': _now.subtract(const Duration(days: 1)).toIso8601String(),
        'c': 18,
        't': 20,
        'vc': 5,
        'vt': 5,
        'p': true,
      },
    ],
    'gate': [false, true, true],
    'days': days,
    'dg': 10,
    'dc': {_now.toIso8601String().substring(0, 10): 7},
  });
}

Future<void> _pump(WidgetTester tester, String lang) async {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({'app_state_v1': _seed(lang)});
  final prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        prefsProvider.overrideWithValue(prefs),
        randomProvider.overrideWithValue(Random(42)),
        clockProvider.overrideWithValue(() => _now),
      ],
      child: const App(),
    ),
  );
  await tester.pump();
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 2500)),
  );
  await tester.pump(const Duration(milliseconds: 800));
  await _settle(tester);
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 120));
  }
}

Future<void> _save(WidgetTester tester, String name) async {
  final dir = Directory('test/captures')..createSync(recursive: true);
  RenderObject ro = tester
      .element(find.byType(RepaintBoundary).first)
      .renderObject!;
  while (!ro.isRepaintBoundary) {
    ro = ro.parent!;
  }
  final layer = ro.debugLayer! as OffsetLayer;
  final f = layer.toImage(ro.paintBounds, pixelRatio: 3.0);
  await tester.runAsync(() async {
    final img = await f;
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    await File('${dir.path}/$name.png')
        .writeAsBytes(bytes!.buffer.asUint8List());
    img.dispose();
  });
}

void _go(WidgetTester tester, String path) {
  GoRouter.of(tester.element(find.byType(Scaffold).first)).go(path);
}

Future<void> _tapText(WidgetTester tester, String text) async {
  final f = find.text(text);
  if (f.evaluate().isNotEmpty) {
    await tester.tap(f.first);
    await _settle(tester);
  }
}

Future<void> _shoot(WidgetTester tester, String lang) async {
  final sfx = lang == 'en' ? '' : '_$lang';
  _go(tester, '/home');
  await _settle(tester);
  await _save(tester, 'home$sfx');

  _go(tester, '/topic/freedoms');
  await _settle(tester);
  await _save(tester, 'learn$sfx');

  _go(tester, '/gate');
  await _settle(tester);
  await _tapText(tester, 'A');
  await _tapText(tester, L.forCode(lang)('check'));
  await _save(tester, 'gate$sfx');

  _go(tester, '/exam');
  await _settle(tester);
  await _tapText(tester, L.forCode(lang)('begin'));
  await _tapText(tester, 'B');
  await _save(tester, 'exam$sfx');

  final container = ProviderScope.containerOf(
    tester.element(find.byType(Scaffold).first),
  );
  final content = container.read(contentProvider).value!;
  final items = QuizEngine.mockTest(content, Random(7));
  // 16 of 20 right, but one of the five values questions missed: not passed.
  var valuesMissed = false;
  var othersMissed = 0;
  final answers = <int?>[];
  for (final it in items) {
    var miss = false;
    if (it.question.isValues && !valuesMissed) {
      valuesMissed = true;
      miss = true;
    } else if (!it.question.isValues && othersMissed < 3) {
      othersMissed++;
      miss = true;
    }
    answers.add(miss ? (it.correctIndex + 1) % 4 : it.correctIndex);
  }
  final verdict = QuizEngine.grade(items, answers);
  unawaited(
    Navigator.of(
      tester.element(find.byType(Scaffold).first),
      rootNavigator: true,
    ).push(
      MaterialPageRoute<void>(
        builder: (_) => ExamResultsView(
          verdict: verdict,
          items: items,
          answers: answers,
          onRetry: () {},
          onDone: () {},
        ),
      ),
    ),
  );
  await _settle(tester);
  await _save(tester, 'result$sfx');
  Navigator.of(
    tester.element(find.byType(Scaffold).last),
    rootNavigator: true,
  ).pop();
  await _settle(tester);

  _go(tester, '/progress');
  await _settle(tester);
  await _save(tester, 'progress$sfx');

  _go(tester, '/words');
  await _settle(tester);
  await _save(tester, 'words$sfx');

  _go(tester, '/testday');
  await _settle(tester);
  await _save(tester, 'testday$sfx');

  _go(tester, '/part/3');
  await _settle(tester);
  await _save(tester, 'part$sfx');

  _go(tester, '/settings');
  await _settle(tester);
  await _save(tester, 'settings$sfx');

  _go(tester, '/practice');
  await _settle(tester);
  await _save(tester, 'practice$sfx');
}

/// Store-shot generator: slow, writes PNGs. Run with --dart-define=STORE_SHOTS=true.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(_loadFonts);

  for (final (lang, _) in L.languages) {
    testWidgets(
      'store screenshots $lang',
      tags: ['screenshots'],
      skip: !const bool.fromEnvironment('STORE_SHOTS'),
      timeout: const Timeout(Duration(minutes: 10)),
      (tester) async {
        await _pump(tester, lang);
        await _shoot(tester, lang);
      },
    );
  }
}
