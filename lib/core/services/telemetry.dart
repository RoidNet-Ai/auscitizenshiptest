import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

/// Firebase Analytics and Crashlytics behind one switch. Without a Firebase
/// config file (local builds) init fails quietly and every call is a no-op.
class Telemetry {
  const Telemetry._();

  static bool _ready = false;

  static Future<void> init() async {
    try {
      await Firebase.initializeApp();
      await FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled(!kDebugMode);
      FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterFatalError;
      PlatformDispatcher.instance.onError = (error, stack) {
        FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
        return true;
      };
      _ready = true;
      await FirebaseAnalytics.instance.logAppOpen();
    } catch (e) {
      debugPrint('Firebase not configured, telemetry off: $e');
    }
  }

  static bool get ready => _ready;

  /// Events carry no personal data: counts, results and screen names only.
  static void event(String name, [Map<String, Object>? params]) {
    if (!_ready) return;
    FirebaseAnalytics.instance.logEvent(name: name, parameters: params);
  }
}
