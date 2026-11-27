import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/data/models.dart';
import '../../core/engine/quiz_engine.dart';
import '../../core/l10n/strings.dart';
import '../../core/services/tts_service.dart';
import '../../core/store/app_store.dart';
import '../../core/theme/app_theme.dart';
import '../../core/services/interstitial_service.dart';
import '../../core/services/pro_gate.dart';
import '../../core/services/purchase_service.dart';
import '../paywall/paywall_page.dart';
import 'question_view.dart';

/// Practice runner with instant feedback. [kind] is topic, quick, review,
/// weak or gate. The Values Gate ends on the first wrong answer.
class QuizPage extends ConsumerStatefulWidget {
  const QuizPage({super.key, required this.kind, this.arg});

  final String kind;
  final String? arg;

  @override
  ConsumerState<QuizPage> createState() => _QuizPageState();
}

class _QuizPageState extends ConsumerState<QuizPage> {
  late final List<QuizItem> _items;
  int _i = 0;
  int? _picked;
  bool _revealed = false;
  int _right = 0;
  bool _over = false;

  bool get _gate => widget.kind == 'gate';

  @override
  void initState() {
    super.initState();
    final c = ref.read(contentProvider).requireValue;
    final rng = ref.read(randomProvider);
    final s = ref.read(appProvider);
    final now = ref.read(clockProvider)();
    List<Question> pool;
    switch (widget.kind) {
      case 'gate':
        _items = QuizEngine.valuesGate(c, rng);
        return;
      case 'daily':
        _items = QuizEngine.items([QuizEngine.dailyQuestion(c, now)], rng);
        return;
      case 'challenge':
        pool = c.challenge;
      case 'topic':
        pool = c.forTopic(widget.arg ?? '');
      case 'review':
        pool = c.questions
            .where((q) => s.card(q.id).seen && s.card(q.id).dueMs <= now.millisecondsSinceEpoch)
            .toList();
      case 'weak':
        pool = c.questions
            .where((q) => s.card(q.id).wrong > 0 && !s.card(q.id).mastered)
            .toList();
      default:
        pool = [...c.standard]..shuffle(rng);
        pool = pool.take(10).toList();
    }
    pool = [...pool]..shuffle(rng);
    _items = QuizEngine.items(pool.take(widget.kind == 'topic' ? pool.length : 15), rng);
  }

  void _check() {
    final item = _items[_i];
    final ok = _picked == item.correctIndex;
    ref.read(appProvider.notifier).answer(item.question.id, correct: ok);
    if (ok) _right++;
    setState(() => _revealed = true);
  }

  void _next() {
    final wrong = _picked != _items[_i].correctIndex;
    final last = _i == _items.length - 1;
    if (widget.kind == 'daily') ref.read(appProvider.notifier).markDailyDone();
    if (_gate && (wrong || last)) {
      ref.read(appProvider.notifier).recordGateRun(perfect: !wrong && last);
      setState(() => _over = true);
      return;
    }
    if (last) {
      setState(() => _over = true);
      return;
    }
    setState(() {
      _i++;
      _picked = null;
      _revealed = false;
    });
    _autoRead();
  }

  void _autoRead() {
    if (ref.read(appProvider).autoRead && ref.read(unlockedProvider)) {
      ref.read(ttsProvider).speak(_items[_i].spokenText);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    if (_items.isEmpty) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(l('weak_none'))),
      );
    }
    if (_over) return _result(context, l);
    final cs = Theme.of(context).colorScheme;
    final item = _items[_i];
    return Scaffold(
      appBar: AppBar(
        title: Text(_gate ? l('values_gate') : widget.kind == 'daily' ? l('daily_q') : l('question_of', {'a': _i + 1, 'b': _items.length})),
        actions: [
          IconButton(
            tooltip: l('listen'),
            icon: const Icon(Icons.volume_up),
            onPressed: () {
              if (requirePro(context, ref)) ref.read(ttsProvider).speak(item.spokenText);
            },
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(6),
          child: LinearProgressIndicator(
            value: (_i + (_revealed ? 1 : 0)) / _items.length,
            minHeight: 6,
            backgroundColor: cs.outlineVariant,
            color: AppColors.brand(context),
          ),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  QuestionView(
                    item: item,
                    selected: _picked,
                    reveal: _revealed,
                    onSelect: (i) => setState(() => _picked = i),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: FilledButton(
                onPressed: _revealed ? _next : (_picked == null ? null : _check),
                child: Text(_revealed
                    ? (_i == _items.length - 1 || (_gate && _picked != item.correctIndex) ? l('finish') : l('next'))
                    : l('check')),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _result(BuildContext context, L l) {
    final t = Theme.of(context).textTheme;
    final perfect = _gate && _right == _items.length;
    final good = AppColors.good(context);
    final bad = AppColors.bad(context);
    final color = _gate ? (perfect ? good : bad) : AppColors.brand(context);
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(_gate ? (perfect ? Icons.lock_open : Icons.lock) : Icons.emoji_events, size: 72, color: color),
              const SizedBox(height: 16),
              Text(
                _gate ? l(perfect ? 'gate_perfect' : 'gate_failed') : l('score'),
                style: t.headlineMedium?.copyWith(color: color),
              ),
              const SizedBox(height: 10),
              Text(
                _gate
                    ? l(perfect ? 'gate_perfect_body' : 'gate_failed_body', {'n': _right})
                    : '$_right / ${_items.length}',
                textAlign: TextAlign.center,
                style: _gate ? t.bodyLarge : t.displaySmall,
              ),
              if (_gate)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(
                    l('streak_of', {'n': ref.watch(appProvider).gateStreak}),
                    style: t.titleMedium?.copyWith(color: AppColors.accentText(context), fontWeight: FontWeight.w800),
                  ),
                ),
              const Spacer(),
              if (_gate)
                FilledButton(onPressed: () => context.pushReplacement('/gate'), child: Text(l('try_again'))),
              const SizedBox(height: 10),
              OutlinedButton(
                onPressed: () {
                  final router = GoRouter.of(context);
                  router.pop();
                  ref.read(interstitialProvider).maybeShow();
                  if (_gate) PaywallTrigger.maybe(ref, router);
                },
                child: Text(l('done')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

