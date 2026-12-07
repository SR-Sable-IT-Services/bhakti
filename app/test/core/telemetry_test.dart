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
}
