import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The only analytics events the app may send. Adding one is a deliberate,
/// reviewable change; parameters are limited to non-personal values.
enum AppEvent {
  onboardingCompleted,
  notificationOpened,
  voicePlayed,
  voiceUnavailable,
}

/// Port for crash reporting and analytics. Never pass profile data (name,
/// birth details, rashi, city) through it.
abstract class Telemetry {
  void recordError(Object error, StackTrace? stack, {bool fatal = false});
  void logEvent(AppEvent event, {Map<String, String> params = const {}});
}

/// Used when no backend is configured (tests, local runs).
class NoopTelemetry implements Telemetry {
  const NoopTelemetry();

  @override
  void recordError(Object error, StackTrace? stack, {bool fatal = false}) {}

  @override
  void logEvent(AppEvent event, {Map<String, String> params = const {}}) {}
}

/// Prints to the debug console. The default until a Firebase project is
/// connected (see docs/RELEASE.md).
class DebugTelemetry implements Telemetry {
  const DebugTelemetry();

  @override
  void recordError(Object error, StackTrace? stack, {bool fatal = false}) =>
      debugPrint('[telemetry] ${fatal ? 'FATAL ' : ''}error: $error');

  @override
  void logEvent(AppEvent event, {Map<String, String> params = const {}}) =>
      debugPrint('[telemetry] event ${event.name} $params');
}

final telemetryProvider = Provider<Telemetry>((_) => const DebugTelemetry());

/// Routes uncaught Flutter and platform errors to [telemetry].
void installErrorHandlers(Telemetry telemetry) {
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    telemetry.recordError(details.exception, details.stack, fatal: true);
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    telemetry.recordError(error, stack, fatal: true);
    return true;
  };
}
