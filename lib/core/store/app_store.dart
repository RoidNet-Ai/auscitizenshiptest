import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/models.dart';
import '../engine/quiz_engine.dart';

final prefsProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('override in main');
});

final contentProvider = FutureProvider<Content>((ref) => Content.load(rootBundle));

/// Source of randomness; tests override it with a seeded generator.
final randomProvider = Provider<Random>((ref) => Random());

/// Clock; tests override it for stable output.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

class CardProgress {
  const CardProgress({
    this.box = 0,
    this.right = 0,
    this.wrong = 0,
    this.dueMs = 0,
  });

  factory CardProgress.fromJson(List<dynamic> j) => CardProgress(
    box: j[0] as int,
    right: j[1] as int,
    wrong: j[2] as int,
    dueMs: j[3] as int,
  );

  final int box;
  final int right;
  final int wrong;
  final int dueMs;

  bool get seen => box > 0;
  bool get mastered => box >= Srs.masteredBox;

  List<int> toJson() => [box, right, wrong, dueMs];
}

class MockResult {
  const MockResult({
    required this.date,
    required this.correct,
    required this.total,
    required this.valuesCorrect,
    required this.valuesTotal,
    required this.passed,
  });

  factory MockResult.fromJson(Map<String, dynamic> j) => MockResult(
    date: DateTime.parse(j['d'] as String),
    correct: j['c'] as int,
    total: j['t'] as int,
    valuesCorrect: j['vc'] as int,
    valuesTotal: j['vt'] as int,
    passed: j['p'] as bool,
  );

  final DateTime date;
  final int correct;
  final int total;
  final int valuesCorrect;
  final int valuesTotal;
  final bool passed;

  Map<String, dynamic> toJson() => {
    'd': date.toIso8601String(),
    'c': correct,
    't': total,
    'vc': valuesCorrect,
    'vt': valuesTotal,
    'p': passed,
  };
}

class AppState {
  const AppState({
    this.onboarded = false,
    this.themeCode = 'system',
    this.langCode = 'en',
    this.textScale = 1.0,
    this.autoRead = false,
    this.testDate,
    this.cards = const {},
    this.mocks = const [],
    this.gateRuns = const [],
    this.studyDays = const [],
  });

  factory AppState.fromJson(Map<String, dynamic> j) => AppState(
    onboarded: j['onboarded'] as bool? ?? false,
    themeCode: j['theme'] as String? ?? 'system',
    langCode: j['lang'] as String? ?? 'en',
    textScale: (j['scale'] as num? ?? 1.0).toDouble(),
    autoRead: j['autoRead'] as bool? ?? false,
    testDate: j['testDate'] == null
        ? null
        : DateTime.tryParse(j['testDate'] as String),
    cards: {
      for (final e in (j['cards'] as Map<String, dynamic>? ?? {}).entries)
        e.key: CardProgress.fromJson(e.value as List<dynamic>),
    },
    mocks: [
      for (final m in j['mocks'] as List? ?? [])
        MockResult.fromJson(m as Map<String, dynamic>),
    ],
    gateRuns: List<bool>.from(j['gate'] as List? ?? []),
    studyDays: List<String>.from(j['days'] as List? ?? []),
  );

  final bool onboarded;
  final String themeCode;
  final String langCode;
  final double textScale;
  final bool autoRead;
  final DateTime? testDate;
  final Map<String, CardProgress> cards;
  final List<MockResult> mocks;

  /// One entry per Values Gate attempt: true when all five were right.
  final List<bool> gateRuns;

  /// ISO dates (yyyy-mm-dd) on which the user answered something.
  final List<String> studyDays;

  bool get isArabic => langCode == 'ar';

  CardProgress card(String id) => cards[id] ?? const CardProgress();

  /// Consecutive perfect Values Gate runs, newest first.
  int get gateStreak {
    var n = 0;
    for (final ok in gateRuns.reversed) {
      if (!ok) break;
      n++;
    }
    return n;
  }

  int dueCount(DateTime now) => cards.values
      .where((c) => c.seen && c.dueMs <= now.millisecondsSinceEpoch)
      .length;

  int get masteredCount => cards.values.where((c) => c.mastered).length;

  /// Consecutive study days ending today or yesterday.
  int streakDays(DateTime now) {
    final days = studyDays.toSet();
    var day = DateTime(now.year, now.month, now.day);
    if (!days.contains(_key(day))) day = day.subtract(const Duration(days: 1));
    var n = 0;
    while (days.contains(_key(day))) {
      n++;
      day = day.subtract(const Duration(days: 1));
    }
    return n;
  }

