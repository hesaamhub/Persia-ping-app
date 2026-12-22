import 'dart:async';
import 'package:app_links/app_links.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:url_launcher/url_launcher.dart';
import 'core/i18n/app_strings.dart';
import 'core/theme/app_motion.dart';
import 'core/theme/app_theme.dart';
import 'state/app_controller.dart';
import 'ui/screens/login_screen.dart';
import 'ui/screens/main_shell.dart';
import 'ui/screens/onboarding_screen.dart';
import 'ui/widgets/liquid_glass.dart';
import 'ui/widgets/persia_logo.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const PersiaPingApp());
}

class PersiaPingApp extends StatefulWidget {
  final AppController? controller;
  const PersiaPingApp({super.key, this.controller});

  @override
  State<PersiaPingApp> createState() => _PersiaPingAppState();
}

class _PersiaPingAppState extends State<PersiaPingApp> {
  late final AppController _controller;
  StreamSubscription<Uri>? _linkSub;

  @override
  void initState() {
    super.initState();
    _controller = widget.controller ?? AppController();
    _controller.bootstrap();
    _initDeepLinks();
  }

  void _initDeepLinks() {
    try {
      final appLinks = AppLinks();
      _linkSub = appLinks.uriLinkStream.listen((uri) {
        if (uri.scheme == 'persiaping' && uri.host == 'payment') {
          _controller.handlePaymentReturn(uri);
        }
      });
    } catch (_) {}
  }

  @override
  void dispose() {
    _linkSub?.cancel();
    if (widget.controller == null) {
      _controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final locale = _controller.isPersian
            ? const Locale('fa', 'IR')
            : const Locale('en', 'US');

        return MaterialApp(
          title: 'Persia Ping',
          debugShowCheckedModeBanner: false,
          locale: locale,
          supportedLocales: const [
            Locale('fa', 'IR'),
            Locale('en', 'US'),
          ],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          themeMode: _controller.isDark ? ThemeMode.dark : ThemeMode.light,
          theme: PersiaTheme.buildTheme(
            brightness: Brightness.light,
            isPersian: _controller.isPersian,
          ),
          darkTheme: PersiaTheme.buildTheme(
            brightness: Brightness.dark,
            isPersian: _controller.isPersian,
          ),
          home: _buildRoot(),
        );
      },
    );
  }

  Widget _buildRoot() {
    if (!_controller.initialized) {
      return Theme(
        data: PersiaTheme.buildTheme(
          brightness: Brightness.light,
          isPersian: _controller.isPersian,
        ),
        child: const _BootSplash(),
      );
    }

    if (_controller.isMaintenanceBlocked) {
      final s = AppStrings(_controller.isPersian);
      final body = _controller.remoteConfig.maintenanceMessage.trim().isNotEmpty
          ? _controller.remoteConfig.maintenanceMessage.trim()
          : s.maintenanceDefaultBody;
      return _GateScreen(
        key: const Key('maintenance_gate_screen'),
        icon: Icons.build_circle_outlined,
        title: s.maintenanceTitle,
        body: body,
        actionLabel: s.retryBtn,
        busy: _controller.busy,
        onAction: _controller.retryBootstrap,
      );
    }

    if (_controller.isUpdateRequired) {
      final s = AppStrings(_controller.isPersian);
      return _GateScreen(
        key: const Key('force_update_gate_screen'),
        icon: Icons.system_update_rounded,
        title: s.updateRequiredTitle,
        body: s.updateRequiredBody,
        actionLabel: s.updateNowBtn,
        busy: _controller.busy,
        onAction: () async {
          final url = _controller.remoteConfig.supportTelegramUrl;
          if (url.isNotEmpty) {
            await launchUrl(
              Uri.parse(url),
              mode: LaunchMode.externalApplication,
            );
          }
        },
      );
    }

    if (!_controller.onboardingSeen) {
      return OnboardingScreen(controller: _controller);
    }

    if (!_controller.isAuthenticated) {
      return LoginScreen(controller: _controller);
    }

    return MainShell(controller: _controller);
  }
}

class _BootSplash extends StatefulWidget {
  const _BootSplash();

  @override
  State<_BootSplash> createState() => _BootSplashState();
}

class _BootSplashState extends State<_BootSplash>
    with SingleTickerProviderStateMixin {
  late final AnimationController _rotation = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (PersiaMotion.isReduced(context)) {
      _rotation.stop();
      _rotation.value = 0;
    } else if (!_rotation.isAnimating) {
      _rotation.repeat();
    }
  }

  @override
  void dispose() {
    _rotation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: const Key('boot_splash'),
      backgroundColor: Colors.transparent,
      body: AmbientBackdrop(
        child: Center(
          child: RotationTransition(
            turns: _rotation,
            child: const PersiaLogo(
              key: Key('boot_splash_logo'),
              size: 76,
            ),
          ),
        ),
      ),
    );
  }
}

class _GateScreen extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;
  final String actionLabel;
  final bool busy;
  final VoidCallback onAction;

  const _GateScreen({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
    required this.actionLabel,
    required this.busy,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted = isDark ? PersiaColors.mutedDark : PersiaColors.mutedLight;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AmbientBackdrop(
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 380),
                child: LiquidGlassCard(
                  borderRadius: 30,
                  padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const PersiaLogo(size: 64),
                      const SizedBox(height: 18),
                      SquircleIconWell(
                        icon: icon,
                        tone: SquircleTone.blue,
                        size: 52,
                        iconSize: 26,
                        radius: 16,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        title,
                        textAlign: TextAlign.center,
                        style: Theme.of(context)
                            .textTheme
                            .headlineSmall
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        body,
                        textAlign: TextAlign.center,
                        style: Theme.of(context)
                            .textTheme
                            .bodyMedium
                            ?.copyWith(color: muted, height: 1.5),
                      ),
                      const SizedBox(height: 24),
                      PrimaryPillButton(
                        label: actionLabel,
                        loading: busy,
                        onPressed: busy ? null : onAction,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
