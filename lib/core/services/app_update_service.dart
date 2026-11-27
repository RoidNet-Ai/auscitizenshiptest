import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../config/app_config.dart';
import '../l10n/strings.dart';
import '../widgets/common.dart';
import 'telemetry.dart';

/// Remote update prompt. Reads (never writes) the shared Firestore document
/// `config/app_control`, keyed by package name or platform, for
/// latest_version, min_version, force_update and store_url.
class AppUpdateService {
  const AppUpdateService._();

  static bool _checked = false;

  /// Call once from the home screen after the first frame.
  static Future<void> check(BuildContext context, {bool manual = false}) async {
    if (!Telemetry.ready || (_checked && !manual)) return;
    _checked = true;
    final l = L.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final doc = await FirebaseFirestore.instance.collection('config').doc('app_control').get();
      final data = doc.data();
      final cfg = data == null ? null : _resolve(data);
      final latest = '${cfg?['latest_version'] ?? ''}'.trim();
      final current = (await PackageInfo.fromPlatform()).version;
      final needs = latest.isNotEmpty && isLower(current, latest);
      if (!needs) {
        if (manual) messenger.showSnackBar(SnackBar(content: Text(l('up_to_date'))));
        return;
      }
      final min = '${cfg?['min_version'] ?? ''}'.trim();
      final force = '${cfg?['force_update']}'.toLowerCase() == 'true' || (min.isNotEmpty && isLower(current, min));
      final isIos = defaultTargetPlatform == TargetPlatform.iOS;
      final url = '${cfg?['store_url_${isIos ? 'ios' : 'android'}'] ?? cfg?['store_url'] ?? (isIos ? AppConfig.appStoreUrl : AppConfig.playStoreUrl)}';
      if (!context.mounted) return;
      await showDialog<void>(
        context: context,
        barrierDismissible: !force,
        builder: (ctx) => PopScope(
          canPop: !force,
          child: AlertDialog(
            title: Text(l('update_title')),
            content: Text(l('update_msg', {'v': latest})),
            actions: [
              if (!force) TextButton(onPressed: () => Navigator.pop(ctx), child: Text(l('update_later'))),
              FilledButton(onPressed: () => openUrl(url), child: Text(l('update_now'))),
            ],
          ),
        ),
      );
    } catch (e) {
      debugPrint('Update check failed: $e');
      if (manual) messenger.showSnackBar(SnackBar(content: Text(l('up_to_date'))));
    }
  }

  static Map<String, dynamic> _resolve(Map<String, dynamic> data) {
    for (final k in [AppConfig.packageName.replaceAll('.', '_'), AppConfig.packageName, AppConfig.packageSuffix]) {
      if (data[k] is Map) return Map<String, dynamic>.from(data[k] as Map);
    }
    final key = defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android';
    return data[key] is Map ? {...data, ...Map<String, dynamic>.from(data[key] as Map)} : data;
  }

  @visibleForTesting
  static bool isLower(String current, String target) {
    List<int> parts(String v) => v.split('+').first.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    final a = parts(current), b = parts(target);
    for (var i = 0; i < (a.length > b.length ? a.length : b.length); i++) {
      final x = i < a.length ? a[i] : 0, y = i < b.length ? b[i] : 0;
      if (x != y) return x < y;
    }
    return false;
  }
}
