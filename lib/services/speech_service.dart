import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../core/platform_capabilities.dart';

/// Text-to-speech wrapper.
///
/// Linux has no implementation behind `flutter_tts`, so the service reports
/// itself unavailable there instead of throwing at call sites.
class SpeechService {
  SpeechService(this.capabilities);

  final PlatformCapabilities capabilities;
  final FlutterTts _tts = FlutterTts();

  bool _configured = false;
  bool _speaking = false;

  /// Stream of speaking state changes, for the play/stop button.
  final ValueNotifier<bool> speaking = ValueNotifier<bool>(false);

  bool get isAvailable => capabilities.supportsSpeech;

  bool get isSpeaking => _speaking;

  /// Configure language, rate and pitch.
  ///
  /// [languageCode] is a BCP-47 tag such as `en-US` or `zh-CN`.
  Future<void> configure({
    required String languageCode,
    required double rate,
    required double pitch,
  }) async {
    if (!isAvailable) return;
    try {
      await _tts.setLanguage(languageCode);
      // flutter_tts expects 0..1 on most platforms; clamp to stay safe.
      await _tts.setSpeechRate(rate.clamp(0.0, 1.0));
      await _tts.setPitch(pitch.clamp(0.5, 2.0));
      await _tts.setVolume(1.0);
      await _tts.awaitSpeakCompletion(true);

      _tts.setCompletionHandler(() {
        _speaking = false;
        speaking.value = false;
      });
      _tts.setCancelHandler(() {
        _speaking = false;
        speaking.value = false;
      });
      _tts.setErrorHandler((msg) {
        debugPrint('tts error: $msg');
        _speaking = false;
        speaking.value = false;
      });
      _configured = true;
    } catch (e) {
      debugPrint('tts configure failed: $e');
      _configured = false;
    }
  }

  /// Speak [text], interrupting anything already playing.
  Future<void> speak(String text) async {
    if (!isAvailable || text.trim().isEmpty) return;
    if (!_configured) {
      await configure(languageCode: 'en-US', rate: 0.5, pitch: 1.0);
    }
    try {
      await _tts.stop();
      _speaking = true;
      speaking.value = true;
      await _tts.speak(text);
    } catch (e) {
      debugPrint('tts speak failed: $e');
      _speaking = false;
      speaking.value = false;
    }
  }

  Future<void> stop() async {
    if (!isAvailable) return;
    try {
      await _tts.stop();
    } catch (e) {
      debugPrint('tts stop failed: $e');
    }
    _speaking = false;
    speaking.value = false;
  }

  /// Best-effort language tag for a locale.
  static String languageTagFor(String languageCode) =>
      languageCode == 'zh' ? 'zh-CN' : 'en-US';

  void dispose() {
    speaking.dispose();
  }
}
