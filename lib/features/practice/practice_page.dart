import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/strings.dart';
import '../../core/services/purchase_service.dart';
import '../../core/store/app_store.dart';
import '../../core/widgets/common.dart';

class PracticePage extends ConsumerWidget {
  const PracticePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L.of(context);
    final s = ref.watch(appProvider);
    final now = ref.read(clockProvider)();
    final due = s.dueCount(now);
    final cs = Theme.of(context).colorScheme;
    final pro = ref.watch(unlockedProvider);
    final capped = !pro && s.mocksOn(now) >= 1;
    return Scaffold(
      appBar: AppBar(title: Text(l('practice'))),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          ActionTile(
            icon: Icons.timer,
            title: l('mock_test'),
            subtitle: capped ? l('mock_limit_title') : l('mock_sub'),
            accent: cs.secondaryContainer,
            onTap: () => context.push('/exam'),
          ),
          const SizedBox(height: 10),
          ActionTile(
            icon: Icons.shield,
            title: l('values_gate'),
            subtitle: l('values_gate_tag'),
            accent: cs.secondaryContainer,
            onTap: () => context.push('/gate'),
          ),
          const SizedBox(height: 10),
          ActionTile(
            icon: Icons.replay,
            title: l('review_due'),
            subtitle: due == 0 ? l('review_none') : l('review_sub', {'n': due}),
            onTap: due == 0 ? () {} : () => context.push('/quiz/review'),
          ),
          const SizedBox(height: 10),
          ActionTile(
            icon: Icons.bolt,
            title: l('all_questions'),
            subtitle: l('quick_sub'),
            onTap: () => context.push('/quiz/quick'),
          ),
          const SizedBox(height: 10),
          ActionTile(
            icon: Icons.report_problem_outlined,
            title: l('weak_spots'),
            subtitle: pro ? l('weak_sub') : '${l('pro_badge')} · ${l('weak_sub')}',
            onTap: () => context.push('/quiz/weak'),
          ),
          const SizedBox(height: 10),
          ActionTile(
            icon: Icons.local_fire_department,
            title: l('challenge'),
            subtitle: pro ? l('challenge_sub') : '${l('pro_badge')} · ${l('challenge_sub')}',
            onTap: () => context.push('/quiz/challenge'),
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
    );
  }
}
