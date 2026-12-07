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
  const AppConfig({required this.flavor, required this.apiBaseUrl});

  factory AppConfig.fromEnvironment() => AppConfig(
    flavor: Flavor.parse(const String.fromEnvironment('FLAVOR')),
    apiBaseUrl: const String.fromEnvironment('API_BASE_URL'),
  );

  final Flavor flavor;
  final String apiBaseUrl;

  bool get isProd => flavor == Flavor.prod;
}
