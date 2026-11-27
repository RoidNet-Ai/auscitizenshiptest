import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart';

import '../l10n/strings.dart';

/// One original practice question. [options] holds the correct answer first;
/// use [QuizItem.shuffled] to get a display order.
class Question {
  const Question({
    required this.id,
    required this.part,
    required this.topic,
    required this.page,
    required this.text,
    required this.options,
    required this.why,
    required this.isValues,
    this.hard = false,
  });

  factory Question.fromJson(Map<String, dynamic> j) => Question(
    id: j['id'] as String,
    part: j['part'] as int,
    topic: j['topic'] as String,
    page: j['page'] as int,
    text: j['q'] as String,
    options: List<String>.from(j['o'] as List),
    why: j['why'] as String,
    isValues: j['v'] as bool,
    hard: j['h'] as bool? ?? false,
  );

  final String id;
  final int part;
  final String topic;
  final int page;
  final String text;
  final List<String> options;
  final String why;
  final bool isValues;

  /// Challenge tier question (Pro). Never part of mock tests or progress counts.
  final bool hard;
}

/// A question with a fixed display order of its options.
class QuizItem {
  const QuizItem(this.question, this.options, this.correctIndex);

  factory QuizItem.shuffled(Question q, Random rng) {
    final order = List<int>.generate(q.options.length, (i) => i)..shuffle(rng);
    return QuizItem(
      q,
      [for (final i in order) q.options[i]],
      order.indexOf(0),
    );
  }

  final Question question;
  final List<String> options;
  final int correctIndex;

  String get spokenText {
    const letters = ['A', 'B', 'C', 'D'];
    final buf = StringBuffer(question.text);
    for (var i = 0; i < options.length; i++) {
      buf.write(' ${letters[i]}. ${options[i]}.');
    }
    return buf.toString();
  }
}

/// Reads the per-language fields of a content row.
Map<String, String> _names(dynamic row) => {
      for (final k in L.languages.map((e) => e.$1))
        if (row[k] is String) k: row[k] as String,
    };

class Part {
  const Part({
    required this.id,
    required this.title,
    required this.names,
    required this.pages,
  });

  final int id;
  final String title;
  /// Title per UI language code.
  final Map<String, String> names;
  final String pages;

  String titleIn(String lang) => names[lang] ?? title;
}

class Topic {
  const Topic({
    required this.id,
    required this.part,
    required this.title,
    required this.names,
    required this.facts,
    required this.guide,
  });

  final String id;
  final int part;
  final String title;
  final Map<String, String> names;
  final List<String> facts;

  /// Original summary paragraphs of the book section, for the study guide.
  final List<String> guide;

  String titleIn(String lang) => names[lang] ?? title;
}

class GlossaryTerm {
  const GlossaryTerm({required this.term, required this.names, required this.def});

  final String term;

  /// Translation of the term per UI language code (none for English).
  final Map<String, String> names;
  final String def;

  String? meaning(String lang) => names[lang];
}

/// Everything bundled with the app, loaded once.
class Content {
  const Content({
    required this.parts,
    required this.topics,
    required this.questions,
    required this.glossary,
  });

  static Future<Content> load(AssetBundle bundle) async {
    final qs = jsonDecode(await bundle.loadString('assets/data/questions.json'))
        as List;
    final tp = jsonDecode(await bundle.loadString('assets/data/topics.json'))
        as Map<String, dynamic>;
    final gl = jsonDecode(await bundle.loadString('assets/data/glossary.json'))
        as List;
    return Content(
      parts: [
        for (final p in tp['parts'] as List)
          Part(
            id: p['id'] as int,
            title: p['title'] as String,
            names: _names(p),
            pages: p['pages'] as String,
          ),
      ],
      topics: [
        for (final t in tp['topics'] as List)
          Topic(
            id: t['id'] as String,
            part: t['part'] as int,
            title: t['title'] as String,
            names: _names(t),
            facts: List<String>.from(t['facts'] as List),
            guide: List<String>.from(t['guide'] as List),
          ),
      ],
      questions: [
        for (final q in qs) Question.fromJson(q as Map<String, dynamic>),
      ],
      glossary: [
        for (final g in gl)
          GlossaryTerm(
            term: g['t'] as String,
            names: _names(g),
            def: g['d'] as String,
          ),
      ],
    );
  }

  final List<Part> parts;
  final List<Topic> topics;
  final List<Question> questions;
  final List<GlossaryTerm> glossary;

  /// The core bank: everything except the challenge tier.
  List<Question> get standard =>
      questions.where((q) => !q.hard).toList(growable: false);

  List<Question> get challenge =>
      questions.where((q) => q.hard).toList(growable: false);

  List<Question> get valuesPool =>
      questions.where((q) => q.isValues && !q.hard).toList(growable: false);

  List<Question> forTopic(String topic) =>
      questions.where((q) => q.topic == topic && !q.hard).toList(growable: false);

  List<Question> forPart(int part) =>
      questions.where((q) => q.part == part && !q.hard).toList(growable: false);

  List<Topic> topicsOf(int part) =>
      topics.where((t) => t.part == part).toList(growable: false);

  Question byId(String id) => questions.firstWhere((q) => q.id == id);
}
