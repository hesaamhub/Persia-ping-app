import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:persia_ping/core/config/app_env.dart';
import 'package:persia_ping/core/theme/app_theme.dart';
import 'package:persia_ping/data/api_client.dart';
import 'package:persia_ping/data/auth_storage.dart';
import 'package:persia_ping/data/models.dart';
import 'package:persia_ping/data/native_bridge.dart';
import 'package:persia_ping/data/singbox_config_builder.dart';
import 'package:persia_ping/main.dart';
import 'package:persia_ping/state/app_controller.dart';
import 'package:persia_ping/ui/screens/about_licenses_screen.dart';
import 'package:persia_ping/ui/screens/account_screen.dart';
import 'package:persia_ping/ui/screens/devices_screen.dart';
import 'package:persia_ping/ui/screens/home_screen.dart';
import 'package:persia_ping/ui/screens/locations_screen.dart';
import 'package:persia_ping/ui/screens/login_screen.dart';
import 'package:persia_ping/ui/screens/main_shell.dart';
import 'package:persia_ping/ui/screens/onboarding_screen.dart';
import 'package:persia_ping/ui/screens/settings_screen.dart';
import 'package:persia_ping/ui/screens/speed_test_screen.dart';
import 'package:persia_ping/ui/widgets/speed_gauge.dart';
import 'package:persia_ping/ui/widgets/world_map_canvas.dart';

class _FakeStorage extends AuthStorage {
  AuthSession? _session;
  bool _seen = true;
  bool _fa = true;
  bool _dark = false;
  List<String> _favorites = const [];
  List<String> _recent = const [];
  String _goal = 'social';
  String _network = 'mci';
  bool _pauseNotifications = false;
  final String _deviceId = 'test-device-001';

  set session(AuthSession? value) => _session = value;

  @override
  Future<AuthSession?> readSession() async => _session;
  @override
  Future<void> saveSession(AuthSession session) async => _session = session;
  @override
  Future<void> clearSession() async => _session = null;
  @override
  Future<String> getOrCreateDeviceId() async => _deviceId;
  @override
  Future<bool> hasSeenOnboarding() async => _seen;
  @override
  Future<void> setOnboardingSeen() async => _seen = true;
  @override
  Future<bool> readIsPersian() async => _fa;
  @override
  Future<void> saveIsPersian(bool fa) async => _fa = fa;
  @override
  Future<bool> readIsDark() async => _dark;
  @override
  Future<void> saveIsDark(bool dark) async => _dark = dark;
  @override
  Future<List<String>> readFavoriteServers() async => _favorites;
  @override
  Future<void> saveFavoriteServers(List<String> ids) async =>
      _favorites = List<String>.from(ids);
  @override
  Future<List<String>> readRecentServers() async => _recent;
  @override
  Future<void> saveRecentServers(List<String> ids) async =>
      _recent = List<String>.from(ids);
  @override
  Future<String> readOnboardingGoal() async => _goal;
  @override
  Future<void> saveOnboardingGoal(String goal) async => _goal = goal;
  @override
  Future<String> readOnboardingNetwork() async => _network;
  @override
  Future<void> saveOnboardingNetwork(String network) async =>
      _network = network;
  @override
  Future<bool> readPauseNotifications() async => _pauseNotifications;
  @override
  Future<void> savePauseNotifications(bool pause) async =>
      _pauseNotifications = pause;
}

class _FakeApiClient extends ApiClient {
  final RemoteAppConfig configToReturn;
  final bool healthOk;
  final SpeedFileDownload? speedDownload;
  final bool tunnelVerified;
  final bool exitChanged;
  final bool controlPlaneProbeOk;
  final Completer<bool>? tunnelVerificationResult;
  final Completer<void>? tunnelVerificationStarted;
  int tunnelProbes = 0;
  int controlPlaneProbeCalls = 0;

  _FakeApiClient({
    required this.configToReturn,
    this.healthOk = true,
    this.speedDownload,
    this.tunnelVerified = true,
    this.exitChanged = true,
    this.controlPlaneProbeOk = true,
    this.tunnelVerificationResult,
    this.tunnelVerificationStarted,
  }) : super(
          nativeBridge: _FakeNativeBridge(),
          baseUrlOverride: 'https://api.persiaping.test',
        );

  @override
  Future<RemoteAppConfig> fetchRemoteConfig() async => configToReturn;

  @override
  Future<List<SubscriptionPlan>> fetchPlans() async => const [];

  List<VpnServerNode> serversToReturn = const [];
  Object? serversError;
  Object? entitlementError;
  UserEntitlement entitlement = const UserEntitlement();

  @override
  Future<UserEntitlement> fetchEntitlement(String accessToken) async {
    final err = entitlementError;
    if (err != null) throw err;
    return entitlement;
  }

  @override
  Future<List<VpnServerNode>> fetchServers(String accessToken) async {
    final err = serversError;
    if (err != null) throw err;
    return serversToReturn;
  }

  @override
  Future<bool> checkHealth() async => healthOk;

  @override
  Future<bool> verifyTunnelConnectivity() async {
    controlPlaneProbeCalls += 1;
    tunnelProbes += 1;
    return controlPlaneProbeOk && tunnelVerified;
  }

  bool directAddressRemembered = false;
  bool rememberBaselineFails = false;

  String? proxiedExit = '203.0.113.9';

  @override
  Future<bool> verifyTunnelChangedExit() async {
    tunnelProbes += 1;
    tunnelVerificationStarted?.complete();
    final result = tunnelVerificationResult == null
        ? tunnelVerified &&
            proxiedExit != null &&
            (!directAddressRemembered || exitChanged)
        : await tunnelVerificationResult!.future;

    // Mirror ApiClient's diagnostic so controller tests exercise the same
    // user-visible failure hint as the real independent exit-IP probe.
    lastTunnelVerificationHint = result
        ? null
        : tunnelVerified && directAddressRemembered && !exitChanged
            ? 'EXIT_ADDRESS_UNCHANGED'
            : 'EXIT_IP_AND_HTTP_PROBES_UNREACHABLE';
    return result;
  }



  @override
  Future<void> rememberDirectExitAddress() async {
    directAddressRemembered = !rememberBaselineFails;
  }

  @override
  Future<SpeedFileDownload> downloadSpeedFile({
    required String accessToken,
    int sizeMb = 2,
    bool retryOnAuthError = true,
  }) async =>
      speedDownload ?? const SpeedFileDownload(bytes: 2097152, elapsedMs: 260);
}

class _FakeNativeBridge extends NativeBridge {
  VpnConnectResult nextConnectResult;
  int connectCalls = 0;
  int disconnectCalls = 0;
  int verifiedNotificationCalls = 0;
  String? lastConfigJson;

  _FakeNativeBridge({
    this.nextConnectResult = const VpnConnectResult(
      connected: false,
      state: 'error',
      errorCode: 'CORE_START_FAILED',
      errorMessage: 'Simulated sing-box startup error',
    ),
  });

  @override
  Future<VpnConnectResult> connectVpn({
    required String serverName,
    required String configJson,
  }) async {
    connectCalls += 1;
    lastConfigJson = configJson;
    return nextConnectResult;
  }

  @override
  Future<void> disconnectVpn() async {
    disconnectCalls += 1;
  }

  @override
  Future<void> markVpnVerified(String serverName) async {
    verifiedNotificationCalls += 1;
  }

  @override
  Future<VpnConnectResult> getVpnStatus() async =>
      const VpnConnectResult(connected: false, state: 'disconnected');

  @override
  Stream<VpnConnectResult> vpnEvents() => const Stream.empty();

  String? hardwareId = 'stable-android-id';

  @override
  Future<String?> getHardwareDeviceId() async => hardwareId;

  @override
  Future<NativeHttpResponse?> httpRequest({
    required String method,
    required String url,
    required Map<String, String> headers,
    String? body,
  }) async =>
      null;

  @override
  Future<NativeByteDownloadResponse?> httpDownloadBytes({
    required String url,
    required Map<String, String> headers,
  }) async =>
      null;

  @override
  Future<NativeAppVersion> getAppVersion() async =>
      const NativeAppVersion(versionName: '1.0.0', versionCode: 1);
}

VpnServerNode _vlessNode() => const VpnServerNode(
      id: 'de-fra-01',
      countryCode: 'DE',
      countryName: 'Germany',
      countryNameFa: 'آلمان',
      city: 'Frankfurt',
      cityFa: 'فرانکفورت',
      host: 'de.example.com',
      port: 443,
      latencyMs: 52,
      loadPercent: 24,
      singboxSection: 'outbounds',
      singboxConfig: {
        'type': 'vless',
        'server': 'de.example.com',
        'server_port': 443,
        'uuid': '11111111-1111-1111-1111-111111111111',
      },
    );

