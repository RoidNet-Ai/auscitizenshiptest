import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/strings.dart';
import '../../core/store/app_store.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';

class ProgressPage extends ConsumerWidget {
  const ProgressPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L.of(context);
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final c = ref.watch(contentProvider).value;
    final s = ref.watch(appProvider);
    if (c == null) return const Scaffold();
    final now = ref.read(clockProvider)();
    final cs = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final mocks = s.mocks.reversed.take(8).toList();
    return Scaffold(
      appBar: AppBar(title: Text(l('progress'))),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Row(
            children: [
              Expanded(
                child: _Stat(icon: Icons.local_fire_department, label: l('study_streak'), value: l('days_n', {'n': s.streakDays(now)})),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _Stat(icon: Icons.shield, label: l('values_streak'), value: l('streak_of', {'n': s.gateStreak})),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text(l('by_part'), style: t.titleLarge),
          const SizedBox(height: 10),
          for (final p in c.parts) ...[
            Builder(builder: (_) {
              final qs = c.forPart(p.id);
              final seen = qs.where((q) => s.card(q.id).seen).length;
              final done = qs.where((q) => s.card(q.id).mastered).length;
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${l('part', {'n': p.id})}: ${ar ? p.titleAr : p.title}', style: t.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Stack(
                          children: [
                            LinearProgressIndicator(value: seen / qs.length, minHeight: 10, backgroundColor: cs.outlineVariant, color: cs.primaryContainer),
                            LinearProgressIndicator(value: done / qs.length, minHeight: 10, backgroundColor: Colors.transparent, color: AppColors.brand(context)),
                          ],
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(l('part_progress', {'a': done, 'b': qs.length}), style: t.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
                    ],
                  ),
                ),
              );
            }),
            const SizedBox(height: 8),
          ],
          const SizedBox(height: 12),
          Text(l('recent_mocks'), style: t.titleLarge),
          const SizedBox(height: 10),
          if (mocks.isEmpty) Text(l('no_mocks'), style: t.bodyMedium?.copyWith(color: cs.onSurfaceVariant)),
          for (final m in mocks)
            Card(
              child: ListTile(
                leading: Icon(m.passed ? Icons.check_circle : Icons.cancel, color: m.passed ? AppColors.good(context) : AppColors.bad(context)),
                title: Text('${m.correct}/${m.total}  ·  ${l('values_tag')} ${m.valuesCorrect}/${m.valuesTotal}'),
                subtitle: Text(MaterialLocalizations.of(context).formatMediumDate(m.date)),
                trailing: Tag(l(m.passed ? 'passed' : 'not_passed'), bg: m.passed ? null : cs.surfaceContainerHigh, fg: m.passed ? null : cs.onSurface),
              ),
            ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: AppColors.accentText(context)),
            const SizedBox(height: 8),
            Text(value, style: t.titleLarge),
            Text(label, style: t.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
          ],
        ),
      ),
    );
  }
}
