import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/config/app_config.dart';
import '../../core/l10n/strings.dart';
import '../../core/services/ads_service.dart';
import '../../core/services/app_update_service.dart';
import '../../core/services/pro_gate.dart';
import '../../core/services/purchase_service.dart';
import '../../core/services/reminder_service.dart';
import '../../core/store/app_store.dart';
import '../../core/widgets/common.dart';

import '../../core/widgets/roidnet_settings_section.dart';
import '../../core/format.dart';
final _versionProvider = FutureProvider<String>(
  (ref) async => (await PackageInfo.fromPlatform()).version,
);

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L.of(context);
    final s = ref.watch(appProvider);
    final n = ref.read(appProvider.notifier);
    final cs = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final version = ref.watch(_versionProvider).value ?? '';
    final pro = ref.watch(proProvider);
    final canBuy = ref.read(proProvider.notifier).available;

    Widget section(List<Widget> children) => Card(
      child: Column(children: children),
    );

    return Scaffold(
      appBar: AppBar(title: Text(l('settings'))),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          section([
            ListTile(
              leading: const Icon(Icons.language),
              title: Text(l('language')),
              subtitle: Text(l('lang_note')),
              trailing: LanguageMenu(code: s.langCode, onChanged: n.setLang),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.star_rate_rounded),
              title: Text(l('rate_app')),
              onTap: () async {
                final r = InAppReview.instance;
                if (await r.isAvailable()) {
                  await r.requestReview();
                } else {
                  await openUrl(AppConfig.playStoreUrl);
                }
              },
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.mail_outline),
              title: Text(l('contact')),
              onTap: () => openUrl('mailto:${AppConfig.supportEmail}?subject=${Uri.encodeComponent(AppConfig.appNameEn)}'),
            ),
            const Divider(),
            Builder(
              builder: (ctx) => ListTile(
                leading: const Icon(Icons.ios_share),
                title: Text(l('share_app')),
                onTap: () async {
                  final box = ctx.findRenderObject() as RenderBox?;
                  await SharePlus.instance.share(
                    ShareParams(
                      text: l('share_text', {'url': AppConfig.playStoreUrl}),
                      sharePositionOrigin: box == null ? null : box.localToGlobal(Offset.zero) & box.size,
                    ),
                  );
                },
              ),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.apps),
              title: Text(l('more_apps')),
              onTap: () => openUrl(AppConfig.ourAppsUrl),
            ),
          ]),
          const SizedBox(height: 14),
          section([
            ListTile(
              leading: const Icon(Icons.dark_mode_outlined),
              title: Text(l('theme')),
              trailing: DropdownButton<String>(
                value: s.themeCode,
                underline: const SizedBox.shrink(),
                onChanged: (v) => n.setTheme(v ?? 'system'),
                items: [
                  DropdownMenuItem(value: 'system', child: Text(l('theme_system'))),
                  DropdownMenuItem(value: 'light', child: Text(l('theme_light'))),
                  DropdownMenuItem(value: 'dark', child: Text(l('theme_dark'))),
                ],
              ),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.format_size),
              title: Text(l('text_size')),
              subtitle: Slider(
                value: s.textScale,
                min: 0.9,
                max: 1.4,
                divisions: 5,
                onChanged: n.setTextScale,
              ),
            ),
            const Divider(),
            SwitchListTile(
              secondary: const Icon(Icons.volume_up_outlined),
              title: Text(l('auto_read')),
              value: s.autoRead && ref.watch(unlockedProvider),
              onChanged: (v) {
                if (requirePro(context, ref)) n.setAutoRead(v);
              },
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.flag_outlined),
              title: Text(l('daily_goal')),
              trailing: SegmentedButton<int>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: 5, label: Text('5')),
                  ButtonSegment(value: 10, label: Text('10')),
                  ButtonSegment(value: 20, label: Text('20')),
                ],
                selected: {s.dailyGoal},
                onSelectionChanged: (v) {
                  n.setDailyGoal(v.first);
                  if (s.reminderOn) {
                    ref.read(reminderServiceProvider).scheduleDaily(s.reminderMinutes, v.first, lang: s.langCode);
                  }
                },
              ),
            ),
            const Divider(),
            SwitchListTile(
              secondary: const Icon(Icons.notifications_outlined),
              title: Text(l('reminders')),
              value: s.reminderOn,
              onChanged: (v) async {
                final svc = ref.read(reminderServiceProvider);
                if (!v) {
                  n.setReminder(on: false);
                  await svc.cancel();
                  return;
                }
                if (!await svc.requestPermission()) return;
                n.setReminder(on: true);
                await svc.scheduleDaily(s.reminderMinutes, s.dailyGoal, lang: s.langCode);
              },
            ),
            if (s.reminderOn)
              ListTile(
                leading: const Icon(Icons.schedule),
                title: Text(l('reminder_time')),
                trailing: Text(TimeOfDay(hour: s.reminderMinutes ~/ 60, minute: s.reminderMinutes % 60).format(context)),
                onTap: () async {
                  final t = await showTimePicker(
                    context: context,
                    initialTime: TimeOfDay(hour: s.reminderMinutes ~/ 60, minute: s.reminderMinutes % 60),
                  );
                  if (t == null) return;
                  final m = t.hour * 60 + t.minute;
                  n.setReminder(on: true, minutes: m);
                  await ref.read(reminderServiceProvider).scheduleDaily(m, s.dailyGoal, lang: s.langCode);
                },
              ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.event),
              title: Text(l('test_date')),
              subtitle: Text(s.testDate == null ? l('not_set') : formatMaterialDate(context, s.testDate!)),
              trailing: s.testDate == null
                  ? null
                  : TextButton(onPressed: () => n.setTestDate(null), child: Text(l('clear'))),
              onTap: () async {
                final now = DateTime.now();
                final d = await showDatePicker(
                  context: context,
                  initialDate: s.testDate ?? now.add(const Duration(days: 30)),
                  firstDate: now,
                  lastDate: now.add(const Duration(days: 730)),
                );
                if (d != null) n.setTestDate(d);
              },
            ),
            const Divider(),
            ListTile(
              leading: Icon(Icons.delete_outline, color: cs.error),
              title: Text(l('reset')),
              onTap: () async {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (c) => AlertDialog(
                    content: Text(l('reset_confirm')),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(c, false), child: Text(l('cancel'))),
                      TextButton(onPressed: () => Navigator.pop(c, true), child: Text(l('delete'))),
                    ],
                  ),
                );
                if (ok == true) n.resetProgress();
              },
            ),
          ]),
          const SizedBox(height: 14),
          if (canBuy || adsConfigured) ...[
            section([
              if (canBuy)
                ListTile(
                  leading: const Icon(Icons.workspace_premium),
                  title: Text(l('remove_ads')),
                  subtitle: pro.isPro ? Text(l('pro_active')) : null,
                  onTap: pro.isPro ? null : () => context.push('/paywall'),
                ),
              if (canBuy) const Divider(),
              if (canBuy)
                ListTile(
                  leading: const Icon(Icons.restore),
                  title: Text(l('restore')),
                  onTap: () => ref.read(proProvider.notifier).restore(),
                ),
              if (canBuy && adsConfigured) const Divider(),
              if (adsConfigured)
                ListTile(
                  leading: const Icon(Icons.ads_click),
                  title: Text(l('privacy_choices')),
                  onTap: () => ref.read(adsGateProvider.notifier).showPrivacyOptions(),
                ),
            ]),
            const SizedBox(height: 14),
          ],
          section([
            ListTile(
              leading: const Icon(Icons.info_outline),
              title: Text(l('about_title')),
              onTap: () => context.push('/about'),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.system_update_alt),
              title: Text(l('check_update')),
              onTap: () => AppUpdateService.check(context, manual: true),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.privacy_tip_outlined),
              title: Text(l('privacy')),
              onTap: () => openUrl(AppConfig.privacyPolicyUrl),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.description_outlined),
              title: Text(l('terms')),
              onTap: () => openUrl(AppConfig.termsOfUseUrl),
            ),
          ]),
          const SizedBox(height: 14),
          Card(
            child: ListTile(
              leading: const Icon(Icons.code),
              title: Text(AppConfig.developerName, style: t.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
              subtitle: Text(version.isEmpty ? AppConfig.roidnetUrl : '${l('version', {'v': version})}  ·  roidnet.com'),
              onTap: () => openUrl(AppConfig.roidnetUrl),
            ),
          ),
          const SizedBox(height: 12),
          RoidnetSettingsSection(skip: {'apps', 'privacy', 'rate', 'share', 'terms'}),
        ],
      ),
    );
  }
}
