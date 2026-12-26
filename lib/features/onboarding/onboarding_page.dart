import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/strings.dart';
import '../../core/widgets/common.dart';
import '../../core/store/app_store.dart';
import '../paywall/paywall_page.dart';
import '../../core/theme/app_theme.dart';
import '../../core/format.dart';

class OnboardingPage extends ConsumerStatefulWidget {
  const OnboardingPage({super.key});

  @override
  ConsumerState<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends ConsumerState<OnboardingPage> {
  final _ctl = PageController();
  int _page = 0;
  DateTime? _date;
  String _goal = '';

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: now.add(const Duration(days: 30)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 730)),
    );
    if (d != null) setState(() => _date = d);
  }

  void _finish() {
    ref.read(appProvider.notifier).finishOnboarding(testDate: _date, goal: _goal);
    final router = GoRouter.of(context);
    router.go('/home');
    // Full-screen paywall with a visible close button, once, after the value screens.
    WidgetsBinding.instance.addPostFrameCallback((_) => PaywallTrigger.maybe(ref, router));
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final s = ref.watch(appProvider);
    final cs = Theme.of(context).colorScheme;
    final pages = [
      (Icons.menu_book, l('onb_1_t'), l('onb_1_b')),
      (Icons.shield, l('onb_2_t'), l('onb_2_b')),
      (Icons.timer, l('onb_3_t'), l('onb_3_b')),
    ];
    final last = _page == pages.length + 1;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(child: Text(l('onb_title'), style: Theme.of(context).textTheme.titleMedium)),
                  LanguageMenu(code: s.langCode, onChanged: ref.read(appProvider.notifier).setLang),
                ],
              ),
              Expanded(
                child: PageView(
                  controller: _ctl,
                  onPageChanged: (i) => setState(() => _page = i),
                  children: [
                    for (final p in pages)
                      Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 120,
                            height: 120,
                            decoration: BoxDecoration(color: cs.primaryContainer, shape: BoxShape.circle),
                            child: Icon(p.$1, size: 56, color: cs.onPrimaryContainer),
                          ),
                          const SizedBox(height: 28),
                          Text(p.$2, textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineMedium),
                          const SizedBox(height: 12),
                          Text(p.$3, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: cs.onSurfaceVariant)),
                        ],
                      ),
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(l('onb_goal_q'), textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineSmall),
                        const SizedBox(height: 20),
                        for (final g in const ['first', 'refresh', 'learn'])
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: ChoiceChip(
                              label: Text(l('goal_$g')),
                              selected: _goal == g,
                              onSelected: (_) => setState(() => _goal = g),
                            ),
                          ),
                      ],
                    ),
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.event, size: 64, color: AppColors.brand(context)),
                        const SizedBox(height: 20),
                        Text(l('onb_date_q'), textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineSmall),
                        const SizedBox(height: 20),
                        OutlinedButton.icon(
                          onPressed: _pickDate,
                          icon: const Icon(Icons.calendar_month),
                          label: Text(_date == null ? l('set_test_date') : formatMaterialDate(context, _date!)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i <= pages.length + 1; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.all(4),
                      width: i == _page ? 24 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: i == _page ? cs.primary : cs.outlineVariant,
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: last
                    ? _finish
                    : () => _ctl.nextPage(duration: const Duration(milliseconds: 250), curve: Curves.easeOut),
                child: Text(last ? l('get_started') : l('next')),
              ),
              if (!last)
                TextButton(onPressed: _finish, child: Text(l('skip'))),
            ],
          ),
        ),
      ),
    );
  }
}
