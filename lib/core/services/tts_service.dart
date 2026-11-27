import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// Read-aloud. The real citizenship test can read questions aloud, so practice
/// questions can be listened to as well.
class TtsService {
  TtsService() {
    _guard(_tts.setLanguage('en-AU'));
    _guard(_tts.setSpeechRate(0.45));
  }

  final FlutterTts _tts = FlutterTts();

  // Desktop and test platforms have no engine; read-aloud then does nothing.
  void _guard(Future<dynamic> f) {
    f.catchError((Object e) {
      if (e is! MissingPluginException) throw e;
    });
  }

  Future<void> speak(String text) async {
    try {
      await _tts.stop();
      await _tts.speak(text);
    } on MissingPluginException {
      // No engine on this platform.
    }
  }

  Future<void> stop() async {
    try {
      await _tts.stop();
    } on MissingPluginException {
      // No engine on this platform.
    }
  }
}

final ttsProvider = Provider<TtsService>((ref) {
  final tts = TtsService();
  ref.onDispose(tts.stop);
  return tts;
});
