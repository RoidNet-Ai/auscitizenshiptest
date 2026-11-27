import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/strings.dart';
import '../../core/store/app_store.dart';
import '../../core/services/pro_gate.dart';
import '../../core/services/tts_service.dart';

class GlossaryPage extends ConsumerStatefulWidget {
  const GlossaryPage({super.key});

  @override
  ConsumerState<GlossaryPage> createState() => _GlossaryPageState();
}

class _GlossaryPageState extends ConsumerState<GlossaryPage> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final c = ref.watch(contentProvider).value;
    if (c == null) return const Scaffold();
    final lang = L.code(context);
    final q = _q.trim().toLowerCase();
    final list = c.glossary
        .where((g) => q.isEmpty || g.term.toLowerCase().contains(q) || g.def.toLowerCase().contains(q) || (g.meaning(lang)?.toLowerCase().contains(q) ?? false))
        .toList()
      ..sort((a, b) => a.term.compareTo(b.term));
    final cs = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(l('words'))),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
            child: SearchBar(
              hintText: l('search_words'),
              leading: const Icon(Icons.search),
              elevation: const WidgetStatePropertyAll(0),
              onChanged: (v) => setState(() => _q = v),
            ),
          ),
          Expanded(
            child: list.isEmpty
                ? Center(child: Text(l('no_results')))
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                    itemCount: list.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (_, i) {
                      final g = list[i];
                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Directionality(
                                      textDirection: TextDirection.ltr,
                                      child: Text(g.term, style: t.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: l('listen'),
                                    icon: const Icon(Icons.volume_up, size: 20),
                                    onPressed: () {
                                      if (requirePro(context, ref)) ref.read(ttsProvider).speak(g.term);
                                    },
                                  ),
                                ],
                              ),
                              Directionality(textDirection: TextDirection.ltr, child: Text(g.def, style: t.bodyMedium)),
                              if (g.meaning(lang) case final m?) ...[
                                const SizedBox(height: 8),
                                Text(m, style: t.bodyMedium?.copyWith(color: cs.onSurfaceVariant, fontFamily: lang == 'ar' ? 'Almarai' : null)),
                              ],
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
