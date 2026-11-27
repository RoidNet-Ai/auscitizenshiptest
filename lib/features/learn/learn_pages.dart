import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/strings.dart';
import '../../core/services/pro_gate.dart';
import '../../core/services/tts_service.dart';
import '../../core/store/app_store.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/topic_art.dart';

class PartPage extends ConsumerWidget {
  const PartPage({super.key, required this.part});

  final int part;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L.of(context);
    final lang = L.code(context);
    final c = ref.watch(contentProvider).value;
    final s = ref.watch(appProvider);
    if (c == null) return const Scaffold();
    final p = c.parts.firstWhere((e) => e.id == part);
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(l('part', {'n': part}))),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(p.titleIn(lang), style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 16),
          for (final tp in c.topicsOf(part)) ...[
            Builder(builder: (_) {
              final qs = c.forTopic(tp.id);
              final done = qs.where((q) => s.card(q.id).mastered).length;
              return Card(
                clipBehavior: Clip.antiAlias,
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  leading: TopicArt.topic(topicId: tp.id, part: part, size: 56),
                  title: Text(tp.titleIn(lang), style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text('${l('questions_n', {'n': qs.length})}  ·  ${l('part_progress', {'a': done, 'b': qs.length})}'),
                  trailing: Icon(done == qs.length && qs.isNotEmpty ? Icons.check_circle : Icons.chevron_right,
                      color: done == qs.length && qs.isNotEmpty ? AppColors.good(context) : cs.onSurfaceVariant),
                  onTap: () => context.push('/topic/${tp.id}'),
                ),
              );
            }),
            const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }
}

class TopicPage extends ConsumerWidget {
  const TopicPage({super.key, required this.topicId});

  final String topicId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L.of(context);
    final lang = L.code(context);
    final c = ref.watch(contentProvider).value;
    if (c == null) return const Scaffold();
    final index = c.topics.indexWhere((e) => e.id == topicId);
    final tp = c.topics[index];
    final next = index + 1 < c.topics.length ? c.topics[index + 1] : null;
    final read = ref.watch(appProvider.select((s) => s.guideRead.contains(topicId)));
    final cs = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    Widget heading(String key) => Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(l(key), style: t.titleMedium?.copyWith(color: AppColors.accentText(context), fontWeight: FontWeight.w800)),
    );
    return Scaffold(
      appBar: AppBar(
        title: Text(tp.titleIn(lang)),
        actions: [
          IconButton(
            tooltip: l('read_aloud'),
            icon: const Icon(Icons.volume_up),
            onPressed: () {
              if (requirePro(context, ref)) ref.read(ttsProvider).speak([...tp.guide, ...tp.facts].join(' '));
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(l('chapter_n', {'a': index + 1, 'b': c.topics.length}), style: t.labelLarge?.copyWith(color: cs.onSurfaceVariant)),
          const SizedBox(height: 12),
          heading('guide_summary'),
          for (final p in tp.guide) ...[
            Text(p, style: t.bodyLarge?.copyWith(height: 1.55)),
            const SizedBox(height: 12),
          ],
          const SizedBox(height: 8),
          heading('learn_cards'),
          for (var i = 0; i < tp.facts.length; i++) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CircleAvatar(
                      radius: 13,
                      backgroundColor: cs.primaryContainer,
                      child: Text('${i + 1}', style: t.labelMedium?.copyWith(color: cs.onPrimaryContainer, fontWeight: FontWeight.w800)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(child: Text(tp.facts[i], style: t.bodyLarge?.copyWith(height: 1.4))),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
          const SizedBox(height: 4),
          Text(l('guide_note'), style: t.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () => context.push('/quiz/topic?id=${tp.id}'),
            icon: const Icon(Icons.play_arrow),
            label: Text(l('quiz_topic')),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () => ref.read(appProvider.notifier).setGuideRead(tp.id, read: !read),
            icon: Icon(read ? Icons.check_circle : Icons.radio_button_unchecked),
            label: Text(l(read ? 'chapter_read' : 'mark_read')),
          ),
          if (next != null) ...[
            const SizedBox(height: 10),
            TextButton.icon(
              onPressed: () {
                ref.read(appProvider.notifier).setGuideRead(tp.id, read: true);
                context.pushReplacement('/topic/${next.id}');
              },
              icon: const Icon(Icons.arrow_forward),
              label: Text('${l('next_chapter')}: ${next.titleIn(lang)}'),
            ),
          ],
        ],
      ),
    );
  }
}
