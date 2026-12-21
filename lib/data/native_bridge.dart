import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'models.dart';

class NativeHttpResponse {
  final int statusCode;
  final String body;
  const NativeHttpResponse({required this.statusCode, required this.body});
}

class NativeByteDownloadResponse {
  final int statusCode;
  final int bytes;
  const NativeByteDownloadResponse({
    required this.statusCode,
    required this.bytes,
  });
}

class NativeIntegrityResult {
  final bool available;
  final String? token;
  final String reason;
  const NativeIntegrityResult({
    required this.available,
    required this.token,
    required this.reason,
  });
}

class NativeAppVersion {
  final String versionName;
  final int versionCode;
  final bool isDebug;
  final bool pinningEnabled;
  final String coreEngine;
  final String coreVersion;

  const NativeAppVersion({
    this.versionName = '1.0.0',
    this.versionCode = 1,
    this.isDebug = kDebugMode,
    this.pinningEnabled = !kDebugMode,
    this.coreEngine = 'sing-box',
    this.coreVersion = 'unavailable',
  });
}

class NativeBridge {
  static const MethodChannel _channel =
      MethodChannel('com.persiaping.app/native');
  static const EventChannel _vpnEventsChannel =
      EventChannel('com.persiaping.app/vpn_events');

  bool get _isAndroidNative => !kIsWeb && Platform.isAndroid;

  /// Normalizes any raw native/platform risk map to the exact 4-key schema
  /// accepted by the backend (`extra="forbid"`).
  static Map<String, bool> normalizeRiskSignals(Map<String, dynamic> raw) {
    bool asBool(dynamic value) => value == true;
    return <String, bool>{
      'is_rooted': asBool(raw['is_rooted']) || asBool(raw['rooted']),
      'is_emulator': asBool(raw['is_emulator']) || asBool(raw['emulator']),
      'is_debugger_attached': asBool(raw['is_debugger_attached']) ||
          asBool(raw['adb_enabled']) ||
          asBool(raw['debugger_attached']),
      'is_hooking_detected': asBool(raw['is_hooking_detected']) ||
          asBool(raw['hooking_detected']),
    };
  }

  Future<NativeHttpResponse?> httpRequest({
    required String method,
    required String url,
    required Map<String, String> headers,
    String? body,
  }) async {
    if (!_isAndroidNative) return null;
    try {
      final raw = await _channel.invokeMapMethod<String, dynamic>('httpRequest', {
        'method': method,
        'url': url,
        'headers': headers,
        'body': body,
      });
      if (raw == null) return null;
      return NativeHttpResponse(
        statusCode: (raw['statusCode'] as num?)?.toInt() ?? 500,
        body: (raw['body'] ?? '').toString(),
      );
    } on MissingPluginException {
      return null;
    }
  }

  Future<NativeByteDownloadResponse?> httpDownloadBytes({
    required String url,
    required Map<String, String> headers,
  }) async {
    if (!_isAndroidNative) return null;
    try {
      final raw = await _channel.invokeMapMethod<String, dynamic>(
        'downloadBytes',
        {
          'url': url,
          'headers': headers,
        },
      );
      if (raw == null) return null;
      return NativeByteDownloadResponse(
        statusCode: (raw['statusCode'] as num?)?.toInt() ?? 500,
        bytes: (raw['bytes'] as num?)?.toInt() ?? 0,
      );
    } on MissingPluginException {
      return null;
    }
  }

  Future<NativeIntegrityResult> requestIntegrityToken(String nonce) async {
    if (!_isAndroidNative) {
      return const NativeIntegrityResult(
        available: false,
        token: null,
        reason: 'non_android',
      );
    }
    try {
      final raw = await _channel.invokeMapMethod<String, dynamic>(
        'requestIntegrityToken',
        {'nonce': nonce},
      );
      return NativeIntegrityResult(
        available: raw?['available'] == true,
        token: raw?['token']?.toString(),
        reason: (raw?['reason'] ?? 'unknown').toString(),
      );
    } catch (e) {
      return NativeIntegrityResult(
        available: false,
        token: null,
        reason: e.toString(),
      );
    }
  }

  Future<Map<String, bool>> getRiskSignals() async {
    if (!_isAndroidNative) {
      return normalizeRiskSignals(const {});
    }
    try {
      final raw =
          await _channel.invokeMapMethod<String, dynamic>('getRiskSignals');
      return normalizeRiskSignals(raw ?? const {});
    } catch (_) {
      return normalizeRiskSignals(const {});
    }
  }

