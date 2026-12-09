import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// One spoken morning update to be scheduled.
@immutable
class SpeakEntry {
  const SpeakEntry({
    required this.date,
    required this.at,
    required this.text,
    required this.lang,
    required this.title,
    required this.waitForUnlock,
  });

  /// `YYYY-MM-DD`; also the identity of the entry (one per day).
  final String date;

  /// Local wall-clock time to start.
  final DateTime at;

  /// What is spoken.
  final String text;

  /// `mr` or `en`: the text-to-speech language.
  final String lang;

  /// Title of the small notification shown while the phone is speaking.
  final String title;

  /// False: speak at [at]. True: from [at], speak the first time the phone is
  /// unlocked (at once if it is already in use).
  final bool waitForUnlock;

  Map<String, Object> toMap() => {
    'date': date,
    'atMillis': at.millisecondsSinceEpoch,
    'text': text,
    'lang': lang,
    'title': title,
    'waitForUnlock': waitForUnlock,
  };

  @override
  bool operator ==(Object other) =>
      other is SpeakEntry &&
      other.date == date &&
      other.at == at &&
      other.text == text &&
      other.lang == lang &&
      other.title == title &&
      other.waitForUnlock == waitForUnlock;

  @override
  int get hashCode => Object.hash(date, at, text, lang, title, waitForUnlock);
}

/// Schedules the phone to speak without anyone tapping a notification.
abstract class MorningSpeaker {
  /// Replaces everything scheduled so far with [entries].
  Future<void> schedule(List<SpeakEntry> entries);

  /// Removes everything scheduled.
  Future<void> cancelAll();
}

/// The Android implementation (a method channel to the native service).
/// Anywhere else, or if the native side is missing, calls do nothing.
class ChannelMorningSpeaker implements MorningSpeaker {
  const ChannelMorningSpeaker();

  static const _channel = MethodChannel('com.sablesit.bhakti/speaker');

  @override
  Future<void> schedule(List<SpeakEntry> entries) async {
    try {
      await _channel.invokeMethod<void>('schedule', [
        for (final e in entries) e.toMap(),
      ]);
    } on MissingPluginException {
      // Not Android, or a build without the native part.
    }
  }

  @override
  Future<void> cancelAll() async {
    try {
      await _channel.invokeMethod<void>('cancelAll');
    } on MissingPluginException {
      // See above.
    }
  }
}
