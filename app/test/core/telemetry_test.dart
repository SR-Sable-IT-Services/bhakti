import 'package:bhakti/core/config/app_config.dart';
import 'package:bhakti/core/telemetry/firebase_telemetry.dart';
import 'package:bhakti/core/telemetry/telemetry.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

class _Rec implements Telemetry {
  final errors = <(Object, bool)>[];
  final events = <AppEvent>[];

  @override
  void recordError(Object error, StackTrace? stack, {bool fatal = false}) =>
      errors.add((error, fatal));

  @override
  void logEvent(AppEvent event, {Map<String, String> params = const {}}) =>
      events.add(event);

  bool? collection;

  @override
  Future<void> setCollectionEnabled({required bool enabled}) async =>
      collection = enabled;
}

void main() {
  test('uncaught Flutter errors reach telemetry as fatal', () {
    final original = FlutterError.onError;
    final presenter = FlutterError.presentError;
    addTearDown(() => FlutterError.onError = original);
    FlutterError.presentError = (_) {};
    addTearDown(() => FlutterError.presentError = presenter);
    final rec = _Rec();
    installErrorHandlers(rec);
    FlutterError.onError!(FlutterErrorDetails(exception: StateError('boom')));
    expect(rec.errors.single.$1, isA<StateError>());
    expect(rec.errors.single.$2, isTrue);
  });

  test('event names are a closed, personal-data-free set', () {
    expect(
      AppEvent.values.map((e) => e.name),
      unorderedEquals([
        'onboardingCompleted',
        'notificationOpened',
        'voicePlayed',
        'voiceUnavailable',
      ]),
    );
  });

  test('consent gate: nothing leaves the device without opt-in', () {
    final rec = _Rec();
    var on = false;
    final gated = ConsentGatedTelemetry(rec, isEnabled: () => on)
      ..logEvent(AppEvent.voicePlayed)
      ..recordError(StateError('x'), null);
    expect(rec.events, isEmpty);
    expect(rec.errors, isEmpty);
    on = true;
    gated
      ..logEvent(AppEvent.voicePlayed)
      ..recordError(StateError('x'), null);
    expect(rec.events, [AppEvent.voicePlayed]);
    expect(rec.errors, hasLength(1));
  });

  test('Firebase event names are snake_case', () {
    expect(AppEvent.values.map(FirebaseTelemetry.eventName), [
      'onboarding_completed',
      'notification_opened',
      'voice_played',
      'voice_unavailable',
    ]);
  });

  test('Firebase settings are all-or-nothing', () {
    expect(
      FirebaseSettings.fromValues(
        apiKey: 'k',
        appId: 'a',
        projectId: '',
        senderId: 's',
      ),
      isNull,
    );
    expect(
      FirebaseSettings.fromValues(
        apiKey: 'k',
        appId: 'a',
        projectId: 'p',
        senderId: 's',
      ),
      isNotNull,
    );
    expect(
      const AppConfig(flavor: Flavor.dev, apiBaseUrl: 'x').firebase,
      isNull,
    );
  });
}
