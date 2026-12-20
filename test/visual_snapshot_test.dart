import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:persia_ping/core/theme/app_theme.dart';
import 'package:persia_ping/data/api_client.dart';
import 'package:persia_ping/data/auth_storage.dart';
import 'package:persia_ping/data/models.dart';
import 'package:persia_ping/data/native_bridge.dart';
import 'package:persia_ping/state/app_controller.dart';
import 'package:persia_ping/ui/screens/about_licenses_screen.dart';
import 'package:persia_ping/ui/screens/account_screen.dart';
import 'package:persia_ping/ui/screens/locations_screen.dart';
import 'package:persia_ping/ui/screens/login_screen.dart';
import 'package:persia_ping/ui/screens/main_shell.dart';
import 'package:persia_ping/ui/screens/onboarding_screen.dart';
import 'package:persia_ping/ui/screens/settings_screen.dart';
import 'package:persia_ping/ui/screens/speed_test_screen.dart';

class _VisualStorage extends AuthStorage {
  AuthSession? _session;
  bool _seen = true;
  bool _fa = true;
  bool _dark = false;
  List<String> _favorites = const ['de-fra-01'];
  List<String> _recent = const ['de-fra-01', 'nl-ams-01'];
  String _goal = 'social';
  String _network = 'mci';
  bool _pauseNotifications = false;

  @override
  Future<AuthSession?> readSession() async => _session;
  @override
  Future<void> saveSession(AuthSession session) async => _session = session;
  @override
  Future<void> clearSession() async => _session = null;
  @override
  Future<String> getOrCreateDeviceId() async => 'visual-qa-device-001';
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

class _VisualNativeBridge extends NativeBridge {
  @override
  Future<VpnConnectResult> getVpnStatus() async =>
      const VpnConnectResult(connected: false, state: 'disconnected');
  @override
  Stream<VpnConnectResult> vpnEvents() => const Stream.empty();
  @override
  Future<void> disconnectVpn() async {}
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
      const NativeAppVersion(versionName: '1.0.0', versionCode: 100);
}

class _VisualApiClient extends ApiClient {
  _VisualApiClient()
      : super(
          nativeBridge: _VisualNativeBridge(),
          baseUrlOverride: 'https://api.persiaping.test',
        );

  @override
  Future<RemoteAppConfig> fetchRemoteConfig() async =>
      const RemoteAppConfig(emailOtpEnabled: true, showNoLogsClaim: true);

