import 'package:flutter/foundation.dart';

/// Firebase is not configured in this app: it ships no google-services.json and
/// no GoogleService-Info.plist, so there is nothing to initialise. The call
/// stays, so every app reads the same way, and it does nothing.
class FirebaseService {
  FirebaseService._();

  static Future<void> init() async {
    debugPrint('FirebaseService: no Firebase project in this build, off');
  }
}
