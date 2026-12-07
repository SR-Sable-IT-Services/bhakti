import 'dart:async';

import 'package:bhakti/core/config/app_config.dart';
import 'package:bhakti/core/telemetry/telemetry.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

/// Crashlytics + Analytics. Collection starts disabled and is only enabled
/// once the user opts in (see [ConsentGatedTelemetry]).
class FirebaseTelemetry implements Telemetry {
  FirebaseTelemetry({
    FirebaseCrashlytics? crashlytics,
    FirebaseAnalytics? analytics,
  }) : _crashlytics = crashlytics ?? FirebaseCrashlytics.instance,
       _analytics = analytics ?? FirebaseAnalytics.instance;

  final FirebaseCrashlytics _crashlytics;
  final FirebaseAnalytics _analytics;

  /// `voicePlayed` -> `voice_played` (Firebase event-name style).
  static String eventName(AppEvent e) => e.name.replaceAllMapped(
    RegExp('[A-Z]'),
    (m) => '_${m[0]!.toLowerCase()}',
  );

  @override
  void recordError(Object error, StackTrace? stack, {bool fatal = false}) {
    unawaited_(_crashlytics.recordError(error, stack, fatal: fatal));
  }

  @override
  void logEvent(AppEvent event, {Map<String, String> params = const {}}) {
    unawaited_(
      _analytics.logEvent(
        name: eventName(event),
        parameters: params.isEmpty ? null : Map<String, Object>.of(params),
      ),
    );
  }

  @override
  Future<void> setCollectionEnabled({required bool enabled}) async {
    await _crashlytics.setCrashlyticsCollectionEnabled(enabled);
    await _analytics.setAnalyticsCollectionEnabled(enabled);
  }
}

void unawaited_(Future<void> f) {
  unawaited(f.catchError((Object e) => debugPrint('telemetry failed: $e')));
}

/// Initialises Firebase from the flavor's dart-define values and returns the
/// backend; falls back to the debug logger when Firebase is not configured
/// (empty values) or fails to start, so the app never depends on it.
Future<Telemetry> createTelemetryBackend(
  AppConfig config, {
  required bool consent,
}) async {
  final options = config.firebase;
  if (options == null) return const DebugTelemetry();
  try {
    await Firebase.initializeApp(
      options: FirebaseOptions(
        apiKey: options.apiKey,
        appId: options.appId,
        messagingSenderId: options.senderId,
        projectId: options.projectId,
      ),
    );
    final t = FirebaseTelemetry();
    await t.setCollectionEnabled(enabled: consent);
    return t;
  } on Object catch (e) {
    debugPrint('Firebase unavailable, using debug telemetry: $e');
    return const DebugTelemetry();
  }
}
