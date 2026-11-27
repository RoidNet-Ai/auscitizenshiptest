import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config/app_config.dart';
import '../../core/config/iap_config.dart';
import '../../core/l10n/strings.dart';
import '../../core/services/purchase_service.dart';
import '../../core/store/app_store.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';

/// Decides when a paywall may appear. Onboarding shows one; later ones appear
/// after a Values Gate or mock test result, at most once per cooldown.
class PaywallTrigger {
  const PaywallTrigger._();

  static bool canShow(WidgetRef ref) {
    final pro = ref.read(proProvider);
    final notifier = ref.read(proProvider.notifier);
    if (!notifier.available || pro.isPro || pro.offers.standard.isEmpty) return false;
    final last = ref.read(appProvider).lastPaywallMs;
    final now = ref.read(clockProvider)().millisecondsSinceEpoch;
    return now - last >= IAPConfig.paywallCooldown.inMilliseconds;
  }

  static void maybe(WidgetRef ref, GoRouter router) {
    if (canShow(ref)) router.push('/paywall');
  }
}

class PaywallPage extends ConsumerStatefulWidget {
  const PaywallPage({super.key, this.welcome = false});

  final bool welcome;

  @override
  ConsumerState<PaywallPage> createState() => _PaywallPageState();
}

class _PaywallPageState extends ConsumerState<PaywallPage> {
  PassKind _picked = PassKind.month;

  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(appProvider.notifier).paywallShownNow());
  }

  void _close() {
    final n = ref.read(appProvider.notifier);
    final s = ref.read(appProvider);
    final offers = ref.read(proProvider).offers;
    final router = GoRouter.of(context);
    n.paywallClosed();
    if (!widget.welcome && !s.welcomeShown && offers.welcome.isNotEmpty && !ref.read(proProvider).isPro) {
      n.welcomeOfferShown();
      router.pushReplacement('/paywall?welcome=1');
      return;
    }
    router.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final st = ref.watch(proProvider);
    final cs = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final list = widget.welcome ? st.offers.welcome : st.offers.standard;
    ref.listen(proProvider.select((s) => s.isPro), (_, pro) {
      if (pro && mounted) context.pop();
    });
    final picked = list.where((o) => o.kind == _picked).firstOrNull ?? (list.isEmpty ? null : list.first);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (did, _) {
        if (!did) _close();
      },
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: IconButton(
                  tooltip: l('close'),
                  iconSize: 28,
                  icon: const Icon(Icons.close),
                  onPressed: _close,
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
                  children: [
                    Icon(Icons.workspace_premium, size: 56, color: AppColors.accentText(context)),
                    const SizedBox(height: 12),
                    if (widget.welcome) ...[
                      Tag(l('welcome_offer')),
                      const SizedBox(height: 10),
                    ],
                    Text(l(widget.welcome ? 'paywall_welcome_title' : 'paywall_title'), style: t.headlineMedium),
                    const SizedBox(height: 8),
                    Text(l('paywall_sub'), style: t.bodyLarge?.copyWith(color: cs.onSurfaceVariant)),
                    const SizedBox(height: 18),
                    for (final b in ['pw_b1', 'pw_b2', 'pw_b3'])
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          children: [
                            Icon(Icons.check_circle, size: 20, color: AppColors.good(context)),
                            const SizedBox(width: 10),
                            Expanded(child: Text(l(b), style: t.bodyLarge)),
                          ],
                        ),
                      ),
                    const SizedBox(height: 14),
                    if (st.loading && list.isEmpty)
                      const Center(child: CircularProgressIndicator())
                    else if (list.isEmpty)
                      Text(l('store_unavailable'), style: t.bodyMedium)
                    else
                      for (final o in list) ...[
                        _PlanCard(
                          offer: o,
                          selected: picked?.kind == o.kind,
                          onTap: () => setState(() => _picked = o.kind),
                        ),
                        const SizedBox(height: 10),
                      ],
                    if (st.issue == PurchaseIssue.failed)
                      Text(l('purchase_failed'), style: t.bodyMedium?.copyWith(color: AppColors.bad(context))),
                    if (st.restoredNothing)
                      Text(l('nothing_to_restore'), style: t.bodyMedium),
                    const SizedBox(height: 8),
                    Text(l('pw_terms'), style: t.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
                    const SizedBox(height: 8),
                    Wrap(
                      alignment: WrapAlignment.center,
                      children: [
                        TextButton(onPressed: () => openUrl(AppConfig.termsOfUseUrl), child: Text(l('terms'))),
                        TextButton(onPressed: () => openUrl(AppConfig.privacyPolicyUrl), child: Text(l('privacy'))),
                        TextButton(
                          onPressed: st.loading ? null : () => ref.read(proProvider.notifier).restore(),
                          child: Text(l('restore')),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
                child: FilledButton(
                  onPressed: picked == null || st.loading ? null : () => ref.read(proProvider.notifier).buy(picked),
                  child: st.loading
                      ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))
                      : Text(l('continue')),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({required this.offer, required this.selected, required this.onTap});

  final ProOffer offer;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final cs = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final (title, sub) = switch (offer.kind) {
      PassKind.week => (l('plan_week'), l('plan_week_sub')),
      PassKind.month => (
        l('plan_month'),
        offer.perWeek == null ? l('plan_month_sub') : l('plan_month_per_week', {'p': offer.perWeek!}),
      ),
      PassKind.lifetime => (l('plan_lifetime'), l('plan_lifetime_sub')),
    };
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? cs.primaryContainer : cs.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: selected ? cs.primary : cs.outlineVariant, width: selected ? 2 : 1),
        ),
        child: InkWell(
          customBorder: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Icon(selected ? Icons.radio_button_checked : Icons.radio_button_off, color: selected ? cs.primary : cs.outline),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(child: Text(title, style: t.titleMedium?.copyWith(fontWeight: FontWeight.w800))),
                          if (offer.kind == PassKind.month) ...[
                            const SizedBox(width: 8),
                            Tag(l('most_popular')),
                          ],
                        ],
                      ),
                      Text(sub, style: t.bodyMedium?.copyWith(color: cs.onSurfaceVariant)),
                    ],
                  ),
                ),
                Text(offer.price, style: t.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
