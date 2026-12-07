import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_tts/flutter_tts.dart';

enum VoiceStatus { done, languageMissing, failed }

/// Where the spoken summary came from.
enum VoiceSource { server, device }

class VoiceResult {
  const VoiceResult(this.status, this.source);

  final VoiceStatus status;
  final VoiceSource source;
}

/// Port for speech, so screens are testable without the platform plugins.
abstract class VoiceService {
  /// Speaks the summary in [lang] and completes when finished. If the server
  /// supplied [audioUrl] it is played; otherwise (or if it cannot be played)
  /// [text] is read by the on-device voice.
  Future<VoiceResult> speak(
    String text, {
    required String lang,
    String? audioUrl,
  });
  Future<void> stop();
}

/// Plays an audio file from a URL; completes at the end, throws on failure.
abstract class AudioPlayback {
  Future<void> playUrl(String url);
  Future<void> stop();
}

class AudioplayersPlayback implements AudioPlayback {
  AudioplayersPlayback([AudioPlayer? player])
    : _player = player ?? AudioPlayer();

  final AudioPlayer _player;

  @override
  Future<void> playUrl(String url) async {
    final finished = _player.onPlayerStateChanged.firstWhere(
      (s) => s == PlayerState.completed || s == PlayerState.stopped,
    );
    await _player.play(UrlSource(url));
    await finished.timeout(const Duration(minutes: 3));
  }

  @override
  Future<void> stop() => _player.stop();
}

/// Reads text with the phone's own voice.
abstract class DeviceSpeaker {
  Future<VoiceStatus> speak(String text, {required String lang});
  Future<void> stop();
}

/// On-device text-to-speech. Marathi is never read with another language's
/// voice: if the phone has no Marathi voice the caller is told so.
class TtsVoiceService implements DeviceSpeaker {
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

/// Server audio first (when the server provides it), then the device voice.
class CompositeVoiceService implements VoiceService {
  CompositeVoiceService({required this.audio, required this.device});

  final AudioPlayback audio;
  final DeviceSpeaker device;
  bool _stopped = false;

  @override
  Future<VoiceResult> speak(
    String text, {
    required String lang,
    String? audioUrl,
  }) async {
    _stopped = false;
    if (audioUrl != null) {
      try {
        await audio.playUrl(audioUrl);
        return const VoiceResult(VoiceStatus.done, VoiceSource.server);
      } on Object {
        // Offline, expired or undecodable: fall through to the device voice,
        // unless the user pressed Stop.
        if (_stopped) {
          return const VoiceResult(VoiceStatus.done, VoiceSource.server);
        }
      }
    }
    return VoiceResult(
      await device.speak(text, lang: lang),
      VoiceSource.device,
    );
  }

  @override
  Future<void> stop() async {
    _stopped = true;
    await audio.stop();
    await device.stop();
  }
}
