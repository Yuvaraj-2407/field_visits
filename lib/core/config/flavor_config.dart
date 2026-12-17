enum Flavor { dev, prod }

/// Settings that change per build flavor.
///
/// Entry points: `lib/main_dev.dart`, `lib/main_prod.dart`.
/// `lib/main.dart` runs dev, so plain `flutter run` works.
class FlavorConfig {
  const FlavorConfig({
    required this.flavor,
    required this.appName,
    required this.apiBaseUrl,
    required this.mockFailureRate,
    required this.mockLatency,
  });

  /// Dev: the mock API fails often, so the retry flow is easy to see.
  const FlavorConfig.dev()
      : this(
          flavor: Flavor.dev,
          appName: 'Field Visits DEV',
          apiBaseUrl: 'https://dev.api.fieldvisits.example',
          mockFailureRate: 0.5,
          mockLatency: const Duration(milliseconds: 900),
        );

  /// Prod: same mock API (no real backend in this take-home) but a
  /// realistic failure rate.
  const FlavorConfig.prod()
      : this(
          flavor: Flavor.prod,
          appName: 'Field Visits',
          apiBaseUrl: 'https://api.fieldvisits.example',
          mockFailureRate: 0.15,
          mockLatency: const Duration(milliseconds: 600),
        );

  final Flavor flavor;
  final String appName;
  final String apiBaseUrl;

  /// Chance (0–1) that the mock API rejects an upload.
  final double mockFailureRate;
  final Duration mockLatency;

  bool get isDev => flavor == Flavor.dev;
}