VpnServerNode _wireguardEndpointNode() => const VpnServerNode(
      id: 'nl-wg-01',
      countryCode: 'NL',
      countryName: 'Netherlands',
      countryNameFa: 'هلند',
      city: 'Amsterdam',
      cityFa: 'آمستردام',
      host: 'nl.example.com',
      port: 51820,
      latencyMs: 49,
      loadPercent: 18,
      singboxSection: 'endpoints',
      singboxConfig: {
        'type': 'wireguard',
        'address': ['10.7.0.2/32'],
        'private_key': 'test-private-key',
        'peers': [
          {
            'address': 'nl.example.com',
            'port': 51820,
            'public_key': 'test-public-key',
            'allowed_ips': ['0.0.0.0/0', '::/0'],
          },
        ],
      },
    );

/// Scrolls the nearest vertical scrollable until [finder] is on screen.
/// `ensureVisible` only works for widgets that are already built; long lists
/// build lazily, so the finder can still come back empty.
Future<void> _ensureVisibleInList(
  WidgetTester tester,
  Finder finder, {
  double delta = 300,
}) async {
  if (finder.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      finder,
      delta,
      scrollable: find.byType(Scrollable).first,
    );
  }
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
}

void main() {
  test('RemoteAppConfig defaults emailOtpEnabled to false', () {
    const cfg = RemoteAppConfig();
    expect(cfg.emailOtpEnabled, isFalse);
    final parsed = RemoteAppConfig.fromJson({'email_otp_enabled': true});
    expect(parsed.emailOtpEnabled, isTrue);
  });

  test('VpnServerNode guards against Iran flag mislabeling', () {
    const irNode = VpnServerNode(
      id: 'ir-1',
      countryCode: 'IR',
      countryName: 'Iran',
      countryNameFa: 'ایران',
      city: 'Tehran',
      cityFa: 'تهران',
      host: 'ir.example.com',
      port: 443,
      latencyMs: 12,
      loadPercent: 10,
    );
    expect(irNode.flagEmoji, '🌐');
    expect(_vlessNode().flagEmoji, '🇩🇪');
  });

  test('SingboxConfigBuilder produces valid sing-box 1.11 JSON for VLESS outbound', () {
    final raw = SingboxConfigBuilder.buildConfigJson(
      _vlessNode(),
      killSwitch: true,
    );
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    // Logging must stay on: it is the only way to explain a silent tunnel.
    expect(decoded['log']['disabled'], isFalse);
    expect(decoded['log']['level'], 'warn');

    final inbounds = decoded['inbounds'] as List;
    expect(inbounds.first['type'], 'tun');
    expect(inbounds.first['auto_route'], isTrue);
    expect(inbounds.first['strict_route'], isTrue);
    expect(inbounds.first['address'], contains('172.19.0.1/30'));
    expect(inbounds.first['address'], contains('fdfe:dcba:9876::1/126'));

    final outbounds = decoded['outbounds'] as List;
    expect(outbounds.first['type'], 'vless');
    expect(outbounds.first['tag'], 'proxy');
    expect(outbounds.any((o) => o['type'] == 'direct'), isTrue);
    expect(decoded.containsKey('endpoints'), isFalse);
  });

  test('SingboxConfigBuilder drops TLS fields the pinned core cannot parse', () {
    const realityNode = VpnServerNode(
      id: 'fi-hel-01',
      countryCode: 'FI',
      countryName: 'Finland',
      countryNameFa: 'فنلاند',
      city: 'Helsinki',
      cityFa: 'هلسینکی',
      host: 'fi.example.com',
      port: 443,
      latencyMs: 60,
      loadPercent: 20,
      singboxConfig: {
        'type': 'vless',
        'server': 'fi.example.com',
        'server_port': 443,
        'uuid': '11111111-1111-1111-1111-111111111111',
        'tls': {
          'enabled': true,
          'reality': {'enabled': true, 'public_key': 'pk', 'short_id': 'ab'},
          'server_name': 'example.com',
          'utls': {'enabled': true, 'fingerprint': 'chrome'},
          // sing-box 1.13+/1.15+ fields: unknown to the pinned libbox v1.11.15
          'certificate_public_key_sha256': ['AAAA'],
          'certificate_sha256': ['BBBB'],
        },
      },
    );

    final decoded =
        jsonDecode(SingboxConfigBuilder.buildConfigJson(realityNode)) as Map;
    final tls = (decoded['outbounds'] as List).first['tls'] as Map;

    expect(tls.containsKey('certificate_public_key_sha256'), isFalse);
    expect(tls.containsKey('certificate_sha256'), isFalse);
    // Everything sing-box 1.11 does understand must survive.
    expect(tls['enabled'], isTrue);
    expect(tls['server_name'], 'example.com');
    expect((tls['reality'] as Map)['public_key'], 'pk');
    expect((tls['utls'] as Map)['fingerprint'], 'chrome');
  });

  test('SingboxConfigBuilder routes the API host directly when provided', () {
    final decoded = jsonDecode(
      SingboxConfigBuilder.buildConfigJson(
        _vlessNode(),
        directDomain: 'api.example.com',
      ),
    ) as Map<String, dynamic>;
    final rules = (decoded['route'] as Map)['rules'] as List;
    expect(
      rules.any((r) =>
          r is Map &&
          r['outbound'] == 'direct' &&
          (r['domain'] as List?)?.contains('api.example.com') == true),
      isTrue,
    );
    expect((decoded['outbounds'] as List).first.containsKey('domain_resolver'), isFalse);
    final dnsRules = (decoded['dns'] as Map)['rules'] as List;
    expect(
      dnsRules.any(
        (r) => r is Map && r['outbound'] == 'any' && r['server'] == 'bootstrap-dns',
      ),
      isTrue,
    );
    expect(rules.any((r) => r is Map && (r['domain_suffix'] as List?)?.contains('.ir') == true), isTrue);
  });

  test('SingboxConfigBuilder supports WireGuard endpoints section', () {
    final raw = SingboxConfigBuilder.buildConfigJson(
      _wireguardEndpointNode(),
      killSwitch: false,
    );
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    final endpoints = decoded['endpoints'] as List;
    expect(endpoints.length, 1);
    expect(endpoints.first['type'], 'wireguard');
    expect(endpoints.first['tag'], 'proxy');
    expect(decoded['route']['final'], 'proxy');
    expect((decoded['inbounds'] as List).first['strict_route'], isFalse);
  });

  test('SingboxConfigBuilder fails closed when server has no real proxy outbound', () {
    const stubNode = VpnServerNode(
      id: 'stub-1',
      countryCode: 'DE',
      countryName: 'Germany',
      countryNameFa: 'آلمان',
      city: 'Frankfurt',
      cityFa: 'فرانکفورت',
      host: 'de.example.com',
      port: 443,
      latencyMs: 50,
      loadPercent: 10,
      singboxConfig: {},
    );
    expect(stubNode.hasRealOutbound, isFalse);
    expect(
      () => SingboxConfigBuilder.buildConfigJson(stubNode),
      throwsA(isA<StateError>()),
    );
  });

  test('AppController fails closed and surfaces native error reason on VPN failure', () async {
    final fakeNative = _FakeNativeBridge(
      nextConnectResult: const VpnConnectResult(
        connected: false,
        state: 'error',
        errorCode: 'TUN_NOT_ATTACHED',
        errorMessage: 'sing-box core started without opening a live TUN interface.',
      ),
    );
    final controller = AppController(
      api: _FakeApiClient(configToReturn: const RemoteAppConfig()),
      storage: _FakeStorage(),
      nativeBridge: fakeNative,
    );
    controller.selectServer(_vlessNode());

    await controller.toggleVpnConnection();

    expect(fakeNative.connectCalls, 1);
    expect(fakeNative.lastConfigJson, contains('"type":"vless"'));
    expect(controller.vpnPhase, VpnConnectionPhase.disconnected);
    expect(controller.connectedSince, isNull);
    expect(controller.errorMessage, contains('TUN_NOT_ATTACHED'));
  });

  test('AppController fails closed before calling native when server lacks outbound', () async {
    final fakeNative = _FakeNativeBridge(
      nextConnectResult: const VpnConnectResult(
        connected: true,
        state: 'connected',
      ),
    );
    final controller = AppController(
      api: _FakeApiClient(configToReturn: const RemoteAppConfig()),
      storage: _FakeStorage(),
      nativeBridge: fakeNative,
    );
    controller.selectServer(const VpnServerNode(
      id: 'bad-node',
      countryCode: 'DE',
      countryName: 'Germany',
      countryNameFa: 'آلمان',
      city: 'Berlin',
      cityFa: 'برلین',
      host: 'de.example.com',
      port: 443,
      latencyMs: 40,
      loadPercent: 12,
    ));

    await controller.toggleVpnConnection();

    expect(fakeNative.connectCalls, 0);
    expect(controller.vpnPhase, VpnConnectionPhase.disconnected);
    expect(controller.errorMessage, contains('NO_OUTBOUND_CONFIG'));
  });

  test('AppController marks connected ONLY when native confirms live tunnel', () async {
    final fakeNative = _FakeNativeBridge(
      nextConnectResult: const VpnConnectResult(
        connected: true,
        state: 'connected',
        coreVersion: '1.11.15',
      ),
    );
    final controller = AppController(
      api: _FakeApiClient(configToReturn: const RemoteAppConfig()),
      storage: _FakeStorage(),
      nativeBridge: fakeNative,
    );
    controller.selectServer(_vlessNode());

    await controller.toggleVpnConnection();

    expect(fakeNative.connectCalls, 1);
    expect(controller.vpnPhase, VpnConnectionPhase.connected);
    expect(controller.connectedSince, isNotNull);
    expect(controller.errorMessage, isNull);
  });

  test('AppController never reports connected when the tunnel carries no traffic', () async {
    final fakeNative = _FakeNativeBridge(
      nextConnectResult: const VpnConnectResult(
        connected: true,
        state: 'connected',
        coreVersion: '1.11.15',
        coreLogHint: 'TLS handshake failed for test host',
      ),
    );
    final fakeApi = _FakeApiClient(
      configToReturn: const RemoteAppConfig(),
      tunnelVerified: false,
    );
    final controller = AppController(
      api: fakeApi,
      storage: _FakeStorage(),
      nativeBridge: fakeNative,
    );
    controller.selectServer(_vlessNode());

    await controller.toggleVpnConnection();

    // native said "connected", but the probe through the tunnel never succeeded
    expect(fakeNative.connectCalls, 1);
    expect(fakeApi.tunnelProbes, greaterThan(0));
    expect(controller.vpnPhase, VpnConnectionPhase.degraded);
    expect(controller.connectedSince, isNull);
    expect(controller.errorMessage, contains('PROFILE_VLESS_TCP_NONE'));
    expect(controller.errorMessage, contains('CORE_TLS_FAILURE'));
    expect(fakeNative.verifiedNotificationCalls, 0);
  });

  test('AppController tears the tunnel down when the exit address never changes',
      () async {
    // The probe answers, but from the same address as before connecting: traffic
    // never rode the proxy, so this must NOT be shown as connected.
    final fakeNative = _FakeNativeBridge(
      nextConnectResult: const VpnConnectResult(
        connected: true,
        state: 'connected',
        coreVersion: '1.11.15',
      ),
    );
    final fakeApi = _FakeApiClient(
      configToReturn: const RemoteAppConfig(),
      tunnelVerified: true,
      exitChanged: false,
    );
    final controller = AppController(
      api: fakeApi,
      storage: _FakeStorage(),
      nativeBridge: fakeNative,
    );
    controller.selectServer(_vlessNode());

    await controller.toggleVpnConnection();

    expect(controller.vpnPhase, VpnConnectionPhase.degraded);
    expect(controller.connectedSince, isNull);
    expect(controller.errorMessage, contains('EXIT_ADDRESS_UNCHANGED'));
    // A tunnel that carries nothing must not keep hijacking traffic.
    expect(fakeNative.disconnectCalls, greaterThan(0));
  });

  test('AppController reports connected only when the exit address changed', () async {
    final fakeNative = _FakeNativeBridge(
      nextConnectResult: const VpnConnectResult(
        connected: true,
        state: 'connected',
        coreVersion: '1.11.15',
      ),
    );
    final fakeApi = _FakeApiClient(
      configToReturn: const RemoteAppConfig(),
      controlPlaneProbeOk: false,
    );
    final controller = AppController(
      api: fakeApi,
      storage: _FakeStorage(),
      nativeBridge: fakeNative,
    );
    controller.selectServer(_vlessNode());

    await controller.toggleVpnConnection();

    expect(controller.vpnPhase, VpnConnectionPhase.connected);
    expect(fakeNative.verifiedNotificationCalls, 1);
    // The first-party API is routed direct, so its probe must not gate VPN status.
    expect(fakeApi.controlPlaneProbeCalls, 0);
  });

  test('Cancelling while verifying disconnects instead of finishing the attempt',
      () async {
    final fakeNative = _FakeNativeBridge(
      nextConnectResult: const VpnConnectResult(
        connected: true,
        state: 'connected',
        coreVersion: '1.11.15',
      ),
    );
    final verificationResult = Completer<bool>();
    final verificationStarted = Completer<void>();
    final fakeApi = _FakeApiClient(
      configToReturn: const RemoteAppConfig(),
      tunnelVerificationResult: verificationResult,
      tunnelVerificationStarted: verificationStarted,
    );
    final controller = AppController(
      api: fakeApi,
      storage: _FakeStorage(),
      nativeBridge: fakeNative,
    );
    controller.selectServer(_vlessNode());

    // Hold verification open so cancellation is deterministic rather than
    // depending on how many microtasks the fake network probe takes.
    final connecting = controller.toggleVpnConnection();
    await verificationStarted.future;
    await controller.toggleVpnConnection();
    verificationResult.complete(true);
    await connecting;

    expect(controller.vpnPhase, VpnConnectionPhase.disconnected);
    expect(fakeNative.disconnectCalls, greaterThan(0));
  });

  test('A reachable tunnel probe can verify traffic when direct baseline is blocked', () async {
    final fakeNative = _FakeNativeBridge(
      nextConnectResult: const VpnConnectResult(
        connected: true,
        state: 'connected',
        coreVersion: '1.11.15',
      ),
    );
    final fakeApi = _FakeApiClient(configToReturn: const RemoteAppConfig());
    // Simulates the probe endpoint being unreachable while the tunnel was down.
    fakeApi.rememberBaselineFails = true;
    final controller = AppController(
      api: fakeApi,
      storage: _FakeStorage(),
      nativeBridge: fakeNative,
    );
    controller.selectServer(_vlessNode());

    await controller.toggleVpnConnection();

    expect(controller.vpnPhase, VpnConnectionPhase.connected);
    expect(fakeNative.disconnectCalls, 0);
  });

  test('Device identity survives a reinstall (hardware id is preferred)', () async {
    final storage = _RealAuthStorageForTest(_FakeNativeBridge());
    final first = await storage.getOrCreateDeviceId();
    expect(first, 'and-stable-android-id');

    // Simulate uninstall: secure storage is emptied, the platform id is not.
    storage.wipeForTest();
    final afterReinstall = await storage.getOrCreateDeviceId();
    expect(afterReinstall, first);
  });

  test('Device identity falls back to a stored random id without a platform id',
      () async {
    final bridge = _FakeNativeBridge()..hardwareId = null;
    final storage = _RealAuthStorageForTest(bridge);
    final first = await storage.getOrCreateDeviceId();
    expect(first.startsWith('and-'), isTrue);
    expect(first, isNot('and-null'));
    expect(await storage.getOrCreateDeviceId(), first);
  });

  test('A dead session empties the UI and offers sign-in instead of a blank list',
      () async {
    final fakeApi = _FakeApiClient(configToReturn: const RemoteAppConfig());
    fakeApi.serversError = const ApiException(401, 'Device session revoked');
    fakeApi.entitlementError = const ApiException(401, 'Device session revoked');
    final fakeStorage = _FakeStorage();
    final controller = AppController(
      api: fakeApi,
      storage: fakeStorage,
      nativeBridge: _FakeNativeBridge(),
    );
    fakeStorage.session = const AuthSession(
      accessToken: 'stale-token',
      refreshToken: 'r',
      userId: 'u1',
      email: 'user@example.com',
    );
    await controller.bootstrap();

    expect(controller.session, isNull);
    expect(controller.sessionInvalid, isTrue);
    expect(controller.errorMessage, isNotNull);
  });

  test('refreshServersOnly loads servers regardless of entitlement', () async {
    final fakeApi = _FakeApiClient(configToReturn: const RemoteAppConfig());
    fakeApi.serversToReturn = [_vlessNode()];
    final fakeStorage = _FakeStorage();
    final controller = AppController(
      api: fakeApi,
      storage: fakeStorage,
      nativeBridge: _FakeNativeBridge(),
    );
    const sess = AuthSession(
      accessToken: 'token',
      refreshToken: 'r',
      userId: 'u1',
      email: 'user@example.com',
    );
    fakeStorage.session = sess;
    controller.session = sess;
    // entitlement says "cannot connect", but servers must still be listed.
    await controller.refreshServersOnly();
    expect(controller.servers, isNotEmpty);
  });

  test('Tunnel with no exit-ip answer is not claimed as connected', () async {
    final fakeNative = _FakeNativeBridge(
      nextConnectResult: const VpnConnectResult(
        connected: true,
        state: 'connected',
        coreVersion: '1.11.15',
      ),
    );
    final fakeApi = _FakeApiClient(
      configToReturn: const RemoteAppConfig(),
      tunnelVerified: true,
    )..proxiedExit = null; // nothing proves the traffic left the device
    final controller = AppController(
      api: fakeApi,
      storage: _FakeStorage(),
      nativeBridge: fakeNative,
    );
    controller.selectServer(_vlessNode());

    await controller.toggleVpnConnection();

    expect(controller.vpnPhase, VpnConnectionPhase.degraded);
    expect(fakeNative.disconnectCalls, greaterThan(0));
  });

  test('A failed attempt is retried, not "cancelled" into a no-op', () async {
    final fakeNative = _FakeNativeBridge(
      nextConnectResult: const VpnConnectResult(
        connected: true,
        state: 'connected',
        coreVersion: '1.11.15',
      ),
    );
    final fakeApi = _FakeApiClient(
      configToReturn: const RemoteAppConfig(),
      tunnelVerified: true,
      exitChanged: false,
    );
    final controller = AppController(
      api: fakeApi,
      storage: _FakeStorage(),
      nativeBridge: fakeNative,
    );
    controller.selectServer(_vlessNode());

    await controller.toggleVpnConnection(); // fails, marked failed-closed
    expect(controller.vpnPhase, VpnConnectionPhase.degraded);
    final callsAfterFailure = fakeNative.connectCalls;

    // CTA reads "Retry" here, so this tap must start a new attempt (and fail again
    // for the same reason, which is fine — what matters is that it did try).
    await controller.toggleVpnConnection();
    expect(fakeNative.connectCalls, callsAfterFailure + 1);
    expect(controller.vpnPhase, VpnConnectionPhase.degraded);
  });

  testWidgets('HomeScreen displays real VPN error banner when connection fails closed',
      (tester) async {
    final fakeNative = _FakeNativeBridge(
      nextConnectResult: const VpnConnectResult(
        connected: false,
        state: 'error',
        errorCode: 'INVALID_SINGBOX_CONFIG',
        errorMessage: 'bad outbound uuid',
      ),
    );
    final controller = AppController(
      api: _FakeApiClient(configToReturn: const RemoteAppConfig()),
      storage: _FakeStorage(),
      nativeBridge: fakeNative,
    );
    controller.servers = [_vlessNode()];
    controller.selectServer(_vlessNode());
    await controller.toggleVpnConnection();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HomeScreen(
            controller: controller,
            onOpenLocations: () {},
            onOpenAccount: () {},
          ),
        ),
      ),
    );

    expect(find.byKey(const Key('vpn_error_banner')), findsOneWidget);
    expect(find.textContaining('INVALID_SINGBOX_CONFIG'), findsOneWidget);
  });

  testWidgets('LoginScreen hides Email OTP when remote flag is false',
      (tester) async {
    final controller = AppController(
      api: _FakeApiClient(
        configToReturn: const RemoteAppConfig(emailOtpEnabled: false),
      ),
      storage: _FakeStorage(),
    );
    await controller.bootstrap();

    await tester.pumpWidget(
      MaterialApp(home: LoginScreen(controller: controller)),
    );

    expect(find.byKey(const Key('google_signin_btn')), findsOneWidget);
    expect(find.byKey(const Key('email_otp_input')), findsNothing);
  });

  testWidgets('LoginScreen reveals Email OTP when remote flag is true',
      (tester) async {
    final controller = AppController(
      api: _FakeApiClient(
        configToReturn: const RemoteAppConfig(emailOtpEnabled: true),
      ),
      storage: _FakeStorage(),
    );
    await controller.bootstrap();

    await tester.pumpWidget(
      MaterialApp(home: LoginScreen(controller: controller)),
    );

    expect(find.byKey(const Key('google_signin_btn')), findsOneWidget);
    expect(find.byKey(const Key('email_otp_input')), findsOneWidget);
    expect(find.byKey(const Key('request_otp_btn')), findsOneWidget);
  });

  test('UserEntitlement computes usageRatio safely (3d 1GiB trial -> 100MiB free)', () {
    const trial = UserEntitlement(
      isPaid: false,
      isTrial: true,
      trialTotalDays: 3,
      dailyLimitMb: 1024,
      dailyUsedMb: 256,
    );
    expect(trial.usageRatio, closeTo(0.25, 0.001));

    const free = UserEntitlement();
    expect(free.trialTotalDays, 3);
    expect(free.dailyLimitMb, 100);

    const paid = UserEntitlement(
      isPaid: true,
      dailyLimitMb: 0,
      dailyUsedMb: 500,
    );
    expect(paid.usageRatio, 0);
  });

  test('PersiaTheme uses bundled Vazirmatn and PlusJakartaSans font families', () {
    final faTheme = PersiaTheme.buildTheme(
      brightness: Brightness.light,
      isPersian: true,
    );
    expect(faTheme.textTheme.bodyMedium?.fontFamily, PersiaTheme.persianFontFamily);
    expect(faTheme.textTheme.bodyMedium?.fontFamily, 'Vazirmatn');
    expect(
      faTheme.textTheme.bodyMedium?.fontFamilyFallback,
      contains('PlusJakartaSans'),
    );

    final enTheme = PersiaTheme.buildTheme(
      brightness: Brightness.dark,
      isPersian: false,
    );
    expect(enTheme.textTheme.bodyMedium?.fontFamily, PersiaTheme.latinFontFamily);
    expect(enTheme.textTheme.bodyMedium?.fontFamily, 'PlusJakartaSans');
    expect(
      enTheme.textTheme.bodyMedium?.fontFamilyFallback,
      contains('Vazirmatn'),
    );
  });

  test('VpnServerNode.fromJson parses backend config_section and outbound', () {
    final node = VpnServerNode.fromJson({
      'id': 'nl-wg-live',
      'country_code': 'NL',
      'country_name': 'Netherlands',
      'city': 'Amsterdam',
      'host': 'nl.example.com',
      'port': 51820,
      'latency_ms': 42,
      'load_percent': 19,
      'config_section': 'endpoints',
      'outbound': {
        'type': 'wireguard',
        'tag': 'nl-wg-live',
        'address': ['10.7.0.2/32'],
        'private_key': 'priv-key',
        'peers': [
          {
            'address': 'nl.example.com',
            'port': 51820,
            'public_key': 'pub-key',
          },
        ],
      },
    });
    expect(node.singboxSection, 'endpoints');
    expect(node.hasRealOutbound, isTrue);
    expect(node.singboxConfig['type'], 'wireguard');
  });

  test('NativeBridge.normalizeRiskSignals maps strictly to backend 4 boolean keys', () {
    final normalized = NativeBridge.normalizeRiskSignals({
      'rooted': true,
      'emulator': false,
      'adb_enabled': true,
      'hooking_detected': false,
      'extra_unsupported_key': 'drop-me',
    });
    expect(normalized.keys.toSet(), {
      'is_rooted',
      'is_emulator',
      'is_debugger_attached',
      'is_hooking_detected',
    });
    expect(normalized['is_rooted'], isTrue);
    expect(normalized['is_emulator'], isFalse);
    expect(normalized['is_debugger_attached'], isTrue);
    expect(normalized['is_hooking_detected'], isFalse);
  });

  test('UserEntitlement.fromJson parses two-phase trial, post-trial free allowance, and paid payloads', () {
    final trial = UserEntitlement.fromJson({
      'user_id': 'u-1',
      'email': 'test@example.com',
      'trial_eligible': false,
      'subscription': {
        'kind': 'trial',
        'status': 'active',
        'trial_phase': 'trial',
        'plan_name_en': 'Free Trial',
        'days_left': 2,
        'trial_days': 3,
        'daily_limit_mb': 1024,
        'is_unlimited': false,
        'data_limit_bytes': 3 * 1024 * 1024 * 1024,
        'used_traffic_bytes': 512 * 1024 * 1024,
        'has_gaming': false,
      },
    });
    expect(trial.isTrial, isTrue);
    expect(trial.isFreeActive, isFalse);
    expect(trial.isPaid, isFalse);
    expect(trial.canConnect, isTrue);
    expect(trial.hasGaming, isFalse);
    expect(trial.dailyLimitMb, 1024);
    expect(trial.dailyUsedMb, 512);
    expect(trial.daysLeft, 2);
    expect(trial.trialTotalDays, 3);

    final postTrialFree = UserEntitlement.fromJson({
      'user_id': 'u-1b',
      'email': 'free@example.com',
      'trial_eligible': false,
      'subscription': {
        'kind': 'free',
        'status': 'active',
        'trial_phase': 'post_trial',
        'plan_name_en': 'Free Allowance',
        'days_left': 3650,
        'trial_days': 3,
        'daily_limit_mb': 100,
        'post_trial_daily_mb': 100,
        'is_unlimited': false,
        'data_limit_bytes': 100 * 1024 * 1024,
        'used_traffic_bytes': 25 * 1024 * 1024,
        'has_gaming': true, // Client must still reject gaming for non-paid
      },
    });
    expect(postTrialFree.isFreeActive, isTrue);
    expect(postTrialFree.isPaid, isFalse);
    expect(postTrialFree.isTrial, isFalse);
    expect(postTrialFree.canConnect, isTrue);
    expect(postTrialFree.hasGaming, isFalse);
    expect(postTrialFree.dailyLimitMb, 100);
    expect(postTrialFree.dailyUsedMb, 25);

    final paid = UserEntitlement.fromJson({
      'user_id': 'u-2',
      'subscription': {
        'kind': 'paid',
        'status': 'active',
        'plan_name_en': 'Monthly Pro',
        'days_left': 29,
        'is_unlimited': true,
        'has_gaming': true,
      },
    });
    expect(paid.isPaid, isTrue);
    expect(paid.isFreeActive, isFalse);
    expect(paid.canConnect, isTrue);
    expect(paid.hasGaming, isTrue);
    expect(paid.dailyLimitMb, 0);
    expect(paid.planName, 'Monthly Pro');
  });

  test('ApiClient serializes concurrent 401 refresh and retries both callers', () async {
    int refreshCalls = 0;
    AuthSession? currentSession = const AuthSession(
      accessToken: 'expired-access-1',
      refreshToken: 'refresh-token-1',
      userId: 'user-1',
      email: 'u@example.com',
    );
    int expiredCallbacks = 0;

    final mockHttp = MockClient((request) async {
      if (request.url.path == '/v1/auth/refresh') {
        refreshCalls += 1;
        await Future<void>.delayed(const Duration(milliseconds: 25));
        return http.Response(
          jsonEncode({
            'access_token': 'fresh-access-2',
            'refresh_token': 'refresh-token-2',
            'expires_in_seconds': 900,
            'user': {'id': 'user-1', 'email': 'u@example.com'},
          }),
          200,
        );
      }
      if (request.headers['Authorization'] == 'Bearer expired-access-1') {
        return http.Response(jsonEncode({'detail': 'Token expired'}), 401);
      }
      if (request.headers['Authorization'] == 'Bearer fresh-access-2') {
        return http.Response(
          jsonEncode({
            'user_id': 'user-1',
            'email': 'u@example.com',
            'subscription': {'kind': 'paid', 'days_left': 30, 'is_unlimited': true},
          }),
          200,
        );
      }
      return http.Response('unexpected', 500);
    });

    final client = ApiClient(
      nativeBridge: _FakeNativeBridge(),
      httpClient: mockHttp,
      baseUrlOverride: 'https://api.persiaping.test',
      sessionGetter: () => currentSession,
      deviceIdGetter: () async => 'device-abc-12345',
      onSessionUpdated: (updated) async {
        currentSession = updated;
      },
      onSessionExpired: () async {
        expiredCallbacks += 1;
      },
    );

    final results = await Future.wait([
      client.fetchEntitlement('expired-access-1'),
      client.fetchEntitlement('expired-access-1'),
    ]);

    expect(refreshCalls, 1);
    expect(expiredCallbacks, 0);
    expect(currentSession?.accessToken, 'fresh-access-2');
    expect(currentSession?.refreshToken, 'refresh-token-2');
    expect(results.every((e) => e.isPaid), isTrue);
  });

  test('ApiClient triggers onSessionExpired when refresh returns 401', () async {
    int expiredCallbacks = 0;
    const initialSession = AuthSession(
      accessToken: 'expired-access',
      refreshToken: 'revoked-refresh',
      userId: 'user-1',
      email: 'u@example.com',
    );

    final mockHttp = MockClient((request) async {
      if (request.url.path == '/v1/auth/refresh') {
        return http.Response(jsonEncode({'detail': 'Session revoked'}), 401);
      }
      return http.Response(jsonEncode({'detail': 'Expired'}), 401);
    });

    final client = ApiClient(
      nativeBridge: _FakeNativeBridge(),
      httpClient: mockHttp,
      baseUrlOverride: 'https://api.persiaping.test',
      sessionGetter: () => initialSession,
      deviceIdGetter: () async => 'device-abc-12345',
      onSessionUpdated: (_) async {},
      onSessionExpired: () async {
        expiredCallbacks += 1;
      },
    );

    await expectLater(
      () => client.fetchEntitlement('expired-access'),
      throwsA(isA<ApiException>()),
    );
    expect(expiredCallbacks, 1);
  });

  test('AppController.runSpeedTest measures real /v1/speedfile bytes and fails clearly on error', () async {
    bool failSpeedfile = false;
    final mockHttp = MockClient((request) async {
      if (request.url.path == '/v1/health') {
        return http.Response(jsonEncode({'status': 'ok'}), 200);
      }
      if (request.url.path == '/v1/speedfile') {
        if (failSpeedfile) {
          return http.Response('unavailable', 503);
        }
        return http.Response.bytes(Uint8List(256 * 1024), 200);
      }
      return http.Response('{}', 200);
    });

    final storage = _FakeStorage();
    await storage.saveSession(const AuthSession(
      accessToken: 'valid-token',
      refreshToken: 'valid-refresh',
      userId: 'user-1',
      email: 'u@example.com',
    ));

    final api = ApiClient(
      nativeBridge: _FakeNativeBridge(),
      httpClient: mockHttp,
      baseUrlOverride: 'https://api.persiaping.test',
    );
    final controller = AppController(
      api: api,
      storage: storage,
      nativeBridge: _FakeNativeBridge(),
    );
    controller.session = await storage.readSession();

    await controller.runSpeedTest();
    expect(controller.errorMessage, isNull);
    expect(controller.lastSpeedTest, isNotNull);
    expect(controller.lastSpeedTest!.isMeasured, isTrue);
    expect(controller.lastSpeedTest!.bytesDownloaded, 256 * 1024);
    expect(controller.lastSpeedTest!.downloadMbps, greaterThan(0));

    // Error path must surface failure message and not fabricate a new speed test
    final prevResult = controller.lastSpeedTest;
    failSpeedfile = true;
    await controller.runSpeedTest();
    expect(controller.errorMessage, isNotNull);
    expect(controller.lastSpeedTest, same(prevResult));
  });

  testWidgets('PersiaPingApp shows maintenance gate when maintenanceMode is true',
      (tester) async {
    final controller = AppController(
      api: _FakeApiClient(
        configToReturn: const RemoteAppConfig(
          maintenanceMode: true,
          maintenanceMessage: 'Scheduled upgrade in progress.',
        ),
      ),
      storage: _FakeStorage(),
      nativeBridge: _FakeNativeBridge(),
    );

    await tester.pumpWidget(PersiaPingApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('maintenance_gate_screen')), findsOneWidget);
    expect(find.text('Scheduled upgrade in progress.'), findsOneWidget);
  });

  testWidgets('PersiaPingApp shows force-update gate when minSupportedVersion exceeds app version',
      (tester) async {
    final controller = AppController(
      api: _FakeApiClient(
        configToReturn: const RemoteAppConfig(
          minSupportedVersion: '2.0.0',
          latestVersion: '2.0.0',
        ),
      ),
      storage: _FakeStorage(),
      nativeBridge: _FakeNativeBridge(),
    );

    await tester.pumpWidget(PersiaPingApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('force_update_gate_screen')), findsOneWidget);
  });

  testWidgets('AccountScreen two-step deleteAccount calls POST /v1/account/delete, clears storage, and returns to LoginScreen',
      (tester) async {
    int deleteCalls = 0;
    final mockHttp = MockClient((request) async {
      if (request.url.path == '/v1/account/delete' && request.method == 'POST') {
        deleteCalls += 1;
        return http.Response(jsonEncode({'deleted': true}), 200);
      }
      return http.Response('{}', 200);
    });

    final storage = _FakeStorage();
    const initialSession = AuthSession(
      accessToken: 'tok-del',
      refreshToken: 'ref-del',
      userId: 'u-del-1',
      email: 'del@example.com',
    );
    await storage.saveSession(initialSession);

    final controller = AppController(
      api: ApiClient(
        nativeBridge: _FakeNativeBridge(),
        httpClient: mockHttp,
        baseUrlOverride: 'https://api.persiaping.test',
      ),
      storage: storage,
      nativeBridge: _FakeNativeBridge(),
    );
    controller.session = initialSession;
    controller.isPersian = false;

    await tester.pumpWidget(
      MaterialApp(
        home: AnimatedBuilder(
          animation: controller,
          builder: (_, __) => controller.isAuthenticated
              ? Scaffold(body: AccountScreen(controller: controller))
              : LoginScreen(controller: controller),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Scroll to and tap Delete Account
    final deleteBtn = find.byKey(const Key('delete_account_btn'));
    await _ensureVisibleInList(tester, deleteBtn);
    await tester.tap(deleteBtn);
    await tester.pumpAndSettle();

    // Step 1 confirmation dialog
    expect(find.byKey(const Key('delete_account_step1_dialog')), findsOneWidget);
    await tester.tap(find.byKey(const Key('delete_account_step1_confirm')));
    await tester.pumpAndSettle();

    // Step 2 final confirmation dialog
    expect(find.byKey(const Key('delete_account_step2_dialog')), findsOneWidget);
    await tester.tap(find.byKey(const Key('delete_account_step2_confirm')));
    await tester.pumpAndSettle();

    expect(deleteCalls, 1);
    expect(controller.session, isNull);
    expect(await storage.readSession(), isNull);
    expect(find.byType(LoginScreen), findsOneWidget);
  });

  testWidgets('AccountScreen surfaces server error verbatim when account deletion fails',
      (tester) async {
    final mockHttp = MockClient((request) async {
      if (request.url.path == '/v1/account/delete' && request.method == 'POST') {
        return http.Response(
          jsonEncode({'detail': 'Upstream purge temporarily locked'}),
          503,
        );
      }
      return http.Response('{}', 200);
    });

    final storage = _FakeStorage();
    const activeSession = AuthSession(
      accessToken: 'tok-fail',
      refreshToken: 'ref-fail',
      userId: 'u-del-2',
      email: 'fail@example.com',
    );
    await storage.saveSession(activeSession);

    final controller = AppController(
      api: ApiClient(
        nativeBridge: _FakeNativeBridge(),
        httpClient: mockHttp,
        baseUrlOverride: 'https://api.persiaping.test',
      ),
      storage: storage,
      nativeBridge: _FakeNativeBridge(),
    );
    controller.session = activeSession;
    controller.isPersian = false;

    await tester.pumpWidget(
      MaterialApp(
        home: AnimatedBuilder(
          animation: controller,
          builder: (_, __) => Scaffold(body: AccountScreen(controller: controller)),
        ),
      ),
    );

    final deleteBtn = find.byKey(const Key('delete_account_btn'));
    await _ensureVisibleInList(tester, deleteBtn);
    await tester.tap(deleteBtn);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('delete_account_step1_confirm')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('delete_account_step2_confirm')));
    await tester.pumpAndSettle();

    // Session MUST stay intact and server error must appear verbatim
    expect(controller.session, isNotNull);
    // The banner sits at the top of the list, which is scrolled to the bottom
    // after tapping the delete row.
    await _ensureVisibleInList(
      tester,
      find.byKey(const Key('account_error_banner')),
      delta: -300,
    );
    expect(find.byKey(const Key('account_error_banner')), findsOneWidget);
    expect(find.text('Upstream purge temporarily locked'), findsOneWidget);
  });

  testWidgets('Second-device 409/429 bind maps localized message and triggers paywall sheet in LocationsScreen',
      (tester) async {
    bool returnCooldown = false;
    final mockHttp = MockClient((request) async {
      if (request.url.path == '/v1/me') {
        return http.Response(
          jsonEncode({
            'user_id': 'u-2dev',
            'email': 'two@example.com',
            'devices_used': 1,
            'max_devices': 1,
            'subscription': {
              'kind': 'trial',
              'status': 'active',
              'days_left': 2,
              'max_devices': 1,
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }
      if (request.url.path == '/v1/servers') {
        return http.Response(jsonEncode({'detail': 'Device is not bound'}), 409);
      }
      if (request.url.path == '/v1/devices/bind') {
        if (returnCooldown) {
          return http.Response(
            jsonEncode({
              'detail': {
                'code': 'SLOT_COOLDOWN',
                'message': 'Cooldown active',
                'retry_after_seconds': 7200,
              },
            }),
            429,
            headers: {'Retry-After': '7200'},
          );
        }
        return http.Response(
          jsonEncode({
            'detail': {
              'code': 'DEVICE_LIMIT_REACHED',
              'message': 'No active device slot available.',
            },
          }),
          409,
        );
      }
      if (request.url.path == '/v1/plans') {
        return http.Response(
          jsonEncode([
            {
              'id': 'plan-2u',
              'code': 'monthly_2u',
              'name_fa': 'ماهانه ۲ کاربره',
              'name_en': 'Monthly 2 Devices',
              'duration_days': 30,
              'max_devices': 2,
              'price_toman': 290000,
            },
          ]),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }
      return http.Response('{}', 200);
    });

    final storage = _FakeStorage();
    const sess = AuthSession(
      accessToken: 'tok-2dev',
      refreshToken: 'ref-2dev',
      userId: 'u-2dev',
      email: 'two@example.com',
    );
    await storage.saveSession(sess);

    final controller = AppController(
      api: ApiClient(
        nativeBridge: _FakeNativeBridge(),
        httpClient: mockHttp,
        baseUrlOverride: 'https://api.persiaping.test',
      ),
      storage: storage,
      nativeBridge: _FakeNativeBridge(),
    );
    controller.session = sess;
    controller.isPersian = false;

    await controller.refreshUserData();
    expect(controller.servers, isEmpty);
    expect(controller.bindBlockCode, 'DEVICE_LIMIT_REACHED');
    expect(controller.paywallPromptPending, isTrue);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LocationsScreen(
            controller: controller,
            onServerSelected: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Paywall sheet automatically opened with plan & Manage Devices button
    expect(find.byKey(const Key('device_limit_paywall_sheet')), findsOneWidget);
    expect(find.text('Monthly 2 Devices'), findsOneWidget);
    expect(find.byKey(const Key('paywall_manage_devices_btn')), findsOneWidget);

    // Dismiss sheet and verify 429 SLOT_COOLDOWN maps Retry-After hours
    Navigator.of(tester.element(find.byKey(const Key('device_limit_paywall_sheet')))).pop();
    await tester.pumpAndSettle();

    returnCooldown = true;
    await controller.refreshUserData();
    expect(controller.bindBlockCode, 'SLOT_COOLDOWN');
    expect(controller.bindRetryAfterSeconds, 7200);
    expect(controller.bindBlockMessage, contains('2 hour(s)'));
  });

  testWidgets('DevicesScreen lists devices, protects current device, and deletes secondary device with confirmation',
      (tester) async {
    final activeDevices = <Map<String, dynamic>>[
      {
        'id': 'dev-current',
        'device_label': 'Pixel 9 Pro',
        'platform': 'android',
        'slot_index': 1,
        'is_current': true,
        'last_seen_at': '2026-12-09T01:00:00Z',
      },
      {
        'id': 'dev-old',
        'device_label': 'Galaxy S23',
        'platform': 'android',
        'slot_index': 2,
        'is_current': false,
        'last_seen_at': '2026-12-08T12:00:00Z',
      },
    ];
    final deletedIds = <String>[];

    final mockHttp = MockClient((request) async {
      if (request.url.path == '/v1/devices' && request.method == 'GET') {
        return http.Response(jsonEncode(activeDevices), 200);
      }
      if (request.url.path == '/v1/devices/dev-old' && request.method == 'DELETE') {
        deletedIds.add('dev-old');
        activeDevices.removeWhere((d) => d['id'] == 'dev-old');
        return http.Response('', 204);
      }
      if (request.url.path == '/v1/me') {
        return http.Response(
          jsonEncode({
            'user_id': 'u-dev',
            'email': 'dev@example.com',
            'devices_used': activeDevices.length,
            'max_devices': 2,
          }),
          200,
        );
      }
      return http.Response('{}', 200);
    });

    final storage = _FakeStorage();
    const sess = AuthSession(
      accessToken: 'tok-dev',
      refreshToken: 'ref-dev',
      userId: 'u-dev',
      email: 'dev@example.com',
    );
    await storage.saveSession(sess);

    final controller = AppController(
      api: ApiClient(
        nativeBridge: _FakeNativeBridge(),
        httpClient: mockHttp,
        baseUrlOverride: 'https://api.persiaping.test',
      ),
      storage: storage,
      nativeBridge: _FakeNativeBridge(),
    );
    controller.session = sess;
    controller.isPersian = false;

    await tester.pumpWidget(
      MaterialApp(home: DevicesScreen(controller: controller)),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('devices_cooldown_notice')), findsOneWidget);
    expect(find.text('Pixel 9 Pro'), findsOneWidget);
    expect(find.text('Galaxy S23'), findsOneWidget);
    expect(find.byKey(const Key('current_device_non_removable')), findsOneWidget);
    expect(find.byKey(const Key('remove_device_dev-current')), findsNothing);
    expect(find.byKey(const Key('remove_device_dev-old')), findsOneWidget);

    await tester.tap(find.byKey(const Key('remove_device_dev-old')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('remove_device_confirm_dialog')), findsOneWidget);

    await tester.tap(find.byKey(const Key('confirm_remove_device_btn')));
    await tester.pumpAndSettle();

    expect(deletedIds, ['dev-old']);
    expect(find.text('Galaxy S23'), findsNothing);
    expect(find.text('Pixel 9 Pro'), findsOneWidget);
  });

  test('SingboxConfigBuilder configures Shadowsocks outbound with DoH DNS and IPv6 TUN', () {
    const ssNode = VpnServerNode(
      id: 'fi-ss-01',
      countryCode: 'FI',
      countryName: 'Finland',
      countryNameFa: 'فنلاند',
      city: 'Helsinki',
      cityFa: 'هلسینکی',
      host: 'fi.example.com',
      port: 8388,
      latencyMs: 61,
      loadPercent: 14,
      singboxSection: 'outbounds',
      singboxConfig: {
        'type': 'shadowsocks',
        'server': 'fi.example.com',
        'server_port': 8388,
        'method': '2022-blake3-aes-128-gcm',
        'password': 'test-ss-password',
      },
    );

    final raw = SingboxConfigBuilder.buildConfigJson(ssNode, killSwitch: true);
    final decoded = jsonDecode(raw) as Map<String, dynamic>;

    final dnsServers = decoded['dns']['servers'] as List;
    final remoteDns = dnsServers.firstWhere((s) => s['tag'] == 'remote-dns');
    expect(remoteDns['address'], 'https://1.1.1.1/dns-query');
    expect(remoteDns['detour'], 'proxy');

    final routeRules = decoded['route']['rules'] as List;
    expect(
      routeRules.any((r) => r['protocol'] == 'dns' && r['action'] == 'hijack-dns'),
      isTrue,
    );
    expect(decoded['route']['final'], 'proxy');

    final tun = (decoded['inbounds'] as List).first as Map<String, dynamic>;
    expect(tun['address'], contains('172.19.0.1/30'));
    expect(tun['address'], contains('fdfe:dcba:9876::1/126'));

    final outbounds = decoded['outbounds'] as List;
    expect(outbounds.first['type'], 'shadowsocks');
    expect(outbounds.first['tag'], 'proxy');
  });

  testWidgets('AboutLicensesScreen renders GPL-3.0, sing-box credit, source link, and opens URLs in EN and FA',
      (tester) async {
    final openedUris = <Uri>[];
    final controller = AppController(
      api: _FakeApiClient(configToReturn: const RemoteAppConfig()),
      storage: _FakeStorage(),
      nativeBridge: _FakeNativeBridge(),
    );
    controller.isPersian = false;

    await tester.pumpWidget(
      MaterialApp(
        home: AboutLicensesScreen(
          controller: controller,
          urlOpener: (uri) async {
            openedUris.add(uri);
            return true;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('About & Licenses'), findsOneWidget);
    expect(find.textContaining('GNU GPL v3.0'), findsOneWidget);
    expect(find.textContaining('SagerNet/sing-box'), findsWidgets);
    expect(find.textContaining('Vazirmatn'), findsOneWidget);
    expect(find.textContaining('Plus Jakarta Sans'), findsOneWidget);

    await tester.tap(find.byKey(const Key('about_singbox_link')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('about_source_link')));
    await tester.pumpAndSettle();

    expect(openedUris.map((u) => u.toString()).toList(), [
      AppEnv.singboxRepoUrl,
      AppEnv.sourceRepoUrl,
    ]);

    // Switch to Persian (RTL) and verify localized About & Licenses content
    controller.isPersian = true;
    await tester.pumpWidget(
      MaterialApp(
        home: AboutLicensesScreen(
          controller: controller,
          urlOpener: (uri) async => true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('درباره برنامه و مجوزها'), findsOneWidget);
    expect(find.textContaining('sing-box'), findsWidgets);
    await tester.scrollUntilVisible(
      find.byKey(const Key('about_flutter_licenses_btn')),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.byKey(const Key('about_flutter_licenses_btn')), findsOneWidget);
  });

  testWidgets('SettingsScreen navigates to AboutLicensesScreen when tile is tapped',
      (tester) async {
    final controller = AppController(
      api: _FakeApiClient(configToReturn: const RemoteAppConfig()),
      storage: _FakeStorage(),
      nativeBridge: _FakeNativeBridge(),
    );
    controller.isPersian = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: SettingsScreen(controller: controller)),
      ),
    );
    await tester.pumpAndSettle();

    final tile = find.byKey(const Key('settings_about_licenses_tile'));
    await _ensureVisibleInList(tester, tile);
    await tester.tap(tile);
    await tester.pumpAndSettle();

    expect(find.byType(AboutLicensesScreen), findsOneWidget);
    expect(find.byKey(const Key('about_singbox_link')), findsOneWidget);
  });

  test('VpnServerNode.fromJson parses backend categories, icon_type, and Iran gateway metadata', () {
    final iranNode = VpnServerNode.fromJson({
      'id': 'ir-tehran-01',
      'country_code': 'IR',
      'country_en': 'Iran',
      'country_fa': 'ایران',
      'city_en': 'Tehran',
      'city_fa': 'تهران',
      'flag': null,
      'icon_type': 'shield',
      'subtitle_en': 'For Iranians abroad',
      'subtitle_fa': 'ویژه ایرانیان خارج از کشور',
      'categories': ['all', 'iran'],
      'config_section': 'outbounds',
      'outbound': {'type': 'vless', 'server': 'ir.example.com', 'server_port': 443},
    });
    expect(iranNode.isIranGateway, isTrue);
    expect(iranNode.isGaming, isFalse);
    expect(iranNode.iconType, 'shield');
    expect(iranNode.localizedSubtitle(false), 'For Iranians abroad');
    expect(iranNode.localizedSubtitle(true), 'ویژه ایرانیان خارج از کشور');

    final gamingNode = VpnServerNode.fromJson({
      'id': 'de-game-01',
      'country_code': 'DE',
      'country_en': 'Germany',
      'country_fa': 'آلمان',
      'city_en': 'Frankfurt Gaming',
      'city_fa': 'فرانکفورت گیمینگ',
      'categories': ['all', 'gaming'],
      'config_section': 'outbounds',
      'outbound': {'type': 'wireguard', 'server': 'g.example.com', 'server_port': 51820},
    });
    expect(gamingNode.isGaming, isTrue);
    expect(gamingNode.isIranGateway, isFalse);
    // The home screen badge renders the uppercase sing-box outbound type.
    expect(gamingNode.protocolLabel, 'WIREGUARD');
  });

  testWidgets('OnboardingScreen walks through all 5 steps and persists selected preferences',
      (tester) async {
    final storage = _FakeStorage();
    final controller = AppController(
      api: _FakeApiClient(configToReturn: const RemoteAppConfig()),
      storage: storage,
      nativeBridge: _FakeNativeBridge(),
    );
    controller.isPersian = false;
    controller.onboardingSeen = false;

    await tester.pumpWidget(
      MaterialApp(home: OnboardingScreen(controller: controller)),
    );
    await tester.pumpAndSettle();

    // Step 0 -> Step 1 (Security Architecture)
    expect(find.byKey(const Key('onboarding_flow')), findsOneWidget);
    await tester.tap(find.byKey(const Key('onboarding_primary_cta')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('onboarding_security_architecture')), findsOneWidget);

    // Step 1 -> Step 2 (Goal selection)
    await tester.tap(find.byKey(const Key('onboarding_primary_cta')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('onboarding_goal_gaming')));
    await tester.pumpAndSettle();

    // Step 2 -> Step 3 (Network selection)
    await tester.tap(find.byKey(const Key('onboarding_primary_cta')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('onboarding_network_irancell')));
    await tester.pumpAndSettle();

    // Step 3 -> Step 4 (Welcome Gift + Summary)
    await tester.tap(find.byKey(const Key('onboarding_primary_cta')));
    await tester.pumpAndSettle();

    // Step 4 completion
    await tester.tap(find.byKey(const Key('onboarding_primary_cta')));
    await tester.pumpAndSettle();

    expect(controller.onboardingSeen, isTrue);
    expect(controller.onboardingGoal, 'gaming');
    expect(controller.onboardingNetwork, 'irancell');
  });

  testWidgets('MainShell renders split floating Liquid Glass bottom nav and switches tabs',
      (tester) async {
    final controller = AppController(
      api: _FakeApiClient(configToReturn: const RemoteAppConfig()),
      storage: _FakeStorage(),
      nativeBridge: _FakeNativeBridge(),
    );
    controller.isPersian = false;
    controller.servers = [_vlessNode()];
    controller.selectedServer = _vlessNode();

    await tester.pumpWidget(
      MaterialApp(home: MainShell(controller: controller)),
    );
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.byKey(const Key('nav_tab_settings')), findsOneWidget);
    expect(find.byKey(const Key('nav_tab_home')), findsOneWidget);
    expect(find.byKey(const Key('nav_tab_locations')), findsOneWidget);
    expect(find.byKey(const Key('nav_tab_account')), findsOneWidget);
    expect(find.byKey(const Key('world_map_canvas')), findsOneWidget);

    await tester.tap(find.byKey(const Key('nav_tab_locations')));
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.byKey(const Key('locations_filter_all')), findsOneWidget);

    await tester.tap(find.byKey(const Key('nav_tab_account')));
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.byKey(const Key('account_membership_card')), findsOneWidget);

    await tester.tap(find.byKey(const Key('nav_tab_settings')));
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.byKey(const Key('settings_killswitch_btn')), findsOneWidget);
  });

  testWidgets('LocationsScreen locks Gaming for trial users and renders Iran neutral Shield with no Iran flag',
      (tester) async {
    final controller = AppController(
      api: _FakeApiClient(configToReturn: const RemoteAppConfig()),
      storage: _FakeStorage(),
      nativeBridge: _FakeNativeBridge(),
    );
    controller.isPersian = false;
    controller.entitlement = const UserEntitlement(kind: 'trial', isPaid: false, isTrial: true);
    const iranNode = VpnServerNode(
      id: 'ir-01',
      countryCode: 'IR',
      countryName: 'Iran',
      countryNameFa: 'ایران',
      city: 'Tehran',
      cityFa: 'تهران',
      host: 'ir.example.com',
      port: 443,
      latencyMs: 38,
      loadPercent: 10,
      categories: ['all', 'iran'],
      iconType: 'shield',
      subtitleEn: 'For Iranians abroad',
      subtitleFa: 'ویژه ایرانیان خارج از کشور',
      singboxSection: 'outbounds',
      singboxConfig: {'type': 'vless', 'server': 'ir.example.com', 'server_port': 443},
    );
    controller.servers = [_vlessNode(), iranNode];

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LocationsScreen(
            controller: controller,
            onServerSelected: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Tap Gaming filter -> non-paid users see Gaming Lock Card
    await tester.tap(find.byKey(const Key('locations_filter_gaming')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('locations_gaming_lock_card')), findsOneWidget);

    // Tap Iran filter -> neutral Shield + "For Iranians abroad", never Iran flag
    await tester.tap(find.byKey(const Key('locations_filter_iran')));
    await tester.pumpAndSettle();
    expect(find.textContaining('For Iranians abroad'), findsWidgets);
    expect(find.textContaining('\u{1F1EE}\u{1F1F7}'), findsNothing);
  });

  testWidgets('AccountScreen toggles 1-User / 2-Users plans and renders promo code input',
      (tester) async {
    final controller = AppController(
      api: _FakeApiClient(configToReturn: const RemoteAppConfig()),
      storage: _FakeStorage(),
      nativeBridge: _FakeNativeBridge(),
    );
    controller.isPersian = false;
    controller.plans = const [
      SubscriptionPlan(
        id: 'p1',
        code: '1m-1u',
        name: '1 Month',
        nameEn: '1 Month',
        nameFa: '۱ ماهه',
        durationDays: 30,
        priceAmount: 199000,
        currency: 'IRT',
        maxDevices: 1,
      ),
      SubscriptionPlan(
        id: 'p2',
        code: '1m-2u',
        name: '1 Month (2 Users)',
        nameEn: '1 Month (2 Users)',
        nameFa: '۱ ماهه ۲ کاربره',
        durationDays: 30,
        priceAmount: 319000,
        currency: 'IRT',
        maxDevices: 2,
      ),
    ];

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: AccountScreen(controller: controller)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('account_plan_users_1')), findsOneWidget);
    expect(find.byKey(const Key('account_plan_users_2')), findsOneWidget);
    expect(find.text('1 Month'), findsOneWidget);

    await tester.tap(find.byKey(const Key('account_plan_users_2')));
    await tester.pumpAndSettle();
    expect(find.text('1 Month (2 Users)'), findsOneWidget);
    expect(find.byKey(const Key('account_promo_input')), findsOneWidget);
    expect(find.byKey(const Key('account_subscribe_btn')), findsOneWidget);
  });

  testWidgets('SettingsScreen opens Kill Switch guide sheet and Privacy sheet',
      (tester) async {
    final controller = AppController(
      api: _FakeApiClient(configToReturn: const RemoteAppConfig()),
      storage: _FakeStorage(),
      nativeBridge: _FakeNativeBridge(),
    );
    controller.isPersian = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: SettingsScreen(controller: controller)),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('settings_killswitch_btn')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('kill_switch_guide_sheet')), findsOneWidget);

    Navigator.of(tester.element(find.byKey(const Key('kill_switch_guide_sheet')))).pop();
    await tester.pumpAndSettle();

    final privacyBtn = find.byKey(const Key('settings_privacy_btn'));
    await _ensureVisibleInList(tester, privacyBtn);
    await tester.tap(privacyBtn);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('privacy_legal_sheet')), findsOneWidget);
  });

  test('PersiaSpeedGauge.mbpsToFraction maps calibrated dial stops monotonically', () {
    expect(PersiaSpeedGauge.mbpsToFraction(-10), 0.0);
    expect(PersiaSpeedGauge.mbpsToFraction(double.nan), 0.0);
    expect(PersiaSpeedGauge.mbpsToFraction(0), 0.0);
    expect(PersiaSpeedGauge.mbpsToFraction(5), closeTo(1 / 6, 0.0001));
    expect(PersiaSpeedGauge.mbpsToFraction(25), closeTo(0.5, 0.0001));
    expect(PersiaSpeedGauge.mbpsToFraction(100), closeTo(5 / 6, 0.0001));
    expect(PersiaSpeedGauge.mbpsToFraction(250), 1.0);
    expect(PersiaSpeedGauge.mbpsToFraction(999), 1.0);
  });

  testWidgets('SpeedTestScreen renders PersiaSpeedGauge and measures real throughput via API',
      (tester) async {
    final controller = AppController(
      api: _FakeApiClient(
        configToReturn: const RemoteAppConfig(),
        healthOk: true,
        speedDownload: const SpeedFileDownload(bytes: 2097152, elapsedMs: 260),
      ),
      storage: _FakeStorage(),
      nativeBridge: _FakeNativeBridge(),
    );
    controller.isPersian = false;
    controller.session = const AuthSession(
      accessToken: 'tok-speed',
      refreshToken: 'ref-speed',
      userId: 'u-1',
      email: 'speed@persiaping.test',
    );

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: MaterialApp(home: SpeedTestScreen(controller: controller)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('speed_test_gauge')), findsOneWidget);
    expect(find.byKey(const Key('speed_gauge_value')), findsOneWidget);
    expect(find.text('--.-'), findsOneWidget);

    await tester.tap(find.byKey(const Key('run_speed_test_btn')));
    for (int i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 120));
    }
    await tester.pumpAndSettle();

    expect(controller.speedTestStage, SpeedTestStage.complete);
    expect(controller.lastSpeedTest?.isMeasured, isTrue);
    expect(find.text('64.5'), findsOneWidget);
    expect(find.textContaining('2.0 MB'), findsOneWidget);
  });

  testWidgets('WorldMapCanvas pauses repeating pulse and settles cleanly under reduced motion',
      (tester) async {
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: MaterialApp(
          home: Scaffold(
            body: WorldMapCanvas(
              phase: VpnConnectionPhase.connected,
              activeServer: _vlessNode(),
              servers: [_vlessNode()],
            ),
          ),
        ),
      ),
    );
    // Must settle cleanly without timing out when disableAnimations is true
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('world_map_canvas')), findsOneWidget);
  });
}

/// In-memory AuthStorage: exercises the real getOrCreateDeviceId logic without
/// the secure-storage plugin.
class _RealAuthStorageForTest extends AuthStorage {
  _RealAuthStorageForTest(NativeBridge bridge) : super(nativeBridge: bridge);

  final Map<String, String> _memory = {};

  void wipeForTest() => _memory.clear();

  @override
  Future<String?> readSecure(String key) async => _memory[key];

  @override
  Future<void> writeSecure(String key, String value) async => _memory[key] = value;
}