  static String _key(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  static String dayKey(DateTime d) => _key(d);

  AppState copyWith({
    bool? onboarded,
    String? themeCode,
    String? langCode,
    double? textScale,
    bool? autoRead,
    DateTime? testDate,
    bool clearTestDate = false,
    Map<String, CardProgress>? cards,
    List<MockResult>? mocks,
    List<bool>? gateRuns,
    List<String>? studyDays,
  }) => AppState(
    onboarded: onboarded ?? this.onboarded,
    themeCode: themeCode ?? this.themeCode,
    langCode: langCode ?? this.langCode,
    textScale: textScale ?? this.textScale,
    autoRead: autoRead ?? this.autoRead,
    testDate: clearTestDate ? null : (testDate ?? this.testDate),
    cards: cards ?? this.cards,
    mocks: mocks ?? this.mocks,
    gateRuns: gateRuns ?? this.gateRuns,
    studyDays: studyDays ?? this.studyDays,
  );

  Map<String, dynamic> toJson() => {
    'onboarded': onboarded,
    'theme': themeCode,
    'lang': langCode,
    'scale': textScale,
    'autoRead': autoRead,
    'testDate': testDate?.toIso8601String(),
    'cards': {for (final e in cards.entries) e.key: e.value.toJson()},
    'mocks': [for (final m in mocks) m.toJson()],
    'gate': gateRuns,
    'days': studyDays,
  };
}

final appProvider = NotifierProvider<AppNotifier, AppState>(AppNotifier.new);

class AppNotifier extends Notifier<AppState> {
  static const _key = 'app_state_v1';
  static const _maxHistory = 50;

  @override
  AppState build() {
    final raw = ref.read(prefsProvider).getString(_key);
    if (raw == null) return const AppState();
    try {
      return AppState.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } on FormatException {
      return const AppState();
    }
  }

  void _set(AppState s) {
    state = s;
    ref.read(prefsProvider).setString(_key, jsonEncode(s.toJson()));
  }

  DateTime get _now => ref.read(clockProvider)();

  void finishOnboarding({DateTime? testDate}) =>
      _set(state.copyWith(onboarded: true, testDate: testDate));

  void setTheme(String code) => _set(state.copyWith(themeCode: code));
  void setLang(String code) => _set(state.copyWith(langCode: code));
  void setTextScale(double v) => _set(state.copyWith(textScale: v));
  void setAutoRead(bool v) => _set(state.copyWith(autoRead: v));
  void setTestDate(DateTime? d) =>
      _set(d == null ? state.copyWith(clearTestDate: true) : state.copyWith(testDate: d));

  /// Records one answer and moves the card between spaced repetition boxes.
  void answer(String questionId, {required bool correct}) {
    final now = _now;
    final old = state.card(questionId);
    final box = Srs.next(old.box, correct: correct);
    final cards = {
      ...state.cards,
      questionId: CardProgress(
        box: box,
        right: old.right + (correct ? 1 : 0),
        wrong: old.wrong + (correct ? 0 : 1),
        dueMs: Srs.due(now, box).millisecondsSinceEpoch,
      ),
    };
    final today = AppState.dayKey(now);
    final days = state.studyDays.contains(today)
        ? state.studyDays
        : [...state.studyDays, today];
    _set(state.copyWith(cards: cards, studyDays: days));
  }

  void recordMock(Verdict v) {
    final all = [
      ...state.mocks,
      MockResult(
        date: _now,
        correct: v.correct,
        total: v.total,
        valuesCorrect: v.valuesCorrect,
        valuesTotal: v.valuesTotal,
        passed: v.passed,
      ),
    ];
    _set(state.copyWith(mocks: all.length > _maxHistory ? all.sublist(all.length - _maxHistory) : all));
  }

  void recordGateRun({required bool perfect}) {
    final all = [...state.gateRuns, perfect];
    _set(state.copyWith(gateRuns: all.length > _maxHistory ? all.sublist(all.length - _maxHistory) : all));
  }

  void resetProgress() => _set(
    AppState(
      onboarded: true,
      themeCode: state.themeCode,
      langCode: state.langCode,
      textScale: state.textScale,
      autoRead: state.autoRead,
    ),
  );
}
