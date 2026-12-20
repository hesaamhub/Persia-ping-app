import 'package:flutter/foundation.dart' show kReleaseMode;

/// Compile-time environment configuration passed via `--dart-define`.
/// Never hardcode API base URLs or OAuth client IDs in Dart source code.
class AppEnv {
  AppEnv._();

  static const String apiBaseUrl = String.fromEnvironment('API_BASE_URL');

  static const String googleWebClientId =
      String.fromEnvironment('GOOGLE_WEB_CLIENT_ID');

  static const String sourceRepoUrl = String.fromEnvironment(
    'APP_SOURCE_URL',
    defaultValue: 'https://github.com/hesaamhub/Persia-ping/tree/main/flutter_app',
  );

  static const String singboxRepoUrl = 'https://github.com/SagerNet/sing-box';

  static bool get isApiConfigured => apiBaseUrl.trim().isNotEmpty;

  /// CA SPKI pins are injected by Gradle, not by `--dart-define`. A release
  /// build cannot be produced without at least two pins
  /// (see `android/app/build.gradle.kts`), so a configured release build always
  /// runs with pinning enabled; debug/profile builds never pin.
  static bool get hasSpkiPins => kReleaseMode && isApiConfigured;

  /// Host of the control-plane API, derived at runtime from `API_BASE_URL`.
  ///
  /// Used as a `direct` route rule so API calls survive strict_route without
  /// excluding the whole app from the tunnel (see PersiaVpnService / singbox builder).
  /// Never hardcoded: it always comes from the `--dart-define` build input.
  static String get apiHost {
    final raw = normalizedApiBaseUrl;
    if (raw.isEmpty) return '';
    return Uri.tryParse(raw)?.host ?? '';
  }

  static String get normalizedApiBaseUrl {
    final trimmed = apiBaseUrl.trim();
    if (trimmed.endsWith('/')) {
      return trimmed.substring(0, trimmed.length - 1);
    }
    return trimmed;
  }
}
