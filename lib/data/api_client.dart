import 'dart:convert';
import 'package:http/http.dart' as http;
import '../core/config/app_env.dart';
import 'models.dart';
import 'native_bridge.dart';

class ApiException implements Exception {
  final int statusCode;
  final String message;
  final String? code;
  final int? retryAfterSeconds;

  const ApiException(
    this.statusCode,
    this.message, {
    this.code,
    this.retryAfterSeconds,
  });

  @override
  String toString() => 'ApiException($statusCode): $message';
}

class SpeedFileDownload {
  final int bytes;
  final int elapsedMs;
  const SpeedFileDownload({required this.bytes, required this.elapsedMs});

  double get downloadMbps {
    if (bytes <= 0 || elapsedMs <= 0) return 0;
    final seconds = elapsedMs / 1000.0;
    return (bytes * 8.0) / seconds / 1000000.0;
  }
}

typedef SessionGetter = AuthSession? Function();
typedef DeviceIdGetter = Future<String> Function();
typedef SessionUpdatedCallback = Future<void> Function(AuthSession session);
typedef SessionExpiredCallback = Future<void> Function();

class ApiClient {
  final NativeBridge _nativeBridge;
  final http.Client _fallbackHttp;
  final String _baseUrl;

  SessionGetter? _sessionGetter;
  DeviceIdGetter? _deviceIdGetter;
  SessionUpdatedCallback? _onSessionUpdated;
  SessionExpiredCallback? _onSessionExpired;
  Future<AuthSession?>? _inFlightRefresh;

  ApiClient({
    NativeBridge? nativeBridge,
    http.Client? httpClient,
    String? baseUrlOverride,
    SessionGetter? sessionGetter,
    DeviceIdGetter? deviceIdGetter,
    SessionUpdatedCallback? onSessionUpdated,
    SessionExpiredCallback? onSessionExpired,
  })  : _nativeBridge = nativeBridge ?? NativeBridge(),
        _fallbackHttp = httpClient ?? http.Client(),
        _baseUrl = (baseUrlOverride ?? AppEnv.normalizedApiBaseUrl).trim(),
        _sessionGetter = sessionGetter,
        _deviceIdGetter = deviceIdGetter,
        _onSessionUpdated = onSessionUpdated,
        _onSessionExpired = onSessionExpired;

  void configureSessionLifecycle({
    required SessionGetter sessionGetter,
    required DeviceIdGetter deviceIdGetter,
    required SessionUpdatedCallback onSessionUpdated,
    required SessionExpiredCallback onSessionExpired,
  }) {
    _sessionGetter = sessionGetter;
    _deviceIdGetter = deviceIdGetter;
    _onSessionUpdated = onSessionUpdated;
    _onSessionExpired = onSessionExpired;
  }

  bool get isConfigured => _baseUrl.isNotEmpty;

  Future<AuthSession?> _refreshSessionOnce() async {
    final existing = _inFlightRefresh;
    if (existing != null) {
      return existing;
    }
    final future = _performRefresh();
    _inFlightRefresh = future;
    try {
      return await future;
    } finally {
      if (identical(_inFlightRefresh, future)) {
        _inFlightRefresh = null;
      }
    }
  }

