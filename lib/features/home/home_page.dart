import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/data/models.dart';
import '../../core/l10n/strings.dart';
import '../../core/store/app_store.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L.of(context);
    final s = ref.watch(appProvider);
    final content = ref.watch(contentProvider).value;
    if (content == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    final now = ref.read(clockProvider)();
    final cs = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final total = content.questions.length;
    final mastery = s.masteredCount / total;
    final passes = s.mocks.where((m) => m.passed).length;
    final days = s.testDate == null
        ? null
        : DateTime(s.testDate!.year, s.testDate!.month, s.testDate!.day)
            .difference(DateTime(now.year, now.month, now.day))
            .inDays;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          children: [
            Text(l('journey_title'), style: t.headlineMedium),
            const SizedBox(height: 14),
            Card(
              color: AppColors.teal,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l('readiness'),
                      style: t.labelLarge?.copyWith(color: AppColors.goldText, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      l('mastered_of', {'a': s.masteredCount, 'b': total}),
                      style: t.titleMedium?.copyWith(color: Colors.white),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _HeroGauge(value: mastery, label: '${(mastery * 100).round()}%', caption: l('mastery')),
                        _HeroGauge(value: (s.gateStreak / 3), label: '${s.gateStreak}/3', caption: l('values_streak')),
                        _HeroGauge(value: (passes / 3), label: '$passes', caption: l('mock_passes')),
                      ],
                    ),
                    const SizedBox(height: 14),
                    if (days != null)
                      Text(
                        days <= 0 ? l('test_today') : l('days_to_test', {'n': days}),
                        style: t.titleSmall?.copyWith(color: Colors.white, fontWeight: FontWeight.w700),
                      )
                    else
                      TextButton.icon(
                        onPressed: () async {
                          final d = await showDatePicker(
                            context: context,
                            initialDate: now.add(const Duration(days: 30)),
                            firstDate: now,
                            lastDate: now.add(const Duration(days: 730)),
                          );
                          if (d != null) ref.read(appProvider.notifier).setTestDate(d);
                        },
                        icon: const Icon(Icons.event, color: AppColors.goldText),
                        label: Text(l('set_test_date'), style: const TextStyle(color: AppColors.goldText)),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            _GateCard(streak: s.gateStreak),
            const SizedBox(height: 20),
            for (final p in content.parts) ...[
              _PartStation(part: p, content: content, state: s),
              const SizedBox(height: 10),
            ],
            const SizedBox(height: 10),
            ActionTile(
              icon: Icons.timer,
              title: l('mock_test'),
              subtitle: l('mock_sub'),
              accent: cs.secondaryContainer,
              onTap: () => context.push('/exam'),
            ),
            const SizedBox(height: 10),
            ActionTile(
              icon: Icons.flag,
              title: l('test_day'),
              subtitle: l('td_format'),
              onTap: () => context.push('/testday'),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroGauge extends StatelessWidget {
  const _HeroGauge({required this.value, required this.label, required this.caption});

  final double value;
  final String label;
  final String caption;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 92,
    child: Theme(
      data: Theme.of(context).copyWith(
        colorScheme: Theme.of(context).colorScheme.copyWith(
          onSurface: Colors.white,
          onSurfaceVariant: const Color(0xFFD4ECEF),
          outlineVariant: const Color(0xFF2E7683),
        ),
        textTheme: Theme.of(context).textTheme.apply(bodyColor: Colors.white, displayColor: Colors.white),
      ),
      child: Gauge(value: value, label: label, caption: caption, size: 84, color: AppColors.gold),
    ),
  );
}

class _GateCard extends StatelessWidget {
  const _GateCard({required this.streak});

  final int streak;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final t = Theme.of(context).textTheme;
    return Card(
      color: AppColors.gold,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => context.push('/gate'),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              const Icon(Icons.shield, size: 40, color: Color(0xFF2A1C00)),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l('values_gate'), style: t.titleLarge?.copyWith(color: const Color(0xFF2A1C00))),
                    const SizedBox(height: 2),
                    Text(
                      l('values_gate_tag'),
                      style: t.bodyMedium?.copyWith(color: const Color(0xFF2A1C00), fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l('values_gate_goal'),
                      style: t.bodySmall?.copyWith(color: const Color(0xFF2A1C00)),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward, color: Color(0xFF2A1C00)),
            ],
          ),
        ),
      ),
    );
  }
}

class _PartStation extends StatelessWidget {
  const _PartStation({required this.part, required this.content, required this.state});

  final Part part;
  final Content content;
  final AppState state;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final cs = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final qs = content.forPart(part.id);
    final done = qs.where((q) => state.card(q.id).mastered).length;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push('/part/${part.id}'),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: cs.primaryContainer,
                child: Text('${part.id}', style: t.titleMedium?.copyWith(fontWeight: FontWeight.w800, color: cs.onPrimaryContainer)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(ar ? part.titleAr : part.title, style: t.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: done / qs.length,
                        minHeight: 8,
                        backgroundColor: cs.outlineVariant,
                        color: AppColors.brand(context),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      l('part_progress', {'a': done, 'b': qs.length}),
                      style: t.bodySmall?.copyWith(color: cs.onSurfaceVariant),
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
}
