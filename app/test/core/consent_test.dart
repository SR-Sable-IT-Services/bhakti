import 'package:bhakti/core/telemetry/consent.dart';
import 'package:bhakti/core/telemetry/telemetry.dart';
import 'package:bhakti/features/daily/data/daily_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Backend implements Telemetry {
  final events = <AppEvent>[];
  bool? collection;

  @override
  void recordError(Object error, StackTrace? stack, {bool fatal = false}) {}

  @override
  void logEvent(AppEvent event, {Map<String, String> params = const {}}) =>
      events.add(event);

  @override
  Future<void> setCollectionEnabled({required bool enabled}) async =>
      collection = enabled;
}

Future<(ProviderContainer, _Backend)> make([bool? stored]) async {
  SharedPreferences.setMockInitialValues({
    TelemetryConsent.prefsKey: ?stored,
  });
  final backend = _Backend();
  final c = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(
        await SharedPreferences.getInstance(),
      ),
      telemetryBackendProvider.overrideWithValue(backend),
    ],
  );
  addTearDown(c.dispose);
  return (c, backend);
}

void main() {
  test('default is off: events are dropped', () async {
    final (c, backend) = await make();
    expect(c.read(telemetryConsentProvider), isFalse);
    c.read(telemetryProvider).logEvent(AppEvent.voicePlayed);
    expect(backend.events, isEmpty);
  });

  test('opting in forwards events, enables the SDK and persists', () async {
    final (c, backend) = await make();
    await c.read(telemetryConsentProvider.notifier).set(enabled: true);
    c.read(telemetryProvider).logEvent(AppEvent.voicePlayed);
    expect(backend.events, [AppEvent.voicePlayed]);
    expect(backend.collection, isTrue);
    expect(
      c.read(sharedPreferencesProvider).getBool(TelemetryConsent.prefsKey),
      isTrue,
    );
  });

  test('opting out again stops events and disables the SDK', () async {
    final (c, backend) = await make(true);
    expect(c.read(telemetryConsentProvider), isTrue);
    await c.read(telemetryConsentProvider.notifier).set(enabled: false);
    c.read(telemetryProvider).logEvent(AppEvent.voicePlayed);
    expect(backend.events, isEmpty);
    expect(backend.collection, isFalse);
  });
}
