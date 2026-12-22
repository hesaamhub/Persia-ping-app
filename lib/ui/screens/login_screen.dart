import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import '../../core/i18n/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../state/app_controller.dart';
import '../widgets/app_sheets.dart';
import '../widgets/liquid_glass.dart';
import '../widgets/persia_logo.dart';
import 'devices_screen.dart';

class LoginScreen extends StatefulWidget {
  final AppController controller;
  const LoginScreen({super.key, required this.controller});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailCtrl = TextEditingController();
  final _codeCtrl = TextEditingController();
  Timer? _resendTimer;
  int _resendCooldown = 0;
  int _flowStep = 0; // 0 welcome, 1 email, 2 verification code

  @override
  void dispose() {
    _resendTimer?.cancel();
    _emailCtrl.dispose();
    _codeCtrl.dispose();
    super.dispose();
  }

  void _startResendCooldown() {
    _resendTimer?.cancel();
    setState(() => _resendCooldown = 60);
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_resendCooldown <= 1) {
        timer.cancel();
        setState(() => _resendCooldown = 0);
      } else {
        setState(() => _resendCooldown--);
      }
    });
  }

  Future<void> _sendOtp() async {
    final email = _emailCtrl.text.trim();
    if (email.isEmpty) return;
    await widget.controller.requestEmailOtp(email);
    if (mounted && widget.controller.otpRequested) {
      setState(() => _flowStep = 2);
      _startResendCooldown();
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    return AnimatedBuilder(
      animation: c,
      builder: (context, _) {
        final s = AppStrings(c.isPersian);
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final muted = isDark ? PersiaColors.mutedDark : PersiaColors.mutedLight;

        return Scaffold(
          body: AmbientBackdrop(
            child: SafeArea(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                children: [
                  // Hero image and controls mirror the preview welcome composition.
                  SizedBox(
                    height: 342,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.zero,
                          child: Image.asset(
                            'assets/images/login_earth_horizon.jpg',
                            fit: BoxFit.cover,
                            alignment: Alignment.bottomCenter,
                          ),
                        ),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.zero,
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: isDark
                                  ? [
                                      const Color(0x22081326),
                                      const Color(0x5C0B111D),
                                      PersiaColors.darkCanvas.withValues(alpha: 0.98),
                                    ]
                                  : [
                                      const Color(0x220A204E),
                                      const Color(0x33DCEBFF),
                                      PersiaColors.lightCanvas.withValues(alpha: 0.98),
                                    ],
                              stops: const [0, 0.56, 1],
                            ),
                          ),
                        ),
                        Positioned(
                          top: 20,
                          right: 20,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(99),
                            onTap: c.toggleLanguage,
                            child: Container(
                              height: 32,
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(99),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.25),
                                ),
                              ),
                              child: Text(
                                c.isPersian ? 'EN' : 'فا',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          top: 74,
                          left: 0,
                          right: 0,
                          child: Center(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(26),
                              child: BackdropFilter(
                                filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                                child: Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(26),
                                    color: Colors.white.withValues(alpha: 0.14),
                                    border: Border.all(
                                      color: Colors.white.withValues(alpha: 0.28),
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: const Color(0xFF061640).withValues(alpha: 0.48),
                                        blurRadius: 44,
                                        offset: const Offset(0, 20),
                                      ),
                                    ],
                                  ),
                                  child: const PersiaLogo(size: 76),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),

                  if (!c.api.isConfigured) ...[
                    LiquidGlassCard(
                      danger: true,
                      borderRadius: 20,
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.warning_amber_rounded,
                            color: PersiaColors.dangerRed,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              s.apiMissingError,
                              style: const TextStyle(
                                color: PersiaColors.dangerRed,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],

                  if (c.errorMessage != null) ...[
                    LiquidGlassCard(
                      danger: true,
                      borderRadius: 20,
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            c.errorMessage!,
                            style: const TextStyle(
                              color: PersiaColors.dangerRed,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if (c.deviceSlotsFull) ...[
                            const SizedBox(height: 8),
                            Text(
                              s.deviceSlotsFullHint,
                              style: const TextStyle(
                                color: PersiaColors.dangerRed,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 6),
                            TextButton.icon(
                              key: const Key('login_manage_devices_btn'),
                              onPressed: c.isAuthenticated
                                  ? () => Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (_) => DevicesScreen(
                                            controller: c,
                                          ),
                                        ),
                                      )
                                  : null,
                              icon: const Icon(
                                Icons.phonelink_erase_rounded,
                                size: 16,
                              ),
                              label: Text(s.openManageDevices),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],

                  if (c.infoMessage != null) ...[
                    LiquidGlassCard(
                      borderRadius: 20,
                      padding: const EdgeInsets.all(14),
                      overrideBorder:
                          PersiaColors.mintSuccess.withValues(alpha: 0.5),
                      child: Text(
                        c.infoMessage!,
                        style: const TextStyle(
                          color: PersiaColors.mintSuccess,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],

                  // Preview-matched welcome / email / verification card. Authentication
                  // callbacks remain the real controller methods.
                  LiquidGlassCard(
                    borderRadius: 30,
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (_flowStep == 0) ...[
                          Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(
                                  text: c.isPersian ? 'به ' : 'Welcome to ',
                                ),
                                TextSpan(
                                  text: 'Persia Ping',
                                  style: const TextStyle(
                                    color: Color(0xFF1772FF),
                                  ),
                                ),
                                if (c.isPersian) const TextSpan(text: ' خوش آمدید'),
                              ],
                            ),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 23,
                              height: 1.28,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.35,
                              color: isDark ? PersiaColors.inkDark : PersiaColors.inkLight,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            c.isPersian
                                ? 'با یک ورود ساده، اینترنت آزاد و پایدار روی تمام شبکه‌ها در دسترس شماست.'
                                : 'One quick sign-in unlocks fast, resilient internet across every network.',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 12.5, color: muted, height: 1.55),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.verified_user_rounded, size: 14, color: Color(0xFF0E9368)),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  c.remoteConfig.showNoLogsClaim
                                      ? (c.isPersian ? 'رمزگذاری سرتاسری · بدون ثبت گزارش فعالیت' : 'End-to-end encrypted · No activity logs')
                                      : (c.isPersian ? 'اتصال امن و رمزگذاری‌شده Reality' : 'End-to-end encrypted Reality tunnel'),
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF0E9368)),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),
                          PrimaryPillButton(
                            key: const Key('google_signin_btn'),
                            label: c.isPersian ? 'ادامه با گوگل' : 'Continue with Google',
                            leading: Container(
                              width: 20,
                              height: 20,
                              alignment: Alignment.center,
                              decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                              child: const Text('G', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFF1465F0))),
                            ),
                            loading: c.busy,
                            onPressed: c.busy ? null : c.signInWithGoogle,
                          ),
                          if (c.remoteConfig.emailOtpEnabled) ...[
                            const SizedBox(height: 10),
                            PrimaryPillButton(
                              key: const Key('email_signin_btn'),
                              label: c.isPersian ? 'ورود با ایمیل' : 'Sign in with Email',
                              icon: Icons.mail_outline_rounded,
                              secondary: true,
                              onPressed: c.busy
                                  ? null
                                  : () => setState(() {
                                        _flowStep = 1;
                                        c.clearMessages();
                                      }),
                            ),
                          ],
                          const SizedBox(height: 16),
                          Text(
                            c.isPersian
                                ? 'اگر حساب کاربری ندارید، با اولین ورود به‌صورت خودکار برای شما ساخته می‌شود.'
                                : 'New here? Your account is created automatically on your first sign-in.',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 11, color: muted, height: 1.5),
                          ),
                        ] else if (_flowStep == 1) ...[
                          Text(
                            c.isPersian ? 'ورود با ایمیل' : 'Sign in with Email',
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            c.isPersian ? 'کد تأیید را به ایمیل شما می‌فرستیم.' : 'We’ll send a secure sign-in code to your inbox.',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 12.5, color: muted),
                          ),
                          const SizedBox(height: 18),
                          TextField(
                            key: const Key('email_otp_input'),
                            controller: _emailCtrl,
                            keyboardType: TextInputType.emailAddress,
                            textDirection: TextDirection.ltr,
                            decoration: InputDecoration(
                              labelText: s.emailLabel,
                              hintText: s.emailHint,
                              prefixIcon: const Icon(Icons.mail_outline_rounded),
                            ),
                          ),
                          const SizedBox(height: 12),
                          PrimaryPillButton(
                            key: const Key('request_otp_btn'),
                            label: s.sendCode,
                            loading: c.busy,
                            onPressed: c.busy ? null : _sendOtp,
                          ),
                          TextButton(
                            onPressed: () => setState(() => _flowStep = 0),
                            child: Text(c.isPersian ? 'بازگشت' : 'Back'),
                          ),
                        ] else ...[
                          Text(
                            c.isPersian ? 'ایمیلتان را بررسی کنید' : 'Check your email',
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            c.isPersian ? 'کد ۶ رقمی ارسال‌شده را وارد کنید.' : 'Enter the 6-digit code we sent you.',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 12.5, color: muted),
                          ),
                          const SizedBox(height: 18),
                          TextField(
                            key: const Key('otp_code_input'),
                            controller: _codeCtrl,
                            keyboardType: TextInputType.number,
                            textDirection: TextDirection.ltr,
                            textAlign: TextAlign.center,
                            maxLength: 6,
                            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, letterSpacing: 12),
                            decoration: InputDecoration(
                              labelText: s.otpCodeLabel,
                              counterText: '',
                              prefixIcon: const Icon(Icons.pin_outlined),
                            ),
                          ),
                          const SizedBox(height: 12),
                          PrimaryPillButton(
                            key: const Key('verify_otp_btn'),
                            label: s.verifyCode,
                            loading: c.busy,
                            onPressed: c.busy
                                ? null
                                : () => c.verifyEmailOtp(_emailCtrl.text, _codeCtrl.text),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              TextButton(
                                key: const Key('request_otp_btn'),
                                onPressed: c.busy || _resendCooldown > 0 ? null : _sendOtp,
                                child: Text(_resendCooldown > 0 ? s.resendCodeIn(_resendCooldown) : s.resendCode),
                              ),
                              TextButton(
                                onPressed: () {
                                  _codeCtrl.clear();
                                  c.otpRequested = false;
                                  c.clearMessages();
                                  setState(() => _flowStep = 1);
                                },
                                child: Text(s.changeEmailBtn),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),

                  const SizedBox(height: 18),
                  Center(
                    child: Column(
                      children: [
                        Text(
                          s.privacyTermsNote,
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 11.5, color: muted),
                        ),
                        TextButton(
                          onPressed: () => showLiquidSheet(
                            context: context,
                            isPersian: c.isPersian,
                            builder: (_) => PrivacyLegalSheet(
                              isPersian: c.isPersian,
                              showNoLogsClaim: c.remoteConfig.showNoLogsClaim,
                            ),
                          ),
                          child: Text(
                            s.viewPrivacyPolicy,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
