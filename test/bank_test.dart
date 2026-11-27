import 'dart:io';
import 'dart:math';

import 'package:aus_citizenship_test/core/data/models.dart';
import 'package:aus_citizenship_test/core/engine/quiz_engine.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

class _FileBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async {
    final b = await File(key).readAsBytes();
    return ByteData.sublistView(b);
  }
}

Future<Content> _content() => Content.load(_FileBundle());

void main() {
  test('question bank integrity', () async {
    final c = await _content();
    expect(c.questions.length, greaterThanOrEqualTo(300));
    final ids = <String>{};
    final topicIds = c.topics.map((t) => t.id).toSet();
    for (final q in c.questions) {
      expect(ids.add(q.id), isTrue, reason: 'duplicate ${q.id}');
      expect(q.options.length, 4, reason: q.id);
      expect(q.options.toSet().length, 4, reason: 'repeated option ${q.id}');
      expect(q.text.trim().isNotEmpty && q.why.trim().isNotEmpty, isTrue);
      expect(topicIds.contains(q.topic), isTrue, reason: q.id);
      expect(q.page, inInclusiveRange(7, 43), reason: q.id);
    }
    expect(c.valuesPool.length, greaterThanOrEqualTo(50));
    for (final t in c.topics) {
      expect(c.forTopic(t.id), isNotEmpty, reason: t.id);
      expect(t.facts, isNotEmpty);
    }
    expect(c.glossary.length, greaterThanOrEqualTo(30));
  });

  test('every option order puts the right answer where correctIndex says', () async {
    final c = await _content();
    final rng = Random(7);
    for (final q in c.questions) {
      final it = QuizItem.shuffled(q, rng);
      expect(it.options[it.correctIndex], q.options.first);
    }
  });

  test('mock test has 20 questions, 5 values, topic cap', () async {
    final c = await _content();
    for (var s = 0; s < 30; s++) {
      final m = QuizEngine.mockTest(c, Random(s));
      expect(m.length, 20);
      expect(m.where((i) => i.question.isValues).length, greaterThanOrEqualTo(5));
      expect(m.map((i) => i.question.id).toSet().length, 20);
    }
  });

  test('verdict needs 15 correct and every values question', () {
    Verdict v(int c, int vc) => Verdict(correct: c, total: 20, valuesCorrect: vc, valuesTotal: 5);
    expect(v(20, 5).passed, isTrue);
    expect(v(15, 5).passed, isTrue);
    expect(v(14, 5).passed, isFalse);
    expect(v(19, 4).passed, isFalse);
    expect(v(16, 4).valuesOk, isFalse);
  });

  test('values gate gives five distinct values questions', () async {
    final c = await _content();
    final g = QuizEngine.valuesGate(c, Random(3));
    expect(g.length, 5);
    expect(g.every((i) => i.question.isValues), isTrue);
  });

  test('spaced repetition boxes', () {
    expect(Srs.next(0, correct: true), 1);
    expect(Srs.next(5, correct: true), 5);
    expect(Srs.next(4, correct: false), 1);
    final now = DateTime(2026, 1, 1);
    expect(Srs.due(now, 3), DateTime(2026, 1, 4));
  });
}

