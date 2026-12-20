import 'dart:async';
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
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 32),
                children: [
                  // Top Language & Theme Floating Glass Controls
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      LiquidGlassOrb(
                        size: 38,
                        onTap: c.toggleTheme,
                        child: Icon(
                          c.isDark
                              ? Icons.dark_mode_rounded
                              : Icons.light_mode_rounded,
                          size: 18,
                          color: isDark
                              ? PersiaColors.lightSky
                              : PersiaColors.primaryBlue,
                        ),
                      ),
                      const SizedBox(width: 8),
                      InkWell(
                        borderRadius: BorderRadius.circular(99),
                        onTap: c.toggleLanguage,
                        child: Container(
                          height: 38,
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: isDark
                                ? const Color(0xFF171F30).withValues(alpha: 0.84)
                                : Colors.white.withValues(alpha: 0.88),
                            borderRadius: BorderRadius.circular(99),
                            border: Border.all(
                              color: isDark
                                  ? Colors.white.withValues(alpha: 0.14)
                                  : Colors.white,
                            ),
                          ),
                          child: Text(
                            c.isPersian ? 'English' : 'فارسی',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),

                  // Centered Brand Mark & Welcome Headline
                  Center(
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(26),
                        color: isDark
                            ? const Color(0xFF131D30).withValues(alpha: 0.80)
                            : Colors.white.withValues(alpha: 0.85),
                        border: Border.all(
                          color: isDark
                              ? Colors.white.withValues(alpha: 0.16)
                              : Colors.white,
                        ),
                      ),
                      child: const PersiaLogo(size: 70),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    s.loginTitle,
                    textAlign: TextAlign.center,
                    style: Theme.of(context)
                        .textTheme
                        .headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    s.loginSubtitle,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, color: muted, height: 1.55),
                  ),
                  const SizedBox(height: 22),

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

                  // Main Auth Liquid Glass Card
                  LiquidGlassCard(
                    borderRadius: 28,
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        PrimaryPillButton(
                          key: const Key('google_signin_btn'),
                          label: s.continueWithGoogle,
                          icon: Icons.login_rounded,
                          loading: c.busy,
                          onPressed: c.busy ? null : c.signInWithGoogle,
                        ),
                        if (c.remoteConfig.emailOtpEnabled) ...[
                          const SizedBox(height: 20),
                          Row(
                            children: [
                              const Expanded(child: Divider()),
                              Flexible(
                                child: Padding(
                                  padding:
                                      const EdgeInsets.symmetric(horizontal: 12),
                                  child: Text(
                                    s.orEmailOtp,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: muted,
                                    ),
                                  ),
                                ),
                              ),
                              const Expanded(child: Divider()),
                            ],
                          ),
                          const SizedBox(height: 16),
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
                          if (!c.otpRequested)
                            PrimaryPillButton(
                              key: const Key('request_otp_btn'),
                              label: s.sendCode,
                              secondary: true,
                              loading: c.busy,
                              onPressed: c.busy ? null : _sendOtp,
                            )
                          else ...[
                            TextField(
                              key: const Key('otp_code_input'),
                              controller: _codeCtrl,
                              keyboardType: TextInputType.number,
                              textDirection: TextDirection.ltr,
                              maxLength: 6,
                              decoration: InputDecoration(
                                labelText: s.otpCodeLabel,
                                counterText: '',
                                prefixIcon:
                                    const Icon(Icons.pin_outlined),
                              ),
                            ),
                            const SizedBox(height: 12),
                            PrimaryPillButton(
                              key: const Key('verify_otp_btn'),
                              label: s.verifyCode,
                              loading: c.busy,
                              onPressed: c.busy
                                  ? null
                                  : () => c.verifyEmailOtp(
                                        _emailCtrl.text,
                                        _codeCtrl.text,
                                      ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                TextButton(
                                  key: const Key('request_otp_btn'),
                                  onPressed: (c.busy || _resendCooldown > 0)
                                      ? null
                                      : _sendOtp,
                                  child: Text(
                                    _resendCooldown > 0
                                        ? s.resendCodeIn(_resendCooldown)
                                        : s.resendCode,
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ),
                                TextButton(
                                  onPressed: () {
                                    _codeCtrl.clear();
                                    c.otpRequested = false;
                                    c.clearMessages();
                                  },
                                  child: Text(
                                    s.changeEmailBtn,
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ),
                              ],
                            ),
                          ],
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
