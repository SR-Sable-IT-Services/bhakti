import 'package:flutter_tts/flutter_tts.dart';

enum VoiceStatus { done, languageMissing, failed }

/// Port for speech, so screens are testable without the platform plugin.
abstract class VoiceService {
  /// Speaks [text] in [lang] (`mr`/`en`) and completes when finished.
  Future<VoiceStatus> speak(String text, {required String lang});
  Future<void> stop();
}

/// On-device text-to-speech. Marathi is never read with another language's
/// voice: if the phone has no Marathi voice the caller is told so.
class TtsVoiceService implements VoiceService {
  TtsVoiceService([FlutterTts? tts]) : _tts = tts ?? FlutterTts();

  final FlutterTts _tts;

  static String _locale(String lang) => lang == 'mr' ? 'mr-IN' : 'en-IN';

  @override
  Future<VoiceStatus> speak(String text, {required String lang}) async {
    try {
      final locale = _locale(lang);
      final available = await _tts.isLanguageAvailable(locale);
      if (available != true && available != 1) {
        return VoiceStatus.languageMissing;
      }
      await _tts.setLanguage(locale);
      await _tts.setSpeechRate(0.45);
      await _tts.awaitSpeakCompletion(true);
      await _tts.speak(text);
      return VoiceStatus.done;
    } on Object {
      return VoiceStatus.failed;
    }
  }

  @override
  Future<void> stop() async {
    try {
      await _tts.stop();
    } on Object {
      // Nothing to stop.
    }
  }
}
