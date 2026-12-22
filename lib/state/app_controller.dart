import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/config/app_env.dart';
import '../core/i18n/app_strings.dart';
import '../data/api_client.dart';
import '../data/auth_storage.dart';
import '../data/models.dart';
import '../data/native_bridge.dart';
import '../data/singbox_config_builder.dart';

class AppController extends ChangeNotifier {
  final ApiClient api;
  final AuthStorage storage;
  final NativeBridge nativeBridge;

  StreamSubscription<VpnConnectResult>? _vpnEventSub;

  AppController({
    ApiClient? api,
    AuthStorage? storage,
    NativeBridge? nativeBridge,
  })  : nativeBridge = nativeBridge ?? NativeBridge(),
        storage = storage ?? AuthStorage(),
        api = api ?? ApiClient(nativeBridge: nativeBridge) {
    this.api.configureSessionLifecycle(
          sessionGetter: () => session,
          deviceIdGetter: this.storage.getOrCreateDeviceId,
          onSessionUpdated: _handleSessionUpdated,
          onSessionExpired: _handleSessionExpired,
        );
  }

  bool initialized = false;
  bool onboardingSeen = false;
  bool isPersian = true;
  bool isDark = false;
  bool autoReconnect = true;
  bool killSwitch = true;
  bool pauseNotifications = false;
  bool autoMode = true;
  String onboardingGoal = 'social';
  String onboardingNetwork = 'mci';

  Set<String> favoriteServerIds = <String>{};
  List<String> recentServerIds = const [];

  bool busy = false;
  String? errorMessage;
  String? infoMessage;

  RemoteAppConfig remoteConfig = const RemoteAppConfig();
  NativeAppVersion appVersion = const NativeAppVersion();
  AuthSession? session;
  UserEntitlement entitlement = const UserEntitlement();
  List<VpnServerNode> servers = const [];
  List<SubscriptionPlan> plans = const [];
  List<DeviceInfo> devices = const [];
  bool loadingDevices = false;
  VpnServerNode? selectedServer;
  VpnServerNode? connectedServer;
  String? _nativeConnectedServerName;
  String? pendingOrderId;
  String? lastConnectedCoreVersion;

  bool paywallPromptPending = false;
  String? bindBlockCode;
  int? bindRetryAfterSeconds;
  String? bindBlockMessage;

  VpnConnectionPhase vpnPhase = VpnConnectionPhase.disconnected;
  DateTime? connectedSince;

  bool otpRequested = false;

  bool get isAuthenticated => session != null;

  bool get requiresVpnDisconnectForCheckout =>
      vpnPhase == VpnConnectionPhase.connected ||
      vpnPhase == VpnConnectionPhase.connecting ||
      vpnPhase == VpnConnectionPhase.verifying;

  bool get isMaintenanceBlocked => remoteConfig.maintenanceMode;

  bool get isUpdateRequired =>
      remoteConfig.forceUpdate ||
      RemoteAppConfig.isVersionBelow(
        appVersion.versionName,
        remoteConfig.minSupportedVersion,
      );

  bool isFavorite(String serverId) => favoriteServerIds.contains(serverId);

  List<VpnServerNode> get recentServers {
    if (servers.isEmpty) return const [];
    final resolved = <VpnServerNode>[];
    for (final id in recentServerIds) {
      for (final s in servers) {
        if (s.id == id && !resolved.any((r) => r.id == s.id)) {
          resolved.add(s);
          break;
        }
      }
    }
    if (resolved.isEmpty) {
      return servers.where((s) => !s.isIranGateway).take(5).toList();
    }
    return resolved.take(6).toList();
  }

  VpnServerNode? get fastestAvailableServer {
    if (servers.isEmpty) return null;
    final candidates = servers.where((s) => s.hasRealOutbound).toList();
    final pool = candidates.isNotEmpty ? candidates : servers;
    final withLatency = pool.where((s) => s.latencyMs > 0).toList();
    if (withLatency.isNotEmpty) {
      withLatency.sort((a, b) => a.latencyMs.compareTo(b.latencyMs));
      return withLatency.first;
    }
    return pool.first;
  }

  Future<void> _handleSessionUpdated(AuthSession updated) async {
    session = updated;
    await storage.saveSession(updated);
    notifyListeners();
  }

