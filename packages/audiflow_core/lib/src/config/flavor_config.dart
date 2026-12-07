/// Flavor configuration for different build environments
enum Flavor { dev, stg, prod }

/// Configuration for different flavors
class FlavorConfig {
  FlavorConfig._({
    required this.flavor,
    required this.name,
    required this.apiBaseUrl,
    required this.presetConfigBaseUrl,
    required this.enableAnalytics,
    required this.enableCrashReporting,
    required this.enableHttpTracing,
  });

  final Flavor flavor;
  final String name;
  final String apiBaseUrl;
  final String presetConfigBaseUrl;
  final bool enableAnalytics;
  final bool enableCrashReporting;
  final bool enableHttpTracing;

  static FlavorConfig? _current;

  /// Get current flavor configuration
  static FlavorConfig get current {
    if (_current == null) {
      throw StateError(
        'FlavorConfig not initialized. Call initialize() first.',
      );
    }
    return _current!;
  }

  /// Development flavor
  ///
  /// Reads the preset dev channel, where unmerged preset changes are
  /// previewed via `dev/*` tags in audiflow-preset.
  static FlavorConfig get dev => FlavorConfig._(
    flavor: Flavor.dev,
    name: 'Development',
    apiBaseUrl: 'https://api-dev.audiflow.example.com',
    presetConfigBaseUrl:
        'https://audiflow.github.io/audiflow-preset/assets-dev/v8',
    enableAnalytics: true,
    enableCrashReporting: true,
    enableHttpTracing: true,
  );

  /// Staging flavor
  ///
  /// Shares the preset dev channel with the dev flavor; audiflow-preset has
  /// no separate staging channel.
  static FlavorConfig get stg => FlavorConfig._(
    flavor: Flavor.stg,
    name: 'Staging',
    apiBaseUrl: 'https://api-stg.audiflow.example.com',
    presetConfigBaseUrl:
        'https://audiflow.github.io/audiflow-preset/assets-dev/v8',
    enableAnalytics: true,
    enableCrashReporting: true,
    enableHttpTracing: true,
  );

  /// Production flavor
  static FlavorConfig get prod => FlavorConfig._(
    flavor: Flavor.prod,
    name: 'Production',
    apiBaseUrl: 'https://api.audiflow.example.com',
    presetConfigBaseUrl: 'https://audiflow.github.io/audiflow-preset/assets/v8',
    enableAnalytics: true,
    enableCrashReporting: true,
    enableHttpTracing: false,
  );

  /// Initialize with a flavor
  static void initialize(FlavorConfig config) {
    _current = config;
  }

  /// Get environment file name for this flavor
  String get envFile => '.env.${flavor.name}';
}
