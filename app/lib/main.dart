import 'package:bhakti/app/app.dart';
import 'package:bhakti/core/config/app_config.dart';
import 'package:bhakti/core/telemetry/telemetry.dart';
import 'package:bhakti/features/daily/data/daily_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  installErrorHandlers(const DebugTelemetry());
  runApp(
    ProviderScope(
      overrides: [
        appConfigProvider.overrideWithValue(AppConfig.fromEnvironment()),
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
      child: const BhaktiApp(),
    ),
  );
}