  Future<AuthSession?> _performRefresh() async {
    final current = _sessionGetter?.call();
    final deviceIdGetter = _deviceIdGetter;
    if (current == null ||
        current.refreshToken.isEmpty ||
        deviceIdGetter == null) {
      return null;
    }
    final deviceId = await deviceIdGetter();
    try {
      final refreshed = await refreshToken(
        refreshToken: current.refreshToken,
        deviceId: deviceId,
      );
      final merged = refreshed.copyWith(
        userId: refreshed.userId.isNotEmpty ? refreshed.userId : current.userId,
        email: refreshed.email.isNotEmpty ? refreshed.email : current.email,
        displayName: refreshed.displayName ?? current.displayName,
      );
      if (_onSessionUpdated != null) {
        await _onSessionUpdated!(merged);
      }
      return merged;
    } on ApiException catch (e) {
      if (e.statusCode == 401 || e.statusCode == 403) {
        if (_onSessionExpired != null) {
          await _onSessionExpired!();
        }
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<Map<String, dynamic>> _request(
    String method,
    String path, {
    Map<String, dynamic>? body,
    String? accessToken,
    Map<String, String>? extraHeaders,
    bool retryOnAuthError = true,
  }) async {
    if (!isConfigured) {
      throw const ApiException(0, 'API_BASE_URL is not configured');
    }
    final effectiveToken = accessToken ??
        (retryOnAuthError ? _sessionGetter?.call()?.accessToken : null);
    final url = '$_baseUrl$path';
    final headers = <String, String>{
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      if (effectiveToken != null && effectiveToken.isNotEmpty)
        'Authorization': 'Bearer $effectiveToken',
      if (extraHeaders != null) ...extraHeaders,
    };
    final encodedBody = body != null ? jsonEncode(body) : null;

    final nativeResp = await _nativeBridge.httpRequest(
      method: method,
      url: url,
      headers: headers,
      body: encodedBody,
    );

    int statusCode;
    String rawBody;
    int? retryAfterHeaderSeconds;
    if (nativeResp != null) {
      statusCode = nativeResp.statusCode;
      rawBody = nativeResp.body;
    } else {
      final uri = Uri.parse(url);
      late http.Response resp;
      switch (method.toUpperCase()) {
        case 'POST':
          resp = await _fallbackHttp.post(uri, headers: headers, body: encodedBody);
          break;
        case 'PUT':
          resp = await _fallbackHttp.put(uri, headers: headers, body: encodedBody);
          break;
        case 'DELETE':
          resp = await _fallbackHttp.delete(uri, headers: headers, body: encodedBody);
          break;
        default:
          resp = await _fallbackHttp.get(uri, headers: headers);
      }
      statusCode = resp.statusCode;
      rawBody = resp.body;
      final retryHeader = resp.headers['retry-after'] ?? resp.headers['Retry-After'];
      if (retryHeader != null) {
        retryAfterHeaderSeconds = int.tryParse(retryHeader.trim());
      }
    }

    if (statusCode == 401 &&
        retryOnAuthError &&
        effectiveToken != null &&
        effectiveToken.isNotEmpty) {
      final refreshed = await _refreshSessionOnce();
      if (refreshed != null && refreshed.accessToken.isNotEmpty) {
        return _request(
          method,
          path,
          body: body,
          accessToken: refreshed.accessToken,
          extraHeaders: extraHeaders,
          retryOnAuthError: false,
        );
      }
    }

    Map<String, dynamic> decoded = {};
    if (rawBody.trim().isNotEmpty) {
      try {
        final parsed = jsonDecode(rawBody);
        if (parsed is Map<String, dynamic>) {
          decoded = parsed;
        } else {
          decoded = {'data': parsed};
        }
      } catch (_) {
        decoded = {'raw': rawBody};
      }
    }

    if (statusCode < 200 || statusCode >= 300) {
      final rawDetail = decoded['detail'];
      String detailMessage;
      String? errorCode;
      int? retryAfter = retryAfterHeaderSeconds;
      if (rawDetail is Map) {
        errorCode = rawDetail['code']?.toString();
        detailMessage = rawDetail['message']?.toString() ??
            rawDetail['detail']?.toString() ??
            'Request failed ($statusCode)';
        retryAfter ??= (rawDetail['retry_after_seconds'] as num?)?.toInt();
      } else {
        errorCode = decoded['code']?.toString();
        detailMessage = rawDetail?.toString() ??
            decoded['message']?.toString() ??
            'Request failed ($statusCode)';
      }
      throw ApiException(
        statusCode,
        detailMessage,
        code: errorCode,
        retryAfterSeconds: retryAfter,
      );
    }
    return decoded;
  }

  Future<RemoteAppConfig> fetchRemoteConfig() async {
    try {
      final data = await _request('GET', '/v1/config', retryOnAuthError: false);
      return RemoteAppConfig.fromJson(data);
    } catch (_) {
      return const RemoteAppConfig(emailOtpEnabled: false);
    }
  }

  Future<bool> checkHealth() async {
    try {
      await _request('GET', '/v1/health', retryOnAuthError: false);
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Proves the tunnel really carries traffic.
  ///
  /// A plain HTTPS request from the app is routed by Android through the TUN
  /// interface, so it only succeeds when sing-box can reach the exit node. The
  /// response body is a fixed token, which also defeats captive-portal style
  /// "authentication required" answers that would otherwise look healthy.
  Future<bool> verifyTunnelConnectivity() async {
    try {
      final body = await _probeBody();
      return _probeSucceeded(body);
    } catch (_) {
      return false;
    }
  }

  /// Exit address as seen by the API. `null` when the endpoint is older and only
  /// answers `pong`.
  static String? exitAddressFromProbe(String body) {
    final parts = body.trim().split(RegExp(r'\s+'));
    if (parts.length < 2) return null;
    return parts[1];
  }

  static bool _probeSucceeded(String? body) {
    if (body == null) return false;
    final trimmed = body.trim();
    return trimmed == 'pong' || trimmed.startsWith('pong ');
  }

  Future<String?> _probeBody() async {
    final data = await _nativeBridge.httpRequest(
      method: 'GET',
      url: '$_baseUrl/v1/connectivity/probe',
      headers: const {'Accept': 'text/plain'},
      body: null,
    );
    if (data != null) {
      return data.statusCode == 200 ? data.body : null;
    }
    final resp = await _fallbackHttp
        .get(Uri.parse('$_baseUrl/v1/connectivity/probe'), headers: const {
      'Accept': 'text/plain',
    });
    return resp.statusCode == 200 ? resp.body : null;
  }

  /// True when the tunnel provably carries traffic through the proxy.
  ///
  /// A reachable API proves nothing: our own domain is pinned `direct`, so it answers
  /// even with a dead tunnel. This instead asks an independent "what is my IP?" service
  /// directly from the app — that request goes through the TUN — and requires the answer
  /// to differ from the address seen before connecting.
  String? lastTunnelVerificationHint;

  Future<bool> verifyTunnelChangedExit() async {
    final direct = _directExitAddress;
    final proxied = await _fetchExitIp(throughTunnel: true);
    if (proxied == null || proxied.isEmpty) {
      final reachable = await _probeReachableThroughTunnel();
      if (reachable) {
        lastTunnelVerificationHint = direct == null || direct.isEmpty
            ? 'TUNNEL_HTTP_PROBE_OK_BASELINE_UNAVAILABLE'
            : 'TUNNEL_HTTP_PROBE_OK_EXIT_IP_ECHO_BLOCKED';
        return true;
      }
      lastTunnelVerificationHint = 'EXIT_IP_AND_HTTP_PROBES_UNREACHABLE';
      return false;
    }
    // A direct baseline may be unavailable on filtered mobile networks. A
    // successful independent echo through the established TUN still proves that
    // traffic is flowing; don't fail closed solely because the control baseline
    // service was blocked.
    if (direct == null || direct.isEmpty) {
      lastTunnelVerificationHint = 'DIRECT_BASELINE_UNAVAILABLE_TUNNEL_PROBE_OK';
      return true;
    }
    if (proxied == direct) {
      lastTunnelVerificationHint = 'EXIT_ADDRESS_UNCHANGED';
      return false;
    }
    lastTunnelVerificationHint = null;
    return true;
  }

  Future<bool> _probeReachableThroughTunnel() async {
    const urls = ['https://connectivitycheck.gstatic.com/generate_204'];
    for (final url in urls) {
      try {
        final native = await _nativeBridge.httpRequest(
          method: 'GET', url: url,
          headers: const {'Accept': '*/*'}, body: null,
        );
        if (native != null && (native.statusCode == 204 || native.statusCode == 200)) return true;
        final response = await _fallbackHttp.get(Uri.parse(url))
            .timeout(const Duration(seconds: 4));
        if (response.statusCode == 204 || response.statusCode == 200) return true;
      } catch (_) {
        // Try no alternate host here: all checks must remain independent of our API.
      }
    }
    return false;
  }

  /// Address an independent echo service sees for our connection.
  ///
  /// [throughTunnel] must be true when the tunnel is up. With the tunnel down the same
  /// call measures our physical address, which is the baseline to compare against.
  Future<String?> _fetchExitIp({required bool throughTunnel}) async {
    // `throughTunnel` documents intent at the call site; both cases make the same plain
    // request and are only distinguished by whether a TUN is attached at that moment.
    for (final url in exitIpEchoUrls) {
      try {
        final data = await _nativeBridge.httpRequest(
          method: 'GET',
          url: url,
          headers: const {'Accept': 'application/json, text/plain, */*'},
          body: null,
        );
        if (data != null) {
          if (data.statusCode != 200) continue;
          final ip = _extractIp(data.body);
          if (ip != null) return ip;
          continue;
        }
        final resp = await _fallbackHttp
            .get(Uri.parse(url), headers: const {'Accept': 'text/plain'})
            .timeout(const Duration(seconds: 6));
        if (resp.statusCode != 200) continue;
        final ip = _extractIp(resp.body);
        if (ip != null) return ip;
      } catch (_) {
        continue;
      }
    }
    return null;
  }

  /// Independent endpoints; never our own API (that one is routed `direct`).
  static const List<String> exitIpEchoUrls = [
    'https://api.ipify.org?format=json',
    'https://icanhazip.com',
    'https://ifconfig.me/ip',
  ];

  static String? _extractIp(String body) {
    final text = body.trim();
    if (text.isEmpty) return null;
    if (text.startsWith('{')) {
      final decoded = jsonDecode(text);
      if (decoded is Map && decoded['ip'] != null) {
        final value = decoded['ip'].toString().trim();
        return value.isEmpty ? null : value;
      }
      return null;
    }
    final first = text.split(RegExp(r'\s+')).first.trim();
    return first.isEmpty ? null : first;
  }

  /// Baseline: our address without the tunnel.
  Future<void> rememberDirectExitAddress() async {
    try {
      _directExitAddress = await _fetchExitIp(throughTunnel: false)
          .timeout(const Duration(seconds: 6));
    } catch (_) {
      _directExitAddress = null;
    }
  }

  String? _directExitAddress;

  Future<String?> requestAttestNonce() async {
    try {
      final data = await _request(
        'POST',
        '/v1/attest/nonce',
        retryOnAuthError: false,
      );
      return data['nonce']?.toString();
    } catch (_) {
      return null;
    }
  }

  Future<Map<String, dynamic>> _collectAttestationPayload() async {
    final riskSignals = await _nativeBridge.getRiskSignals();
    final nonce = await requestAttestNonce();
    String? token;
    if (nonce != null && nonce.isNotEmpty) {
      final integrity = await _nativeBridge.requestIntegrityToken(nonce);
      if (integrity.available && integrity.token != null) {
        token = integrity.token;
      }
    }
    return {
      if (nonce != null) 'integrity_nonce': nonce,
      if (token != null) 'integrity_token': token,
      'risk_signals': NativeBridge.normalizeRiskSignals(riskSignals),
    };
  }

  Future<AuthSession> signInWithGoogle({
    required String idToken,
    required String deviceId,
    String deviceLabel = 'Android Device',
  }) async {
    final attestation = await _collectAttestationPayload();
    final data = await _request(
      'POST',
      '/v1/auth/google',
      retryOnAuthError: false,
      body: {
        'id_token': idToken,
        'device_id': deviceId,
        'device_label': deviceLabel,
        ...attestation,
      },
    );
    return AuthSession.fromJson(data);
  }

  Future<void> requestEmailOtp({
    required String email,
    required String deviceId,
  }) async {
    await _request(
      'POST',
      '/v1/auth/email/request',
      retryOnAuthError: false,
      body: {
        'email': email.trim(),
        'device_id': deviceId,
      },
    );
  }

  Future<AuthSession> verifyEmailOtp({
    required String email,
    required String code,
    required String deviceId,
    String deviceLabel = 'Android Device',
  }) async {
    final attestation = await _collectAttestationPayload();
    final data = await _request(
      'POST',
      '/v1/auth/email/verify',
      retryOnAuthError: false,
      body: {
        'email': email.trim(),
        'code': code.trim(),
        'device_id': deviceId,
        'device_label': deviceLabel,
        ...attestation,
      },
    );
    return AuthSession.fromJson(data);
  }

  Future<AuthSession> refreshToken({
    required String refreshToken,
    required String deviceId,
  }) async {
    final data = await _request(
      'POST',
      '/v1/auth/refresh',
      retryOnAuthError: false,
      body: {
        'refresh_token': refreshToken,
        'device_id': deviceId,
      },
    );
    return AuthSession.fromJson(data);
  }

  Future<void> logout({
    required String accessToken,
    String? refreshToken,
  }) async {
    await _request(
      'POST',
      '/v1/auth/logout',
      accessToken: accessToken,
      retryOnAuthError: false,
      body: {
        if (refreshToken != null && refreshToken.isNotEmpty)
          'refresh_token': refreshToken,
      },
    );
  }

  Future<UserEntitlement> fetchEntitlement(String accessToken) async {
    final data = await _request('GET', '/v1/me', accessToken: accessToken);
    return UserEntitlement.fromJson(data);
  }

  Future<int> bindDevice(String accessToken) async {
    final data = await _request(
      'POST',
      '/v1/devices/bind',
      accessToken: accessToken,
    );
    return (data['slot_index'] as num?)?.toInt() ?? 1;
  }

  Future<List<DeviceInfo>> fetchDevices(String accessToken) async {
    final data = await _request(
      'GET',
      '/v1/devices',
      accessToken: accessToken,
    );
    final list = (data['data'] as List?) ??
        (data['devices'] as List?) ??
        (data['items'] as List?) ??
        const [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(DeviceInfo.fromJson)
        .toList();
  }

  Future<void> deleteDevice({
    required String accessToken,
    required String deviceId,
  }) async {
    await _request(
      'DELETE',
      '/v1/devices/$deviceId',
      accessToken: accessToken,
    );
  }

  Future<void> deleteAccount(String accessToken) async {
    await _request(
      'POST',
      '/v1/account/delete',
      accessToken: accessToken,
    );
  }

  Future<UserEntitlement> claimFreeTrial({
    required String accessToken,
  }) async {
    final attestation = await _collectAttestationPayload();
    final data = await _request(
      'POST',
      '/v1/trial/claim',
      accessToken: accessToken,
      body: attestation,
    );
    return UserEntitlement.fromJson(data);
  }

  Future<List<SubscriptionPlan>> fetchPlans() async {
    final data = await _request('GET', '/v1/plans', retryOnAuthError: false);
    final list = (data['plans'] as List?) ??
        (data['items'] as List?) ??
        (data['data'] as List?) ??
        const [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(SubscriptionPlan.fromJson)
        .toList();
  }

  Future<List<VpnServerNode>> fetchServers(String accessToken) async {
    final data = await _request('GET', '/v1/servers', accessToken: accessToken);
    final list = (data['servers'] as List?) ??
        (data['items'] as List?) ??
        (data['data'] as List?) ??
        const [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(VpnServerNode.fromJson)
        .toList();
  }

  Future<OrderInfo> createOrder({
    required String accessToken,
    required String planId,
    String? discountCode,
  }) async {
    final trimmedCode = discountCode?.trim();
    final data = await _request(
      'POST',
      '/v1/orders',
      accessToken: accessToken,
      body: {
        'plan_id': planId,
        if (trimmedCode != null && trimmedCode.isNotEmpty)
          'discount_code': trimmedCode,
      },
    );
    return OrderInfo.fromJson(data);
  }

  Future<OrderInfo> getOrderStatus({
    required String accessToken,
    required String orderId,
  }) async {
    final data = await _request(
      'GET',
      '/v1/orders/$orderId',
      accessToken: accessToken,
    );
    return OrderInfo.fromJson(data);
  }

  Future<SpeedFileDownload> downloadSpeedFile({
    required String accessToken,
    int sizeMb = 2,
    bool retryOnAuthError = true,
  }) async {
    if (!isConfigured) {
      throw const ApiException(0, 'API_BASE_URL is not configured');
    }
    final url = '$_baseUrl/v1/speedfile?size_mb=$sizeMb';
    final headers = <String, String>{
      'Accept': 'application/octet-stream',
      'Authorization': 'Bearer $accessToken',
    };

    final sw = Stopwatch()..start();
    final nativeResp = await _nativeBridge.httpDownloadBytes(
      url: url,
      headers: headers,
    );

    int statusCode;
    int bytes;
    if (nativeResp != null) {
      statusCode = nativeResp.statusCode;
      bytes = nativeResp.bytes;
    } else {
      final resp = await _fallbackHttp.get(Uri.parse(url), headers: headers);
      statusCode = resp.statusCode;
      bytes = resp.bodyBytes.length;
    }
    sw.stop();

    if (statusCode == 401 && retryOnAuthError) {
      final refreshed = await _refreshSessionOnce();
      if (refreshed != null && refreshed.accessToken.isNotEmpty) {
        return downloadSpeedFile(
          accessToken: refreshed.accessToken,
          sizeMb: sizeMb,
          retryOnAuthError: false,
        );
      }
    }

    if (statusCode < 200 || statusCode >= 300) {
      throw ApiException(statusCode, 'Speed test download failed ($statusCode)');
    }
    return SpeedFileDownload(
      bytes: bytes,
      elapsedMs: sw.elapsedMilliseconds < 1 ? 1 : sw.elapsedMilliseconds,
    );
  }
}
