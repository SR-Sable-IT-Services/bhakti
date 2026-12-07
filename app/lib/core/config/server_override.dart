import 'package:bhakti/core/config/app_config.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Prefs key for the API address a tester typed in a dev build.
const devServerKey = 'dev_api_base_url';

/// Whether [text] is a usable server address: http(s) with a host.
bool isValidServerUrl(String text) {
  final uri = Uri.tryParse(text.trim());
  return uri != null &&
      (uri.scheme == 'http' || uri.scheme == 'https') &&
      uri.host.isNotEmpty;
}

/// The API base URL to use: in the dev flavor a saved address wins over the
/// build-time one, so one APK can be pointed at a laptop on the same Wi-Fi.
/// Staging and prod always use their built-in address.
String effectiveApiBaseUrl(AppConfig config, SharedPreferences prefs) {
  if (config.flavor != Flavor.dev) return config.apiBaseUrl;
  final saved = prefs.getString(devServerKey)?.trim() ?? '';
  return isValidServerUrl(saved) ? saved : config.apiBaseUrl;
}