  Future<void> _handleSessionExpired() async {
    await nativeBridge.disconnectVpn();
    await storage.clearSession();
    vpnPhase = VpnConnectionPhase.disconnected;
    _nativeConnectedServerName = null;
    connectedServer = null;
    connectedSince = null;
    session = null;
    servers = const [];
    selectedServer = null;
    otpRequested = false;
    errorMessage = AppStrings(isPersian).sessionExpiredMessage;
    notifyListeners();
  }

  Future<void> bootstrap() async {
    isPersian = await storage.readIsPersian();
    isDark = await storage.readIsDark();
    onboardingSeen = await storage.hasSeenOnboarding();
    favoriteServerIds = (await storage.readFavoriteServers()).toSet();
    recentServerIds = await storage.readRecentServers();
    onboardingGoal = await storage.readOnboardingGoal();
    onboardingNetwork = await storage.readOnboardingNetwork();
    pauseNotifications = await storage.readPauseNotifications();
    appVersion = await nativeBridge.getAppVersion();
    session = await storage.readSession();
    remoteConfig = await api.fetchRemoteConfig();

    _vpnEventSub?.cancel();
    _vpnEventSub = nativeBridge.vpnEvents().listen(_handleNativeVpnEvent);

    final initialVpn = await nativeBridge.getVpnStatus();
    _handleNativeVpnEvent(initialVpn, notify: false);

    if (!isMaintenanceBlocked && !isUpdateRequired) {
      if (session != null) {
        await refreshUserData();
      } else {
        await refreshPublicData();
      }
    }

    initialized = true;
    notifyListeners();
  }

