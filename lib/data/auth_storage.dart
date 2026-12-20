import 'dart:math';
import 'package:flutter/foundation.dart' show protected;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'models.dart';
import 'native_bridge.dart';

class AuthStorage {
  static const _kAccessToken = 'pp_access_token';
  static const _kRefreshToken = 'pp_refresh_token';
  static const _kUserId = 'pp_user_id';
  static const _kEmail = 'pp_email';
  static const _kDisplayName = 'pp_display_name';
  static const _kDeviceId = 'pp_device_id';
  static const _kOnboardingSeen = 'pp_onboarding_seen';
  static const _kLangFa = 'pp_lang_fa';
  static const _kDarkMode = 'pp_dark_mode';
  static const _kFavoriteServers = 'pp_favorite_servers';
  static const _kRecentServers = 'pp_recent_servers';
  static const _kOnboardingGoal = 'pp_onboarding_goal';
  static const _kOnboardingNetwork = 'pp_onboarding_network';
  static const _kPauseNotifications = 'pp_pause_notifications';

  final FlutterSecureStorage _secure = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  final NativeBridge _nativeBridge;

  AuthStorage({NativeBridge? nativeBridge})
      : _nativeBridge = nativeBridge ?? NativeBridge();

  /// Thin seams so device-identity logic can be tested without the plugin layer.
  @protected
  Future<String?> readSecure(String key) => _secure.read(key: key);

  @protected
  Future<void> writeSecure(String key, String value) =>
      _secure.write(key: key, value: value);

  Future<void> saveSession(AuthSession session) async {
    await _secure.write(key: _kAccessToken, value: session.accessToken);
    await _secure.write(key: _kRefreshToken, value: session.refreshToken);
    await _secure.write(key: _kUserId, value: session.userId);
    await _secure.write(key: _kEmail, value: session.email);
    if (session.displayName != null) {
      await _secure.write(key: _kDisplayName, value: session.displayName);
    }
  }

  Future<AuthSession?> readSession() async {
    final access = await _secure.read(key: _kAccessToken);
    final refresh = await _secure.read(key: _kRefreshToken);
    final userId = await _secure.read(key: _kUserId);
    final email = await _secure.read(key: _kEmail);
    final displayName = await _secure.read(key: _kDisplayName);
    if (access == null || access.isEmpty) return null;
    return AuthSession(
      accessToken: access,
      refreshToken: refresh ?? '',
      userId: userId ?? '',
      email: email ?? '',
      displayName: displayName,
    );
  }

  Future<void> clearSession() async {
    await _secure.delete(key: _kAccessToken);
    await _secure.delete(key: _kRefreshToken);
    await _secure.delete(key: _kUserId);
    await _secure.delete(key: _kEmail);
    await _secure.delete(key: _kDisplayName);
  }

  /// Device identity used for the per-account device cap.
  ///
  /// Must be stable across reinstalls: secure storage is wiped on uninstall, so a
  /// random id made every reinstall look like a new device and burned a slot. On
  /// Android we therefore prefer the platform's ANDROID_ID (scoped to this app's
  /// signing key + user, not a hardware serial). The legacy random id is still
  /// returned when the platform has nothing to offer, and any previously stored id
  /// is kept as the fallback so existing sessions do not collide with a new one.
  Future<String> getOrCreateDeviceId() async {
    final hardware = await _nativeBridge.getHardwareDeviceId();
    if (hardware != null && hardware.isNotEmpty) {
      final id = 'and-$hardware';
      final stored = await readSecure(_kDeviceId);
      if (stored != id) {
        await writeSecure(_kDeviceId, id);
      }
      return id;
    }

    final existing = await readSecure(_kDeviceId);
    if (existing != null && existing.isNotEmpty) return existing;
    final rand = Random.secure();
    final bytes = List<int>.generate(16, (_) => rand.nextInt(256));
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    final id = 'and-$hex';
    await writeSecure(_kDeviceId, id);
    return id;
  }

  Future<bool> hasSeenOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_kOnboardingSeen) ?? false;
  }

  Future<void> setOnboardingSeen() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kOnboardingSeen, true);
  }

  Future<bool> readIsPersian() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_kLangFa) ?? true;
  }

  Future<void> saveIsPersian(bool fa) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kLangFa, fa);
  }

  Future<bool> readIsDark() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_kDarkMode) ?? false;
  }

  Future<void> saveIsDark(bool dark) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kDarkMode, dark);
  }

  Future<List<String>> readFavoriteServers() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getStringList(_kFavoriteServers) ?? const [];
    } catch (_) {
      return const [];
    }
  }

  Future<void> saveFavoriteServers(List<String> ids) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_kFavoriteServers, ids);
    } catch (_) {}
  }

  Future<List<String>> readRecentServers() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getStringList(_kRecentServers) ?? const [];
    } catch (_) {
      return const [];
    }
  }

  Future<void> saveRecentServers(List<String> ids) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_kRecentServers, ids);
    } catch (_) {}
  }

  Future<String> readOnboardingGoal() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_kOnboardingGoal) ?? 'social';
    } catch (_) {
      return 'social';
    }
  }

  Future<void> saveOnboardingGoal(String goal) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kOnboardingGoal, goal);
    } catch (_) {}
  }

  Future<String> readOnboardingNetwork() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_kOnboardingNetwork) ?? 'mci';
    } catch (_) {
      return 'mci';
    }
  }

  Future<void> saveOnboardingNetwork(String network) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kOnboardingNetwork, network);
    } catch (_) {}
  }

  Future<bool> readPauseNotifications() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_kPauseNotifications) ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<void> savePauseNotifications(bool pause) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kPauseNotifications, pause);
    } catch (_) {}
  }
}
