import 'package:bhakti/app/app.dart';
import 'package:bhakti/core/config/app_config.dart';
import 'package:bhakti/core/telemetry/consent.dart';
import 'package:bhakti/core/telemetry/firebase_telemetry.dart';
import 'package:bhakti/core/telemetry/telemetry.dart';
import 'package:bhakti/features/daily/data/daily_providers.dart';
import 'package:bhakti/features/notifications/background/background_scheduler.dart';
import 'package:bhakti/features/premium/entitlements.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final config = AppConfig.fromEnvironment();
  final backend = await createTelemetryBackend(
    config,
    consent: prefs.getBool(TelemetryConsent.prefsKey) ?? false,
  );
  try {
    await WorkmanagerRefresher.initialize();
  } on Object catch (e) {
    debugPrint('Background work unavailable: $e');
  }
  final container = ProviderContainer(
    overrides: [
      appConfigProvider.overrideWithValue(config),
      premiumEnforcedProvider.overrideWithValue(config.premiumEnforced),
      sharedPreferencesProvider.overrideWithValue(prefs),
      telemetryBackendProvider.overrideWithValue(backend),
    ],
  );
  installErrorHandlers(container.read(telemetryProvider));
  runApp(
    UncontrolledProviderScope(container: container, child: const BhaktiApp()),
  );
}
