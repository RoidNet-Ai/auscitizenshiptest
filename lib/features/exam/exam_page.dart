import 'dart:async';

import '../../core/services/telemetry.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config/app_config.dart';
import '../../core/data/models.dart';
import '../../core/engine/quiz_engine.dart';
import '../../core/l10n/strings.dart';
import '../../core/services/tts_service.dart';
import '../../core/store/app_store.dart';
import '../../core/theme/app_theme.dart';
import '../../core/services/interstitial_service.dart';
import '../../core/services/pro_gate.dart';
import '../../core/services/purchase_service.dart';
import 'package:in_app_review/in_app_review.dart';
import '../paywall/paywall_page.dart';
import '../quiz/question_view.dart';

/// Real-format mock test: 20 questions, 45 minutes, no feedback until the end.
class ExamPage extends ConsumerStatefulWidget {
  const ExamPage({super.key});

  @override
  ConsumerState<ExamPage> createState() => _ExamPageState();
}

class _ExamPageState extends ConsumerState<ExamPage> {
  List<QuizItem>? _items;
  late List<int?> _answers;
  int _i = 0;
  Timer? _timer;
  int _left = AppConfig.examMinutes * 60;
  Verdict? _verdict;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _begin() {
    // Content can be missing when this route is built - a deep link, a
    // notification or route restoration - and requireValue would throw. The
    // start control stays on the intro until the content is here.
    final c = ref.read(contentProvider).value;
    if (c == null) return;
    final items = QuizEngine.mockTest(
      c,
      ref.read(randomProvider),
      recent: ref.read(appProvider).recentMockIds.toSet(),
    );
    setState(() {
      _items = items;
      _answers = List<int?>.filled(items.length, null);
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_left <= 1) {
        _submit();
      } else {
        setState(() => _left--);
      }
    });
  }

  void _submit() {
    _timer?.cancel();
    final items = _items!;
    final n = ref.read(appProvider.notifier);
    for (var i = 0; i < items.length; i++) {
      n.answer(items[i].question.id, correct: _answers[i] == items[i].correctIndex);
    }
    final v = QuizEngine.grade(items, _answers);
    n.recordMock(v, [for (final i in items) i.question.id]);
    Telemetry.event('mock_completed', {'correct': v.correct, 'passed': v.passed ? 1 : 0, 'values_ok': v.valuesOk ? 1 : 0});
    setState(() => _verdict = v);
    if (v.passed && !ref.read(appProvider).reviewAsked) {
      n.markReviewAsked();
      Future<void>.delayed(const Duration(seconds: 2), () async {
        final r = InAppReview.instance;
        if (await r.isAvailable()) await r.requestReview();
      });
    }
  }

  Future<void> _confirmFinish() async {
    final l = L.of(context);
    final open = _answers.where((a) => a == null).length;
    final ok = open == 0 ||
        await showDialog<bool>(
              context: context,
              builder: (c) => AlertDialog(
                title: Text(l('finish_test')),
                content: Text(l('unanswered_n', {'n': open})),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(c, false), child: Text(l('keep_going'))),
                  TextButton(onPressed: () => Navigator.pop(c, true), child: Text(l('submit'))),
                ],
              ),
            ) ==
            true;
    if (ok) _submit();
  }

  String get _clock {
    final m = (_left ~/ 60).toString().padLeft(2, '0');
    final s = (_left % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    if (_items == null) return _intro(context, l);
    if (_verdict != null) {
      return ExamResultsView(
        verdict: _verdict!,
        items: _items!,
        answers: _answers,
        onRetry: () => context.pushReplacement('/exam'),
        onDone: () {
          final router = GoRouter.of(context);
          router.pop();
          ref.read(interstitialProvider).maybeShow();
          PaywallTrigger.maybe(ref, router);
        },
      );
    }
    final items = _items!;
    final cs = Theme.of(context).colorScheme;
    final item = items[_i];
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmFinish();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(l('question_of', {'a': _i + 1, 'b': items.length})),
          actions: [
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text(
                  _clock,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: _left < 300 ? AppColors.bad(context) : cs.onSurface,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ),
            IconButton(
              tooltip: l('listen'),
              icon: const Icon(Icons.volume_up),
              onPressed: () {
                if (requirePro(context, ref)) ref.read(ttsProvider).speak(item.spokenText);
              },
            ),
          ],
        ),
        body: SafeArea(
          child: Column(
            children: [
              SizedBox(
                height: 48,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 6),
                  itemBuilder: (_, i) => InkWell(
                    onTap: () => setState(() => _i = i),
                    borderRadius: BorderRadius.circular(99),
                    child: Container(
                      width: 32,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: i == _i
                            ? cs.primary
                            : _answers[i] != null
                                ? cs.primaryContainer
                                : cs.surfaceContainerHigh,
                      ),
                      child: Text(
                        '${i + 1}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: i == _i ? cs.onPrimary : cs.onSurface,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    QuestionView(
                      item: item,
                      selected: _answers[_i],
                      reveal: false,
                      onSelect: (v) => setState(() => _answers[_i] = v),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                child: Row(
                  children: [
                    if (_i > 0)
                      Expanded(
                        child: OutlinedButton(onPressed: () => setState(() => _i--), child: Text(l('back'))),
                      ),
                    if (_i > 0) const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        onPressed: _i == items.length - 1 ? _confirmFinish : () => setState(() => _i++),
                        child: Text(_i == items.length - 1 ? l('finish') : l('next')),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _intro(BuildContext context, L l) {
    final t = Theme.of(context).textTheme;
    final now = ref.read(clockProvider)();
    final capped = !ref.watch(unlockedProvider) && ref.watch(appProvider).mocksOn(now) >= 1;
    if (capped) {
      return Scaffold(
        appBar: AppBar(title: Text(l('mock_test'))),
        body: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Spacer(),
              Icon(Icons.lock_clock, size: 72, color: AppColors.accentText(context)),
              const SizedBox(height: 16),
              Text(l('mock_limit_title'), textAlign: TextAlign.center, style: t.headlineSmall),
              const SizedBox(height: 12),
              Text(l('mock_limit_body'), textAlign: TextAlign.center, style: t.bodyLarge),
              const Spacer(),
              FilledButton(onPressed: () => context.push('/paywall'), child: Text(l('unlock_pro'))),
              const SizedBox(height: 10),
              OutlinedButton(onPressed: () => context.go('/practice'), child: Text(l('back'))),
            ],
          ),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text(l('mock_test'))),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const Spacer(),
            Icon(Icons.timer, size: 72, color: AppColors.brand(context)),
            const SizedBox(height: 16),
            Text(l('exam_rules'), style: t.headlineMedium),
            const SizedBox(height: 12),
            Text(l('rules_text'), textAlign: TextAlign.center, style: t.bodyLarge),
            const Spacer(),
            FilledButton(onPressed: _begin, child: Text(l('begin'))),
          ],
        ),
      ),
    );
  }
}

/// Result page of a mock test. Public so store screenshots can render it.
class ExamResultsView extends StatelessWidget {
  const ExamResultsView({
    super.key,
    required this.verdict,
    required this.items,
    required this.answers,
    required this.onRetry,
    required this.onDone,
  });

  final Verdict verdict;
  final List<QuizItem> items;
  final List<int?> answers;
  final VoidCallback onRetry;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final v = verdict;
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final color = v.passed ? AppColors.good(context) : AppColors.bad(context);
    final why = v.passed
        ? l('pass_body')
        : !v.overallOk && !v.valuesOk
            ? l('why_failed_both')
            : !v.valuesOk
                ? l('why_failed_values')
                : l('why_failed_overall', {'n': AppConfig.examPassMark});
    return Scaffold(
      appBar: AppBar(title: Text(l('mock_test'))),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Icon(v.passed ? Icons.verified : Icons.cancel, size: 64, color: color),
                  const SizedBox(height: 8),
                  Text(l(v.passed ? 'passed' : 'not_passed'), style: t.headlineMedium?.copyWith(color: color)),
                  const SizedBox(height: 12),
                  Text(l('overall_line', {'a': v.correct, 'b': v.total, 'c': AppConfig.examPassMark}), style: t.titleMedium),
                  Text(l('values_line', {'a': v.valuesCorrect, 'b': v.valuesTotal}), style: t.titleMedium),
                  const SizedBox(height: 10),
                  Text(why, textAlign: TextAlign.center, style: t.bodyMedium?.copyWith(color: cs.onSurfaceVariant)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(l('review_answers'), style: t.titleLarge),
          const SizedBox(height: 10),
          for (var i = 0; i < items.length; i++) ...[
            _ReviewTile(index: i, item: items[i], answer: answers[i]),
            const SizedBox(height: 8),
          ],
          const SizedBox(height: 8),
          FilledButton(
            onPressed: onRetry,
            child: Text(l('try_again')),
          ),
          const SizedBox(height: 10),
          OutlinedButton(onPressed: onDone, child: Text(l('done'))),
        ],
      ),
    );
  }
}

class _ReviewTile extends StatelessWidget {
  const _ReviewTile({required this.index, required this.item, required this.answer});

  final int index;
  final QuizItem item;
  final int? answer;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final ok = answer == item.correctIndex;
    final c = ok ? AppColors.good(context) : AppColors.bad(context);
    final t = Theme.of(context).textTheme;
    return Card(
      child: ExpansionTile(
        shape: const Border(),
        collapsedShape: const Border(),
        leading: Icon(ok ? Icons.check_circle : Icons.cancel, color: c),
        title: Directionality(
          textDirection: TextDirection.ltr,
          child: Text('${index + 1}. ${item.question.text}', maxLines: 2, overflow: TextOverflow.ellipsis, style: t.bodyMedium),
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Directionality(
            textDirection: TextDirection.ltr,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${l('your_answer')}: ${answer == null ? l('no_answer') : item.options[answer!]}', style: t.bodyMedium?.copyWith(color: ok ? null : c)),
                const SizedBox(height: 4),
                Text('${l('right_answer')}: ${item.options[item.correctIndex]}', style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Text(item.question.why, style: t.bodySmall),
                const SizedBox(height: 4),
                Text(l('source', {'n': item.question.page}), style: t.labelSmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
