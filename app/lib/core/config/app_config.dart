/// Build-time configuration, injected with
/// `--dart-define-from-file=config/<flavor>.json`. Never put secrets here.
enum Flavor {
  dev,
  staging,
  prod;

  static Flavor parse(String value) => Flavor.values.firstWhere(
    (f) => f.name == value,
    orElse: () => Flavor.dev,
  );
}

class AppConfig {
  const AppConfig({
    required this.flavor,
    required this.apiBaseUrl,
    this.firebase,
  });

  factory AppConfig.fromEnvironment() => AppConfig(
    flavor: Flavor.parse(const String.fromEnvironment('FLAVOR')),
    apiBaseUrl: const String.fromEnvironment('API_BASE_URL'),
    firebase: FirebaseSettings.fromValues(
      apiKey: const String.fromEnvironment('FIREBASE_API_KEY'),
      appId: const String.fromEnvironment('FIREBASE_APP_ID'),
      projectId: const String.fromEnvironment('FIREBASE_PROJECT_ID'),
      senderId: const String.fromEnvironment('FIREBASE_SENDER_ID'),
    ),
  );

  final Flavor flavor;
  final String apiBaseUrl;

  /// Null when Firebase is not configured for this flavor.
  final FirebaseSettings? firebase;

  bool get isProd => flavor == Flavor.prod;
}

/// Firebase client identifiers (public by design, not secrets), supplied per
/// flavor via `--dart-define-from-file`.
class FirebaseSettings {
  const FirebaseSettings({
    required this.apiKey,
    required this.appId,
    required this.projectId,
    required this.senderId,
  });

  static FirebaseSettings? fromValues({
    required String apiKey,
    required String appId,
    required String projectId,
    required String senderId,
  }) => [apiKey, appId, projectId, senderId].any((v) => v.isEmpty)
      ? null
      : FirebaseSettings(
          apiKey: apiKey,
          appId: appId,
          projectId: projectId,
          senderId: senderId,
        );

  final String apiKey;
  final String appId;
  final String projectId;
  final String senderId;
}
