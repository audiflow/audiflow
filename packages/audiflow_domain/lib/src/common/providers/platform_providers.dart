import 'package:riverpod/riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:logger/logger.dart';

/// Provider for SharedPreferences
final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError(
    'sharedPreferencesProvider must be overridden at startup',
  );
});

/// Provider for PackageInfo
final packageInfoProvider = Provider<PackageInfo>((ref) {
  throw UnimplementedError('packageInfoProvider must be overridden at startup');
});

/// Provider for Logger
final loggerProvider = Provider<Logger>((ref) {
  throw UnimplementedError('loggerProvider must be overridden at startup');
});

/// Provider for application cache directory path.
///
/// Must be overridden at startup with the result of
/// `getApplicationCacheDirectory()` or equivalent.
final cacheDirProvider = Provider<String>((ref) {
  throw UnimplementedError('cacheDirProvider must be overridden at startup');
});

/// Provider for the preset config base URL.
///
/// Must be overridden at startup with the flavor-specific URL.
final presetConfigBaseUrlProvider = Provider<String>((ref) {
  throw UnimplementedError(
    'presetConfigBaseUrlProvider must be '
    'overridden at startup',
  );
});

/// Looks up what to call this device before the user names it: its model,
/// or the name the user gave it in the system settings where the platform
/// shares that. Null when unknown.
///
/// Overridden at startup; a lookup rather than a value, so launch does not
/// wait for the platform to answer.
final deviceModelNameProvider = Provider<Future<String?> Function()>(
  (ref) =>
      () async => null,
);