  Future<void> retryBootstrap() async {
    busy = true;
    errorMessage = null;
    notifyListeners();
    try {
      remoteConfig = await api.fetchRemoteConfig();
      if (!isMaintenanceBlocked && !isUpdateRequired) {
        if (session != null) {
          await refreshUserData();
        } else {
          await refreshPublicData();
        }
      }
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _vpnEventSub?.cancel();
    super.dispose();
  }

  void _handleNativeVpnEvent(VpnConnectResult event, {bool notify = true}) {
    if (event.coreVersion != null && event.coreVersion!.isNotEmpty) {
      lastConnectedCoreVersion = event.coreVersion;
    }
    if (event.connected && event.state == 'connected') {
      // Native confirms a live TUN, not working traffic. Stay in "verifying"
      // until the API answers through the tunnel (see toggleVpnConnection).
      _nativeConnectedServerName = event.serverName;
      connectedServer = _resolveConnectedServer(event.serverName) ?? connectedServer;
      if (vpnPhase != VpnConnectionPhase.connected) {
        vpnPhase = VpnConnectionPhase.verifying;
        connectedSince = null;
      }
    } else if (event.state == 'connecting') {
      vpnPhase = VpnConnectionPhase.connecting;
    } else if (event.state == 'error') {
      vpnPhase = VpnConnectionPhase.disconnected;
      _nativeConnectedServerName = null;
      connectedServer = null;
      connectedSince = null;
      errorMessage = event.displayError;
    } else {
      vpnPhase = VpnConnectionPhase.disconnected;
      _nativeConnectedServerName = null;
      connectedServer = null;
      connectedSince = null;
    }
    if (notify) {
      notifyListeners();
    }
  }

  VpnServerNode? _resolveConnectedServer(String? serverName) {
    final name = serverName?.trim();
    if (name == null || name.isEmpty) return null;
    for (final server in servers) {
      final displayName = isPersian
          ? (server.labelFa.isNotEmpty ? server.labelFa : server.countryNameFa)
          : (server.labelEn.isNotEmpty ? server.labelEn : server.countryName);
      if (displayName == name || server.labelEn == name || server.labelFa == name) {
        return server;
      }
    }
    return null;
  }

  void _refreshConnectedServerFromNativeName() {
    connectedServer = _resolveConnectedServer(_nativeConnectedServerName);
  }

  Future<void> completeOnboarding() async {
    onboardingSeen = true;
    await storage.setOnboardingSeen();
    notifyListeners();
  }

  Future<void> setOnboardingPreferences({
    required String goal,
    required String network,
  }) async {
    onboardingGoal = goal;
    onboardingNetwork = network;
    await storage.saveOnboardingGoal(goal);
    await storage.saveOnboardingNetwork(network);
    notifyListeners();
  }

  Future<void> toggleLanguage() async {
    isPersian = !isPersian;
    await storage.saveIsPersian(isPersian);
    notifyListeners();
  }

  Future<void> toggleTheme() async {
    isDark = !isDark;
    await storage.saveIsDark(isDark);
    notifyListeners();
  }

  void setAutoReconnect(bool value) {
    autoReconnect = value;
    notifyListeners();
  }

  void setKillSwitch(bool value) {
    killSwitch = value;
    notifyListeners();
  }

  Future<void> setPauseNotifications(bool value) async {
    pauseNotifications = value;
    await storage.savePauseNotifications(value);
    notifyListeners();
  }

  Future<void> toggleFavoriteServer(String serverId) async {
    final next = Set<String>.from(favoriteServerIds);
    if (next.contains(serverId)) {
      next.remove(serverId);
    } else {
      next.add(serverId);
    }
    favoriteServerIds = next;
    await storage.saveFavoriteServers(next.toList());
    notifyListeners();
  }

  Future<void> _recordRecentServer(String serverId) async {
    final next = [
      serverId,
      ...recentServerIds.where((id) => id != serverId),
    ].take(6).toList();
    recentServerIds = next;
    await storage.saveRecentServers(next);
  }

  void clearMessages() {
    errorMessage = null;
    infoMessage = null;
    notifyListeners();
  }

  void clearPaywallPrompt() {
    if (!paywallPromptPending) return;
    paywallPromptPending = false;
    notifyListeners();
  }

  Future<void> refreshPublicData() async {
    try {
      plans = await api.fetchPlans();
    } catch (_) {}
    notifyListeners();
  }

  Future<void> refreshUserData() async {
    final activeSession = session;
    if (activeSession == null) return;
    try {
      entitlement = await api.fetchEntitlement(activeSession.accessToken);
      sessionInvalid = false;
    } on ApiException catch (e) {
      if (_isDeadSessionError(e)) {
        await _dropDeadSession();
        return;
      }
    } catch (_) {}

    final currentAccessToken = session?.accessToken;
    if (currentAccessToken == null || currentAccessToken.isEmpty) {
      notifyListeners();
      return;
    }

    if (entitlement.canConnect) {
      try {
        servers = await _fetchServersWithBind(currentAccessToken);
        if (servers.isEmpty) {
          selectedServer = null;
        } else if (selectedServer == null ||
            !servers.any((s) => s.id == selectedServer!.id)) {
          selectedServer = servers.firstWhere(
            (s) => s.hasRealOutbound,
            orElse: () => servers.first,
          );
        }
      } catch (e) {
        if (_isDeadSessionError(e)) {
          await _dropDeadSession();
          return;
        }
        // Never leave the user with a silent empty list.
        errorMessage = isPersian
            ? 'دریافت لیست سرورها ناموفق بود: $e'
            : 'Failed to load servers: $e';
        if (servers.isEmpty) {
          bindBlockMessage = errorMessage;
        }
      }
    } else {
      servers = const [];
      selectedServer = null;
    }
    _refreshConnectedServerFromNativeName();

    try {
      plans = await api.fetchPlans();
    } catch (_) {}
    notifyListeners();
  }

  Future<List<VpnServerNode>> _fetchServersWithBind(String accessToken) async {
    try {
      final result = await api.fetchServers(accessToken);
      bindBlockCode = null;
      bindRetryAfterSeconds = null;
      bindBlockMessage = null;
      return result;
    } on ApiException catch (e) {
      if (e.statusCode == 409) {
        final token = session?.accessToken ?? accessToken;
        try {
          await api.bindDevice(token);
        } on ApiException catch (bindErr) {
          if (bindErr.statusCode == 409 || bindErr.statusCode == 429) {
            final s = AppStrings(isPersian);
            final code = bindErr.code ??
                (bindErr.statusCode == 429
                    ? 'SLOT_COOLDOWN'
                    : 'DEVICE_LIMIT_REACHED');
            bindBlockCode = code;
            bindRetryAfterSeconds = bindErr.retryAfterSeconds;
            if (code == 'SLOT_COOLDOWN' || bindErr.statusCode == 429) {
              bindBlockMessage = s.slotCooldownMessage(bindErr.retryAfterSeconds);
            } else {
              bindBlockMessage = s.deviceLimitReachedMessage;
            }
            errorMessage = bindBlockMessage;
            paywallPromptPending = true;
            return const [];
          }
          rethrow;
        }
        final result = await api.fetchServers(session?.accessToken ?? token);
        bindBlockCode = null;
        bindRetryAfterSeconds = null;
        bindBlockMessage = null;
        return result;
      }
      rethrow;
    }
  }

  /// A sign-in that is refused only because every device slot is in active use.
  /// The login screen turns this into the Persian explanation plus a shortcut to
  /// the device list; showing the raw API text is what produced
  /// "ApiException(409): Maximum active devices (1) ..." to real users.
  bool deviceSlotsFull = false;

  /// A bearer token exists but the API rejects it / its device row is gone.
  /// Without this the app looks signed in while every call fails, which is how the
  /// server list ended up permanently empty ("refresh does nothing").
  bool sessionInvalid = false;

  void _recordSignInError(Object error) {
    final isDeviceLimit = error is ApiException &&
        error.code == 'DEVICE_LIMIT_REACHED';
    deviceSlotsFull = isDeviceLimit;
    errorMessage = isDeviceLimit
        ? AppStrings(isPersian).deviceLimitReachedMessage
        : error.toString();
  }

  /// Signed in, but the session can no longer be used: clear it so the UI offers
  /// sign-in / device management instead of an empty account.
  Future<void> _dropDeadSession({String? message}) async {
    sessionInvalid = true;
    await storage.clearSession();
    session = null;
    servers = const [];
    selectedServer = null;
    devices = const [];
    vpnPhase = VpnConnectionPhase.disconnected;
    _nativeConnectedServerName = null;
    connectedServer = null;
    connectedSince = null;
    errorMessage = message ??
        (isPersian
            ? 'نشست شما منقضی شده است. لطفاً دوباره وارد شوید.'
            : 'Your session has expired. Please sign in again.');
    notifyListeners();
  }

  bool _isDeadSessionError(Object error) =>
      error is ApiException && (error.statusCode == 401 || error.statusCode == 403);

  /// Pull the server list even when the subscription/entitlement looks inactive:
  /// an empty list is otherwise indistinguishable from a broken account.
  Future<void> refreshServersOnly() async {
    final activeSession = session;
    if (activeSession == null) {
      errorMessage = isPersian
          ? 'برای دیدن سرورها ابتدا وارد شوید.'
          : 'Sign in to load servers.';
      notifyListeners();
      return;
    }
    try {
      final result = await api.fetchServers(activeSession.accessToken);
      servers = result;
      if (servers.isNotEmpty &&
          (selectedServer == null ||
              !servers.any((s) => s.id == selectedServer!.id))) {
        selectedServer = servers.firstWhere(
          (s) => s.hasRealOutbound,
          orElse: () => servers.first,
        );
      }
      bindBlockCode = null;
      bindBlockMessage = null;
      sessionInvalid = false;
    } on ApiException catch (e) {
      if (_isDeadSessionError(e)) {
        await _dropDeadSession();
      } else {
        errorMessage = e.message;
      }
    } catch (e) {
      errorMessage = e.toString();
    }
    _refreshConnectedServerFromNativeName();
    notifyListeners();
  }

  Future<void> signInWithGoogle() async {
    if (!api.isConfigured) {
      errorMessage = isPersian
          ? 'API_BASE_URL تنظیم نشده است.'
          : 'API_BASE_URL is not configured.';
      notifyListeners();
      return;
    }
    busy = true;
    errorMessage = null;
    notifyListeners();
    try {
      final googleSignIn = GoogleSignIn(
        scopes: const ['email', 'profile'],
        serverClientId: AppEnv.googleWebClientId.isNotEmpty
            ? AppEnv.googleWebClientId
            : null,
      );
      final account = await googleSignIn.signIn();
      if (account == null) {
        busy = false;
        notifyListeners();
        return;
      }
      final auth = await account.authentication;
      final idToken = auth.idToken;
      if (idToken == null || idToken.isEmpty) {
        throw Exception(
          isPersian
              ? 'توکن گوگل دریافت نشد. تنظیمات Web Client ID و SHA-1 را بررسی کنید.'
              : 'Google id_token missing. Verify Web Client ID and Android SHA-1.',
        );
      }
      final deviceId = await storage.getOrCreateDeviceId();
      final newSession = await api.signInWithGoogle(
        idToken: idToken,
        deviceId: deviceId,
      );
      session = newSession;
      await storage.saveSession(newSession);
      deviceSlotsFull = false;
      await refreshUserData();
    } catch (e) {
      _recordSignInError(e);
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> requestEmailOtp(String email) async {
    if (!remoteConfig.emailOtpEnabled) return;
    busy = true;
    errorMessage = null;
    notifyListeners();
    try {
      final deviceId = await storage.getOrCreateDeviceId();
      await api.requestEmailOtp(email: email, deviceId: deviceId);
      otpRequested = true;
      infoMessage = isPersian
          ? 'کد تأیید به ایمیل شما ارسال شد.'
          : 'Verification code sent to your email.';
    } catch (e) {
      errorMessage = e.toString();
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> verifyEmailOtp(String email, String code) async {
    if (!remoteConfig.emailOtpEnabled) return;
    busy = true;
    errorMessage = null;
    notifyListeners();
    try {
      final deviceId = await storage.getOrCreateDeviceId();
      final newSession = await api.verifyEmailOtp(
        email: email,
        code: code,
        deviceId: deviceId,
      );
      session = newSession;
      otpRequested = false;
      deviceSlotsFull = false;
      await storage.saveSession(newSession);
      await refreshUserData();
    } catch (e) {
      _recordSignInError(e);
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> claimTrial() async {
    final activeSession = session;
    if (activeSession == null) return;
    busy = true;
    errorMessage = null;
    notifyListeners();
    try {
      entitlement = await api.claimFreeTrial(
        accessToken: activeSession.accessToken,
      );
      infoMessage = isPersian
          ? 'تست رایگان ۳ روزه برای شما فعال شد.'
          : 'Your 3-day free trial is now active.';
      await refreshUserData();
    } catch (e) {
      errorMessage = e.toString();
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  void selectServer(VpnServerNode node, {bool isAuto = false}) {
    final currentTunnelServerId = connectedServer?.id ?? selectedServer?.id;
    final shouldSwitchConnectedTunnel =
        vpnPhase == VpnConnectionPhase.connected &&
        currentTunnelServerId != node.id;
    selectedServer = node;
    autoMode = isAuto;
    _recordRecentServer(node.id);
    notifyListeners();
    if (shouldSwitchConnectedTunnel) {
      unawaited(_switchConnectedServer());
    }
  }

  int _switchGeneration = 0;

  Future<void> _switchConnectedServer() async {
    final generation = ++_switchGeneration;
    vpnPhase = VpnConnectionPhase.connecting;
    errorMessage = null;
    notifyListeners();

    await nativeBridge.disconnectVpn();
    if (generation != _switchGeneration) return;

    _nativeConnectedServerName = null;
    connectedServer = null;
    connectedSince = null;
    vpnPhase = VpnConnectionPhase.disconnected;
    notifyListeners();
    // `selectServer` already persisted the new target; start a fresh verified
    // connection so the UI only marks it active after its traffic check succeeds.
    await toggleVpnConnection();
  }

  void selectFastestServer() {
    final best = fastestAvailableServer;
    if (best != null) {
      selectServer(best, isAuto: true);
      return;
    }
    autoMode = true;
    notifyListeners();
  }

  /// Bumped on every connect/disconnect request. An in-flight verification
  /// compares it and aborts, so a cancel during "verifying" cannot be overwritten
  /// by the probe that was already running.
  int _vpnAttempt = 0;
  bool _cancelRequested = false;

  /// True while the last attempt was torn down because it could not be proven.
  bool vpnFailedClosed = false;

  /// True while a tunnel is attached but not yet accepted as working.
  bool get canCancelVpn => _cancelRequested ||
      (vpnPhase != VpnConnectionPhase.disconnected && !vpnFailedClosed);


  Future<void> toggleVpnConnection() async {
    ++_switchGeneration;
    // A failed attempt is over: the CTA says "Retry" there, so tapping it must
    // start a new attempt, not "cancel" something that no longer exists.
    final isRetry = vpnPhase == VpnConnectionPhase.degraded || vpnFailedClosed;
    if (isRetry) {
      await nativeBridge.disconnectVpn();
      vpnPhase = VpnConnectionPhase.disconnected;
      _nativeConnectedServerName = null;
      connectedServer = null;
      connectedSince = null;
      errorMessage = null;
      notifyListeners();
    }

    // Every other non-disconnected state must be cancellable. Before this, tapping
    // the button while `verifying` was a no-op and the tunnel stayed up, so the only
    // way out was another VPN app or Android settings.
    if (!isRetry && vpnPhase != VpnConnectionPhase.disconnected) {
      _cancelRequested = true;
      vpnFailedClosed = false;
      _vpnAttempt++;
      await nativeBridge.disconnectVpn();
      vpnPhase = VpnConnectionPhase.disconnected;
      _nativeConnectedServerName = null;
      connectedServer = null;
      connectedSince = null;
      errorMessage = null;
      notifyListeners();
      return;
    }
    _cancelRequested = false;
    vpnFailedClosed = false;
    final attempt = ++_vpnAttempt;
    final target = selectedServer ?? fastestAvailableServer;
    if (target == null) {
      vpnPhase = VpnConnectionPhase.disconnected;
      connectedSince = null;
      errorMessage = isPersian
          ? 'هیچ سروری انتخاب نشده است. لطفاً ابتدا لیست سرورها را به‌روزرسانی کنید.'
          : 'No server selected. Please refresh the server list first.';
      notifyListeners();
      return;
    }
    selectedServer = target;

    String configJson;
    try {
      configJson = SingboxConfigBuilder.buildConfigJson(
        target,
        killSwitch: killSwitch,
        directDomain: AppEnv.apiHost,
      );
    } catch (e) {
      vpnPhase = VpnConnectionPhase.disconnected;
      connectedSince = null;
      errorMessage = e.toString();
      notifyListeners();
      return;
    }

    vpnPhase = VpnConnectionPhase.connecting;
    errorMessage = null;
    notifyListeners();

    // Capture the physical exit while the tunnel is still down. The UI already
    // reflects the tap before these bounded network probes are awaited.
    await api.rememberDirectExitAddress();
    if (_isAttemptCancelled(attempt)) return;

    final serverDisplayName = isPersian
        ? (target.labelFa.isNotEmpty ? target.labelFa : target.countryNameFa)
        : (target.labelEn.isNotEmpty ? target.labelEn : target.countryName);

    final result = await nativeBridge.connectVpn(
      serverName: serverDisplayName,
      configJson: configJson,
    );

    if (_isAttemptCancelled(attempt)) {
      await nativeBridge.disconnectVpn();
      return;
    }

    if (result.connected && result.state == 'connected') {
      if (result.coreVersion != null && result.coreVersion!.isNotEmpty) {
        lastConnectedCoreVersion = result.coreVersion;
      }

      // A live TUN interface is NOT proof of connectivity. Verify using an
      // independent exit-IP/HTTP echo, not our own API: the API host is deliberately
      // routed through the direct outbound and therefore cannot prove proxy traffic.
      vpnPhase = VpnConnectionPhase.verifying;
      notifyListeners();

      api.lastTunnelVerificationHint = null;
      final exitChanged = await _verifyTunnelTraffic(attempt);
      if (_isAttemptCancelled(attempt)) {
        // The user cancelled while we were probing: tear the tunnel down instead
        // of resurrecting a "connected" state they already dismissed.
        await nativeBridge.disconnectVpn();
        vpnPhase = VpnConnectionPhase.disconnected;
        _nativeConnectedServerName = null;
        connectedServer = null;
        connectedSince = null;
        notifyListeners();
        return;
      }
      if (exitChanged) {
        connectedServer = target;
        _nativeConnectedServerName = serverDisplayName;
        vpnPhase = VpnConnectionPhase.connected;
        connectedSince = result.connectedSinceMs != null &&
                result.connectedSinceMs! > 0
            ? DateTime.fromMillisecondsSinceEpoch(result.connectedSinceMs!)
            : DateTime.now();
        errorMessage = null;
        await nativeBridge.markVpnVerified(serverDisplayName);
        await _recordRecentServer(target.id);
      } else {
        // Fail honest AND fail closed: a tunnel that carries nothing must not keep
        // hijacking the device's traffic (it previously stayed up and had to be
        // killed from Android settings).
        // Either the probe never answered (dead tunnel) or it answered from the same
        // address as before connecting (traffic never left through the proxy).
        final outbound = target.singboxConfig;
        final protocol = _diagnosticToken(outbound['type'], fallback: 'unknown');
        final transportValue = outbound['transport'];
        final transport = transportValue is Map
            ? _diagnosticToken(transportValue['type'], fallback: 'tcp')
            : 'tcp';
        final tlsValue = outbound['tls'];
        final tlsMap = tlsValue is Map ? tlsValue : const <String, dynamic>{};
        final tlsMode = tlsMap['reality'] is Map
            ? 'reality'
            : tlsMap['enabled'] == true
                ? 'tls'
                : 'none';
        final probeHint = api.lastTunnelVerificationHint;
        final coreHint = _classifyCoreFailure(result.coreLogHint);
        final hint = <String>[
          'PROFILE_${protocol}_${transport}_$tlsMode'.toUpperCase(),
          if (probeHint != null && probeHint.isNotEmpty) 'PROBE_$probeHint',
          if (coreHint != null) coreHint,
        ].join(' ');
        await nativeBridge.disconnectVpn();
        vpnFailedClosed = true;
        vpnPhase = VpnConnectionPhase.degraded;
        _nativeConnectedServerName = null;
        connectedServer = null;
        connectedSince = null;
        final base = isPersian
            ? 'اتصال VPN برقرار نشد؛ ترافیکی از تونل عبور نکرد و تونل بسته شد.'
            : 'VPN could not connect: no traffic passed through the tunnel, so it was closed.';
        // Show only non-secret profile metadata and coarse diagnostic categories;
        // raw core logs may contain hostnames or subscription metadata.
        errorMessage = hint.isEmpty ? base : '$base [$hint]';
      }
    } else {
      vpnPhase = VpnConnectionPhase.disconnected;
      _nativeConnectedServerName = null;
      connectedServer = null;
      connectedSince = null;
      errorMessage = result.displayError;
    }
    notifyListeners();
  }

  bool _isAttemptCancelled(int attempt) =>
      _cancelRequested || attempt != _vpnAttempt;

  String _diagnosticToken(dynamic value, {required String fallback}) {
    final token = value?.toString().trim().toLowerCase() ?? '';
    if (token.isEmpty || !RegExp(r'^[a-z0-9-]+$').hasMatch(token)) {
      return fallback;
    }
    return token;
  }

  /// Expose only a coarse core-log category in the UI; never surface raw logs,
  /// which can contain remote hostnames or other subscription metadata.
  String? _classifyCoreFailure(String? rawHint) {
    final hint = rawHint?.toLowerCase() ?? '';
    if (hint.isEmpty) return null;
    if (hint.contains('tls') ||
        hint.contains('certificate') ||
        hint.contains('handshake')) {
      return 'CORE_TLS_FAILURE';
    }
    if (hint.contains('dns') || hint.contains('resolve')) return 'CORE_DNS_FAILURE';
    if (hint.contains('timeout') || hint.contains('refused') || hint.contains('dial')) {
      return 'CORE_CONNECT_FAILURE';
    }
    if (hint.contains('config') || hint.contains('decode') || hint.contains('unknown field')) {
      return 'CORE_CONFIG_FAILURE';
    }
    return 'CORE_WARNING_PRESENT';
  }

  /// Verify through independent exit-IP/HTTP echoes. The first-party API is
  /// pinned to the direct route and must never prove proxy traffic. ApiClient
  /// already tries multiple independent echo services, so avoid repeating that
  /// potentially slow sequence here. Stops if the attempt was cancelled.
  Future<bool> _verifyTunnelTraffic([int? attempt]) async {
    if (attempt != null && _isAttemptCancelled(attempt)) return false;
    final verified = await api.verifyTunnelChangedExit();
    return verified && (attempt == null || !_isAttemptCancelled(attempt));
  }

  /// Re-check an existing tunnel (called from the UI when the app resumes).
  Future<void> revalidateVpnConnection() async {
    if (vpnPhase != VpnConnectionPhase.connected) return;
    if (await _verifyTunnelTraffic()) return;
    await nativeBridge.disconnectVpn();
    vpnPhase = VpnConnectionPhase.degraded;
    connectedServer = null;
    connectedSince = null;
    errorMessage = isPersian
        ? 'اتصال قطع شده است.'
        : 'The tunnel stopped carrying traffic.';
    notifyListeners();
  }

  Future<void> startCheckout(
    SubscriptionPlan plan, {
    String? discountCode,
  }) async {
    if (requiresVpnDisconnectForCheckout) {
      errorMessage = AppStrings(isPersian).vpnMustBeOffForPurchase;
      notifyListeners();
      return;
    }
    final activeSession = session;
    if (activeSession == null) return;
    busy = true;
    errorMessage = null;
    notifyListeners();
    try {
      final order = await api.createOrder(
        accessToken: activeSession.accessToken,
        planId: plan.id,
        discountCode: discountCode,
      );
      pendingOrderId = order.id;
      final url = order.paymentUrl;
      if (url != null && url.isNotEmpty) {
        final uri = Uri.parse(url);
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (e) {
      errorMessage = e.toString();
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> handlePaymentReturn(Uri uri) async {
    final activeSession = session;
    if (activeSession == null) return;
    final orderId = uri.queryParameters['order_id'] ?? pendingOrderId;
    final s = AppStrings(isPersian);

    if (orderId != null && orderId.isNotEmpty) {
      for (int attempt = 0; attempt < 4; attempt++) {
        try {
          final status = await api.getOrderStatus(
            accessToken: session?.accessToken ?? activeSession.accessToken,
            orderId: orderId,
          );
          if (status.isPaid) {
            pendingOrderId = null;
            infoMessage = s.paymentConfirmed;
            await refreshUserData();
            return;
          }
        } catch (_) {
          break;
        }
        await Future.delayed(const Duration(seconds: 2));
      }
      infoMessage = s.paymentPending;
    }
    await refreshUserData();
  }

  Future<void> loadDevices() async {
    final activeSession = session;
    if (activeSession == null) return;
    loadingDevices = true;
    errorMessage = null;
    notifyListeners();
    try {
      devices = await api.fetchDevices(activeSession.accessToken);
    } on ApiException catch (e) {
      errorMessage = e.message;
    } catch (e) {
      errorMessage = e.toString();
    } finally {
      loadingDevices = false;
      notifyListeners();
    }
  }

  Future<bool> removeDevice(String deviceId) async {
    final activeSession = session;
    if (activeSession == null) return false;
    final isCurrent = devices.any((d) => d.id == deviceId && d.isCurrent);
    if (isCurrent) {
      errorMessage = AppStrings(isPersian).currentDeviceNonRemovable;
      notifyListeners();
      return false;
    }
    busy = true;
    errorMessage = null;
    infoMessage = null;
    notifyListeners();
    try {
      await api.deleteDevice(
        accessToken: activeSession.accessToken,
        deviceId: deviceId,
      );
      devices = devices.where((d) => d.id != deviceId).toList();
      infoMessage = AppStrings(isPersian).deviceRemovedMessage;
      try {
        devices = await api.fetchDevices(
          session?.accessToken ?? activeSession.accessToken,
        );
        entitlement = await api.fetchEntitlement(
          session?.accessToken ?? activeSession.accessToken,
        );
      } catch (_) {}
      return true;
    } on ApiException catch (e) {
      errorMessage = e.message;
      return false;
    } catch (e) {
      errorMessage = e.toString();
      return false;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<bool> deleteAccount() async {
    final activeSession = session;
    if (activeSession == null) return false;
    busy = true;
    errorMessage = null;
    infoMessage = null;
    notifyListeners();
    try {
      await api.deleteAccount(activeSession.accessToken);
      await nativeBridge.disconnectVpn();
      await storage.clearSession();
      vpnPhase = VpnConnectionPhase.disconnected;
      connectedServer = null;
      connectedSince = null;
      session = null;
      entitlement = const UserEntitlement();
      servers = const [];
      devices = const [];
      selectedServer = null;
      pendingOrderId = null;
      otpRequested = false;
      paywallPromptPending = false;
      bindBlockCode = null;
      bindRetryAfterSeconds = null;
      bindBlockMessage = null;
      infoMessage = AppStrings(isPersian).accountDeletedMessage;
      return true;
    } on ApiException catch (e) {
      errorMessage = e.message;
      return false;
    } catch (e) {
      errorMessage = e.toString();
      return false;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    final activeSession = session;
    if (activeSession != null) {
      try {
        await api.logout(
          accessToken: activeSession.accessToken,
          refreshToken: activeSession.refreshToken,
        );
      } catch (_) {}
    }
    await nativeBridge.disconnectVpn();
    await storage.clearSession();
    vpnPhase = VpnConnectionPhase.disconnected;
    connectedServer = null;
    connectedSince = null;
    session = null;
    servers = const [];
    devices = const [];
    selectedServer = null;
    pendingOrderId = null;
    otpRequested = false;
    paywallPromptPending = false;
    bindBlockCode = null;
    bindRetryAfterSeconds = null;
    bindBlockMessage = null;
    notifyListeners();
  }
}
