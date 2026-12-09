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
    this.privacyPolicyUrl = '',
    this.supportEmail = '',
    this.fullScreenReminder = true,
    this.premiumEnforced = false,
  });

  factory AppConfig.fromEnvironment() => AppConfig(
    flavor: Flavor.parse(const String.fromEnvironment('FLAVOR')),
    apiBaseUrl: const String.fromEnvironment(
      'API_BASE_URL',
      defaultValue: defaultApiBaseUrl,
    ),
    // Compile-time defines evaluate to '' here, which the lint mistakes for the
    // default.
    // ignore: avoid_redundant_argument_values
    privacyPolicyUrl: const String.fromEnvironment('PRIVACY_POLICY_URL'),
    // Compile-time defines evaluate to '' here, which the lint mistakes for the
    // default.
    // ignore: avoid_redundant_argument_values
    supportEmail: const String.fromEnvironment('SUPPORT_EMAIL'),
    // Compile-time define; the lint mistakes the default for a redundant value.
    // ignore: avoid_redundant_argument_values
    fullScreenReminder: const bool.fromEnvironment(
      'FULL_SCREEN_REMINDER',
      defaultValue: true,
    ),
    // Compile-time define; the lint mistakes the default for a redundant value.
    // ignore: avoid_redundant_argument_values
    premiumEnforced: const bool.fromEnvironment('PREMIUM_ENFORCED'),
    firebase: FirebaseSettings.fromValues(
      apiKey: const String.fromEnvironment('FIREBASE_API_KEY'),
      appId: const String.fromEnvironment('FIREBASE_APP_ID'),
      projectId: const String.fromEnvironment('FIREBASE_PROJECT_ID'),
      senderId: const String.fromEnvironment('FIREBASE_SENDER_ID'),
    ),
  );

  /// The backend every build talks to unless `API_BASE_URL` says otherwise.
  static const defaultApiBaseUrl = 'https://products.quantum-stack.com';

  final Flavor flavor;
  final String apiBaseUrl;

  /// Public privacy-policy page and feedback address; each row in About is
  /// hidden while its value is empty.
  final String privacyPolicyUrl;
  final String supportEmail;

  /// Whether the spoken morning reminder may open the app over the lock
  /// screen. Play restricts the permission behind it; the prod build turns it
  /// off (config/prod.json) and its manifest drops the permission, leaving a
  /// normal notification whose tap starts the voice.
  final bool fullScreenReminder;

  /// Whether premium features are locked for non-subscribers
  /// (features/premium/entitlements.dart). Off: everything is free.
  final bool premiumEnforced;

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