  @override
  Future<List<SubscriptionPlan>> fetchPlans() async => _samplePlans();
}

List<VpnServerNode> _sampleServers() => const [
      VpnServerNode(
        id: 'de-fra-01',
        countryCode: 'DE',
        countryName: 'Germany',
        countryNameFa: 'آلمان',
        city: 'Frankfurt',
        cityFa: 'فرانکفورت',
        host: 'de.vpn.test',
        port: 443,
        latencyMs: 49,
        loadPercent: 22,
        categories: ['all', 'gaming'],
        singboxSection: 'outbounds',
        singboxConfig: {'type': 'vless', 'server': 'de.vpn.test', 'server_port': 443},
      ),
      VpnServerNode(
        id: 'nl-ams-01',
        countryCode: 'NL',
        countryName: 'Netherlands',
        countryNameFa: 'هلند',
        city: 'Amsterdam',
        cityFa: 'آمستردام',
        host: 'nl.vpn.test',
        port: 443,
        latencyMs: 56,
        loadPercent: 18,
        categories: ['all'],
        singboxSection: 'outbounds',
        singboxConfig: {'type': 'vless', 'server': 'nl.vpn.test', 'server_port': 443},
      ),
      VpnServerNode(
        id: 'ir-teh-01',
        countryCode: 'IR',
        countryName: 'Iran',
        countryNameFa: 'ایران',
        city: 'Tehran',
        cityFa: 'تهران',
        host: 'ir.vpn.test',
        port: 443,
        latencyMs: 36,
        loadPercent: 12,
        categories: ['all', 'iran'],
        iconType: 'shield',
        subtitleEn: 'For Iranians abroad',
        subtitleFa: 'ویژه ایرانیان خارج از کشور',
        singboxSection: 'outbounds',
        singboxConfig: {'type': 'vless', 'server': 'ir.vpn.test', 'server_port': 443},
      ),
    ];

List<SubscriptionPlan> _samplePlans() => const [
      SubscriptionPlan(
        id: 'p-1m-1u',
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
        id: 'p-3m-1u',
        code: '3m-1u',
        name: '3 Months',
        nameEn: '3 Months',
        nameFa: '۳ ماهه',
        durationDays: 90,
        priceAmount: 499000,
        currency: 'IRT',
        maxDevices: 1,
      ),
      SubscriptionPlan(
        id: 'p-3m-2u',
        code: '3m-2u',
        name: '3 Months (2 Users)',
        nameEn: '3 Months (2 Users)',
        nameFa: '۳ ماهه ۲ کاربره',
        durationDays: 90,
        priceAmount: 799000,
        currency: 'IRT',
        maxDevices: 2,
      ),
    ];

AppController _buildController({
  required bool isPersian,
  required bool isDark,
  bool connected = false,
  bool paid = false,
}) {
  final controller = AppController(
    api: _VisualApiClient(),
    storage: _VisualStorage(),
    nativeBridge: _VisualNativeBridge(),
  );
  controller.initialized = true;
  controller.onboardingSeen = true;
  controller.isPersian = isPersian;
  controller.isDark = isDark;
  controller.remoteConfig = const RemoteAppConfig(
    emailOtpEnabled: true,
    showNoLogsClaim: true,
  );
  controller.session = const AuthSession(
    accessToken: 'visual-qa-token',
    refreshToken: 'visual-qa-refresh',
    userId: 'u-visual',
    email: 'qa@persiaping.test',
  );
  controller.servers = _sampleServers();
  controller.selectedServer = controller.servers.first;
  controller.plans = _samplePlans();
  controller.favoriteServerIds = {'de-fra-01'};
  controller.recentServerIds = ['de-fra-01', 'nl-ams-01'];
  controller.entitlement = paid
      ? const UserEntitlement(
          kind: 'paid',
          planNameEn: 'Pro Unlimited',
          planNameFa: 'اشتراک نامحدود پرو',
          isPaid: true,
          isTrial: false,
          maxDevices: 2,
          devicesUsed: 1,
          dailyLimitMb: 0,
          dailyUsedMb: 0,
        )
      : const UserEntitlement(
          kind: 'trial',
          planNameEn: 'Free Trial',
          planNameFa: 'تست رایگان',
          isPaid: false,
          isTrial: true,
          trialDay: 2,
          trialTotalDays: 3,
          maxDevices: 1,
          devicesUsed: 1,
          dailyLimitMb: 1024,
          dailyUsedMb: 384,
        );
  if (connected) {
    controller.vpnPhase = VpnConnectionPhase.connected;
    controller.connectedSince =
        DateTime.now().subtract(const Duration(minutes: 14, seconds: 22));
    controller.lastConnectedCoreVersion = 'v1.11.15';
  }
  return controller;
}

Future<void> _pumpAndMaybeCapture(
  WidgetTester tester, {
  required String name,
  required bool isPersian,
  required bool isDark,
  required Widget home,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final boundaryKey = GlobalKey();
  final locale = isPersian ? const Locale('fa', 'IR') : const Locale('en', 'US');

  await tester.pumpWidget(
    RepaintBoundary(
      key: boundaryKey,
      child: MediaQuery(
        data: const MediaQueryData(
          size: Size(390, 844),
          disableAnimations: true,
        ),
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          locale: locale,
          supportedLocales: const [Locale('fa', 'IR'), Locale('en', 'US')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
          theme: PersiaTheme.buildTheme(
            brightness: Brightness.light,
            isPersian: isPersian,
          ),
          darkTheme: PersiaTheme.buildTheme(
            brightness: Brightness.dark,
            isPersian: isPersian,
          ),
          home: home,
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));

  // Fail immediately on any layout overflow or framework exception
  expect(tester.takeException(), isNull, reason: 'Unexpected exception on $name');
  // Hard invariant: never render an Iran flag emoji anywhere in the Flutter UI
  expect(
    find.textContaining('\u{1F1EE}\u{1F1F7}'),
    findsNothing,
    reason: 'Iran flag emoji detected on $name',
  );

  if (Platform.environment['CAPTURE_VISUAL_QA'] == '1') {
    await tester.runAsync(() async {
      final renderObj = boundaryKey.currentContext?.findRenderObject();
      if (renderObj is RenderRepaintBoundary) {
        final image = await renderObj.toImage(pixelRatio: 2.0);
        final byteData =
            await image.toByteData(format: ui.ImageByteFormat.png);
        if (byteData != null) {
          final outDir = Directory('build/visual-qa');
          if (!outDir.existsSync()) {
            outDir.createSync(recursive: true);
          }
          final outFile = File('${outDir.path}/$name.png');
          await outFile.writeAsBytes(byteData.buffer.asUint8List());
        }
      }
    });
  }
}

void main() {
  testWidgets('Visual QA 390x844: Onboarding Welcome (Light FA & Dark EN)',
      (tester) async {
    final cFa = _buildController(isPersian: true, isDark: false);
    await _pumpAndMaybeCapture(
      tester,
      name: 'onboarding_welcome_light_fa',
      isPersian: true,
      isDark: false,
      home: OnboardingScreen(controller: cFa),
    );

    final cEn = _buildController(isPersian: false, isDark: true);
    await _pumpAndMaybeCapture(
      tester,
      name: 'onboarding_welcome_dark_en',
      isPersian: false,
      isDark: true,
      home: OnboardingScreen(controller: cEn),
    );
  });

  testWidgets('Visual QA 390x844: Login (Light FA & Dark EN)', (tester) async {
    final cFa = _buildController(isPersian: true, isDark: false)..session = null;
    await _pumpAndMaybeCapture(
      tester,
      name: 'login_light_fa',
      isPersian: true,
      isDark: false,
      home: LoginScreen(controller: cFa),
    );

    final cEn = _buildController(isPersian: false, isDark: true)..session = null;
    await _pumpAndMaybeCapture(
      tester,
      name: 'login_dark_en',
      isPersian: false,
      isDark: true,
      home: LoginScreen(controller: cEn),
    );
  });

  testWidgets('Visual QA 390x844: Home + Split Bottom Nav (Disconnected Light FA & Connected Dark EN)',
      (tester) async {
    final cDisc =
        _buildController(isPersian: true, isDark: false, connected: false);
    await _pumpAndMaybeCapture(
      tester,
      name: 'home_disconnected_light_fa',
      isPersian: true,
      isDark: false,
      home: MainShell(controller: cDisc),
    );

    final cConn = _buildController(
      isPersian: false,
      isDark: true,
      connected: true,
      paid: true,
    );
    await _pumpAndMaybeCapture(
      tester,
      name: 'home_connected_dark_en',
      isPersian: false,
      isDark: true,
      home: MainShell(controller: cConn),
    );
  });

  testWidgets('Visual QA 390x844: Locations (Light FA & Iran Gateway Dark EN)',
      (tester) async {
    final cFa = _buildController(isPersian: true, isDark: false);
    await _pumpAndMaybeCapture(
      tester,
      name: 'locations_all_light_fa',
      isPersian: true,
      isDark: false,
      home: Scaffold(
        body: LocationsScreen(controller: cFa, onServerSelected: () {}),
      ),
    );

    final cEn = _buildController(isPersian: false, isDark: true);
    await _pumpAndMaybeCapture(
      tester,
      name: 'locations_iran_dark_en',
      isPersian: false,
      isDark: true,
      home: Scaffold(
        body: LocationsScreen(controller: cEn, onServerSelected: () {}),
      ),
    );
  });

  testWidgets('Visual QA 390x844: Account (Trial Light FA & Paid Dark EN)',
      (tester) async {
    final cTrial = _buildController(isPersian: true, isDark: false, paid: false);
    await _pumpAndMaybeCapture(
      tester,
      name: 'account_trial_light_fa',
      isPersian: true,
      isDark: false,
      home: Scaffold(body: AccountScreen(controller: cTrial)),
    );

    final cPaid = _buildController(isPersian: false, isDark: true, paid: true);
    await _pumpAndMaybeCapture(
      tester,
      name: 'account_paid_dark_en',
      isPersian: false,
      isDark: true,
      home: Scaffold(body: AccountScreen(controller: cPaid)),
    );
  });

  testWidgets('Visual QA 390x844: Settings, Speed Gauge & About/Licenses',
      (tester) async {
    final cSet = _buildController(isPersian: true, isDark: false);
    await _pumpAndMaybeCapture(
      tester,
      name: 'settings_light_fa',
      isPersian: true,
      isDark: false,
      home: Scaffold(body: SettingsScreen(controller: cSet)),
    );

    final cSpeed = _buildController(isPersian: false, isDark: true);
    cSpeed.speedTestStage = SpeedTestStage.complete;
    cSpeed.lastSpeedTest = SpeedTestResult(
      latencyMs: 42,
      jitterMs: 5,
      downloadMbps: 64.5,
      bytesDownloaded: 2097152,
      isMeasured: true,
      measuredAt: DateTime(2026, 12, 9),
    );
    await _pumpAndMaybeCapture(
      tester,
      name: 'speed_test_measured_dark_en',
      isPersian: false,
      isDark: true,
      home: SpeedTestScreen(controller: cSpeed),
    );

    final cAbout = _buildController(isPersian: false, isDark: false);
    await _pumpAndMaybeCapture(
      tester,
      name: 'about_licenses_light_en',
      isPersian: false,
      isDark: false,
      home: AboutLicensesScreen(controller: cAbout),
    );
  });
}
