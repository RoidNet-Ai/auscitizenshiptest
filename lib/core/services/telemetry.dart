import 'package:flutter/foundation.dart';

/// Analytics and crash reporting are not configured in this app: it ships no
/// Firebase project, so there is nothing to report to. The calls stay, so every
/// app reads the same way, and they do nothing.
class Telemetry {
  Telemetry._();

  static Future<void> init() async {
    debugPrint('Telemetry: no Firebase project in this build, reporting off');
  }

  static bool get ready => false;

  static bool get enabled => false;

  static void log(String name, [Map<String, Object>? params]) {}

  static void _([Object? a, Object? b, Object? c]) {}
  static void event([Object? a, Object? b, Object? c]) {}
}
