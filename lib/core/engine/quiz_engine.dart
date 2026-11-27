import 'dart:math';

import '../config/app_config.dart';
import '../data/models.dart';

/// Result of grading a full mock test with the real pass rules.
class Verdict {
  const Verdict({
    required this.correct,
    required this.total,
    required this.valuesCorrect,
    required this.valuesTotal,
  });

  final int correct;
  final int total;
  final int valuesCorrect;
  final int valuesTotal;

  bool get overallOk => correct >= AppConfig.examPassMark;
  bool get valuesOk => valuesCorrect == valuesTotal;
  bool get passed => overallOk && valuesOk;
}

class QuizEngine {
  const QuizEngine._();

  static List<QuizItem> items(Iterable<Question> qs, Random rng) =>
      [for (final q in qs) QuizItem.shuffled(q, rng)];

  /// 20 questions: 5 from the values pool and 15 from the rest, with at most
  /// three from any one topic so a mock test covers the whole book.
  static List<QuizItem> mockTest(Content c, Random rng) {
    final values = [...c.valuesPool]..shuffle(rng);
    final picked = <Question>[...values.take(AppConfig.examValuesQuestions)];
    final rest = c.questions.where((q) => !q.isValues).toList()..shuffle(rng);
    final perTopic = <String, int>{};
    for (final q in rest) {
      if (picked.length == AppConfig.examQuestions) break;
      final n = perTopic[q.topic] ?? 0;
      if (n >= 3) continue;
      perTopic[q.topic] = n + 1;
      picked.add(q);
    }
    picked.shuffle(rng);
    return items(picked, rng);
  }

  /// Five values questions for one Values Gate attempt.
  static List<QuizItem> valuesGate(Content c, Random rng) {
    final pool = [...c.valuesPool]..shuffle(rng);
    return items(pool.take(AppConfig.examValuesQuestions), rng);
  }

  static Verdict grade(List<QuizItem> items, List<int?> answers) {
    var correct = 0;
    var vTotal = 0;
    var vCorrect = 0;
    for (var i = 0; i < items.length; i++) {
      final ok = answers[i] == items[i].correctIndex;
      if (ok) correct++;
      if (items[i].question.isValues) {
        vTotal++;
        if (ok) vCorrect++;
      }
    }
    return Verdict(
      correct: correct,
      total: items.length,
      valuesCorrect: vCorrect,
      valuesTotal: vTotal,
    );
  }
}

/// Leitner spaced repetition. Box 0 is unseen; box 5 is mastered.
class Srs {
  const Srs._();

  static const int maxBox = 5;
  static const int masteredBox = 4;
  static const List<int> intervalDays = [0, 0, 1, 3, 7, 16];

  static int next(int box, {required bool correct}) =>
      correct ? (box + 1).clamp(1, maxBox) : 1;

  static DateTime due(DateTime now, int box) =>
      now.add(Duration(days: intervalDays[box]));
}