  /// Stable per-device identifier from Android (survives reinstall).
  /// Returns null on non-Android or when the platform refuses to provide it.
  Future<String?> getHardwareDeviceId() async {
    if (!_isAndroidNative) return null;
    try {
      final raw = await _channel.invokeMethod<String>('getHardwareDeviceId');
      final trimmed = (raw ?? '').trim();
      return trimmed.isEmpty ? null : trimmed;
    } catch (_) {
      return null;
    }
  }

  Future<NativeAppVersion> getAppVersion() async {
    if (!_isAndroidNative) return const NativeAppVersion();
    try {
      final raw =
          await _channel.invokeMapMethod<String, dynamic>('getAppVersion');
      if (raw == null) return const NativeAppVersion();
      return NativeAppVersion(
        versionName: (raw['versionName'] ?? '1.0.0').toString(),
        versionCode: (raw['versionCode'] as num?)?.toInt() ?? 1,
        isDebug: raw['isDebug'] == true,
        pinningEnabled: raw['pinningEnabled'] == true,
        coreEngine: (raw['coreEngine'] ?? 'sing-box').toString(),
        coreVersion: (raw['coreVersion'] ?? 'unavailable').toString(),
      );
    } catch (_) {
      return const NativeAppVersion();
    }
  }

  Future<VpnConnectResult> connectVpn({
    required String serverName,
    required String configJson,
  }) async {
    if (!_isAndroidNative) {
      return const VpnConnectResult(
        connected: false,
        state: 'error',
        errorCode: 'UNSUPPORTED_PLATFORM',
        errorMessage:
            'Android VpnService with sing-box core is required to establish a tunnel.',
      );
    }
    try {
      final raw = await _channel.invokeMapMethod<String, dynamic>('connectVpn', {
        'serverName': serverName,
        'configJson': configJson,
      });
      if (raw == null) {
        return const VpnConnectResult(
          connected: false,
          state: 'error',
          errorCode: 'EMPTY_NATIVE_RESPONSE',
          errorMessage: 'Native VPN service returned an empty response.',
        );
      }
      return VpnConnectResult.fromMap(raw);
    } on PlatformException catch (e) {
      return VpnConnectResult(
        connected: false,
        state: 'error',
        errorCode: e.code,
        errorMessage: e.message ?? 'Native VPN bridge error.',
      );
    } catch (e) {
      return VpnConnectResult(
        connected: false,
        state: 'error',
        errorCode: 'NATIVE_BRIDGE_ERROR',
        errorMessage: e.toString(),
      );
    }
  }

  /// Updates the persistent VPN notification only after Flutter's independent
  /// traffic check succeeds. The foreground service remains responsible for
  /// removing it on disconnect/failure.
  Future<void> markVpnVerified(String serverName) async {
    if (!_isAndroidNative) return;
    try {
      await _channel.invokeMethod<void>(
        'markVpnVerified',
        {'serverName': serverName},
      );
    } catch (_) {
      // Notification wording must never break a successfully verified tunnel.
    }
  }

  Future<VpnConnectResult> getVpnStatus() async {
    if (!_isAndroidNative) {
      return const VpnConnectResult(
        connected: false,
        state: 'disconnected',
      );
    }
    try {
      final raw =
          await _channel.invokeMapMethod<String, dynamic>('getVpnStatus');
      if (raw == null) {
        return const VpnConnectResult(
          connected: false,
          state: 'disconnected',
        );
      }
      return VpnConnectResult.fromMap(raw);
    } catch (_) {
      return const VpnConnectResult(
        connected: false,
        state: 'disconnected',
      );
    }
  }

  Stream<VpnConnectResult> vpnEvents() {
    if (!_isAndroidNative) {
      return const Stream<VpnConnectResult>.empty();
    }
    return _vpnEventsChannel.receiveBroadcastStream().map((event) {
      if (event is Map) {
        return VpnConnectResult.fromMap(
          Map<String, dynamic>.from(
            event.map((k, v) => MapEntry(k.toString(), v)),
          ),
        );
      }
      return const VpnConnectResult(
        connected: false,
        state: 'disconnected',
      );
    });
  }

  Future<void> disconnectVpn() async {
    if (!_isAndroidNative) return;
    try {
      await _channel.invokeMethod('disconnectVpn');
    } catch (_) {}
  }
}
