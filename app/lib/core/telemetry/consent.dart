import 'package:bhakti/core/telemetry/telemetry.dart';
import 'package:bhakti/features/daily/data/daily_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The real telemetry backend (Firebase when configured, else the debug
/// logger). Overridden in `main()`.
final telemetryBackendProvider = Provider<Telemetry>(
  (_) => const DebugTelemetry(),
);

/// Opt-in, off by default, stored on the device.
final telemetryConsentProvider = NotifierProvider<TelemetryConsent, bool>(
  TelemetryConsent.new,
);

class TelemetryConsent extends Notifier<bool> {
  static const prefsKey = 'telemetry_consent';

  @override
  bool build() =>
      ref.read(sharedPreferencesProvider).getBool(prefsKey) ?? false;

  Future<void> set({required bool enabled}) async {
    state = enabled;
    await ref.read(sharedPreferencesProvider).setBool(prefsKey, enabled);
    await ref
        .read(telemetryBackendProvider)
        .setCollectionEnabled(enabled: enabled);
  }
}

/// What the app uses: backend gated by the current consent.
final telemetryProvider = Provider<Telemetry>(
  (ref) => ConsentGatedTelemetry(
    ref.watch(telemetryBackendProvider),
    isEnabled: () => ref.read(telemetryConsentProvider),
  ),
);
