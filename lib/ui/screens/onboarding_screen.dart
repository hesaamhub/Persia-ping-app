import 'package:flutter/material.dart';
import '../../core/i18n/app_strings.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_theme.dart';
import '../../state/app_controller.dart';
import '../widgets/liquid_glass.dart';
import '../widgets/persia_logo.dart';

class OnboardingScreen extends StatefulWidget {
  final AppController controller;
  const OnboardingScreen({super.key, required this.controller});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  static const int _totalSteps = 5;
  int _step = 0;
  int _direction = 1;
  String _goal = 'social';
  String _network = 'mci';

  @override
  void initState() {
    super.initState();
    _goal = widget.controller.onboardingGoal;
    _network = widget.controller.onboardingNetwork;
  }

  Future<void> _finish() async {
    await widget.controller.setOnboardingPreferences(
      goal: _goal,
      network: _network,
    );
    await widget.controller.completeOnboarding();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final s = AppStrings(c.isPersian);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted = isDark ? PersiaColors.mutedDark : PersiaColors.mutedLight;
    final progress = (_step + 1) / _totalSteps;

    final ctaLabel = switch (_step) {
      0 => s.onboardingHeroCta,
      1 => s.continueBtn,
      2 => s.continueBtn,
      3 => s.onboardingBuildRouteCta,
      _ => s.onboardingFinishCta,
    };

    return Scaffold(
      key: const Key('onboarding_flow'),
      body: AmbientBackdrop(
        pureWhiteLight: _step == 1,
        child: SafeArea(
          child: Column(
            children: [
              // Pinned Top Progress Bar & Controls
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Row(
                  children: [
                    Opacity(
                      opacity: _step == 0 ? 0.0 : 1.0,
                      child: IgnorePointer(
                        ignoring: _step == 0,
                        child: LiquidGlassOrb(
                          key: const Key('onboarding_back_btn'),
                          size: 38,
                          onTap: () => setState(() {
                            _direction = -1;
                            _step = (_step - 1).clamp(0, _totalSteps - 1);
                          }),
                          child: Icon(
                            c.isPersian
                                ? Icons.arrow_forward_rounded
                                : Icons.arrow_back_rounded,
                            size: 18,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(99),
                            child: Container(
                              height: 5,
                              width: double.infinity,
                              color: isDark
                                  ? Colors.white.withValues(alpha: 0.14)
                                  : Colors.white.withValues(alpha: 0.85),
                              child: LayoutBuilder(
                                builder: (context, constraints) => Align(
                                  alignment: AlignmentDirectional.centerStart,
                                  child: AnimatedContainer(
                                    duration: PersiaMotion.duration(
                                      context,
                                      PersiaMotion.standard,
                                    ),
                                    curve: PersiaMotion.smooth,
                                    width: constraints.maxWidth * progress,
                                    decoration: const BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: [
                                          PersiaColors.primaryBlue,
                                          PersiaColors.vibrantBlue,
                                          PersiaColors.skyAccent,
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            c.isPersian
                                ? 'گام ${PersiaFormatters.localizeDigits('${_step + 1}', true)} از ${PersiaFormatters.localizeDigits('$_totalSteps', true)}'
                                : 'Step ${_step + 1} of $_totalSteps',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    InkWell(
                      key: const Key('onboarding_lang_btn'),
                      borderRadius: BorderRadius.circular(99),
                      onTap: c.toggleLanguage,
                      child: Container(
                        height: 34,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: isDark
                              ? const Color(0xFF151E30).withValues(alpha: 0.82)
                              : Colors.white.withValues(alpha: 0.88),
                          borderRadius: BorderRadius.circular(99),
                          border: Border.all(
                            color: isDark
                                ? Colors.white.withValues(alpha: 0.14)
                                : Colors.white,
                          ),
                        ),
                        child: Text(
                          c.isPersian ? 'EN' : 'فا',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                    if (_step < _totalSteps - 1) ...[
                      const SizedBox(width: 4),
                      TextButton(
                        key: const Key('onboarding_skip_btn'),
                        onPressed: _finish,
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          minimumSize: const Size(44, 34),
                        ),
                        child: Text(
                          s.skipBtn,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: muted,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              // Active Step Viewport with RTL-aware directional slide + fade
              Expanded(
                child: AnimatedSwitcher(
                  duration: PersiaMotion.duration(
                    context,
                    PersiaMotion.standard,
                  ),
                  switchInCurve: PersiaMotion.smooth,
                  switchOutCurve: Curves.easeInCubic,
                  transitionBuilder: (child, animation) {
                    if (PersiaMotion.isReduced(context)) {
                      return child;
                    }
                    final isEntering = child.key == ValueKey(_step);
                    final rtlSign = c.isPersian ? -1.0 : 1.0;
                    final offsetX =
                        (isEntering ? 0.08 : -0.06) * _direction * rtlSign;
                    return FadeTransition(
                      opacity: animation,
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: Offset(offsetX, 0),
                          end: Offset.zero,
                        ).animate(animation),
                        child: child,
                      ),
                    );
                  },
                  child: KeyedSubtree(
                    key: ValueKey(_step),
                    child: switch (_step) {
                      0 => _Step1PrismHero(s: s, isPersian: c.isPersian),
                      1 => _Step2SecurityArchitecture(
                          s: s,
                          showNoLogsClaim: c.remoteConfig.showNoLogsClaim,
                        ),
                      2 => _Step3GoalPicker(
                          s: s,
                          isPersian: c.isPersian,
                          selectedGoal: _goal,
                          onSelect: (g) => setState(() => _goal = g),
                        ),
                      3 => _Step4NetworkPicker(
                          s: s,
                          isPersian: c.isPersian,
                          selectedNetwork: _network,
                          onSelect: (n) => setState(() => _network = n),
                        ),
                      _ => _Step5SummaryGift(
                          s: s,
                          isPersian: c.isPersian,
                          goal: _goal,
                          network: _network,
                        ),
                    },
                  ),
                ),
              ),

              // Pinned Bottom Primary CTA Pill
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                child: PrimaryPillButton(
                  key: const Key('onboarding_primary_cta'),
                  label: ctaLabel,
                  onPressed: () {
                    if (_step < _totalSteps - 1) {
                      setState(() {
                        _direction = 1;
                        _step++;
                      });
                    } else {
                      _finish();
                    }
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Step1PrismHero extends StatelessWidget {
  final AppStrings s;
  final bool isPersian;

  const _Step1PrismHero({required this.s, required this.isPersian});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted = isDark ? PersiaColors.mutedDark : PersiaColors.mutedLight;

    final metrics = <(String, String)>[
      (
        isPersian ? '۱۲+ کشور' : '12+ Countries',
        isPersian ? 'مسیر مستقیم' : 'Direct routes',
      ),
      (
        isPersian ? 'ضد اختلال' : 'Anti-Block',
        isPersian ? 'همراه و وای‌فای' : 'Mobile & Wi-Fi',
      ),
      (
        isPersian ? 'بدون تبلیغ' : 'Zero Ads',
        isPersian ? 'سریع و سبک' : 'Fast & light',
      ),
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
      child: Column(
        children: [
          // Luminous Prism Refractive Visual + Floating PersiaLogo
          SizedBox(
            height: 250,
            width: double.infinity,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned.fill(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(32),
                    child: CustomPaint(
                      painter: _PrismHeroPainter(isDark: isDark),
                    ),
                  ),
                ),
                Positioned(
                  bottom: 18,
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(24),
                      color: isDark
                          ? const Color(0xFF0F1B33).withValues(alpha: 0.78)
                          : Colors.white.withValues(alpha: 0.88),
                      border: Border.all(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.20)
                            : Colors.white,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color:
                              PersiaColors.primaryBlue.withValues(alpha: 0.25),
                          blurRadius: 30,
                          offset: const Offset(0, 14),
                        ),
                      ],
                    ),
                    child: const PersiaLogo(size: 64),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          Text(
            'PERSIA PING',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.8,
              color: isDark ? PersiaColors.lightSky : PersiaColors.primaryBlue,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            s.onboardingTitle1,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  height: 1.32,
                ),
          ),
          const SizedBox(height: 12),
          Text(
            s.onboardingBody1,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: muted, height: 1.65),
          ),
          const SizedBox(height: 22),
          Container(
            padding: const EdgeInsets.only(top: 16),
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.08)
                      : const Color(0xFFD7E4F8),
                ),
              ),
            ),
            child: Row(
              children: [
                for (final m in metrics)
                  Expanded(
                    child: Column(
                      children: [
                        Text(
                          m.$1,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          m.$2,
                          style: TextStyle(fontSize: 10.5, color: muted),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PrismHeroPainter extends CustomPainter {
  final bool isDark;
  _PrismHeroPainter({required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final bgPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: isDark
            ? const [Color(0xFF0A1B3E), Color(0xFF10326E), Color(0xFF0B1427)]
            : const [Color(0xFFCDE5FF), Color(0xFFE3F0FF), Color(0xFFF3F8FF)],
      ).createShader(rect);
    canvas.drawRect(rect, bgPaint);

    // Sweeping refractive prism beams
    final beam1 = Path()
      ..moveTo(size.width * 0.08, size.height * 0.92)
      ..lineTo(size.width * 0.48, size.height * 0.08)
      ..lineTo(size.width * 0.94, size.height * 0.85)
      ..close();
    canvas.drawPath(
      beam1,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            PersiaColors.skyAccent.withValues(alpha: isDark ? 0.45 : 0.34),
            PersiaColors.primaryBlue.withValues(alpha: isDark ? 0.18 : 0.12),
            Colors.transparent,
          ],
        ).createShader(rect),
    );

    // Subtle orbital arcs
    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = (isDark ? PersiaColors.lightSky : PersiaColors.primaryBlue)
          .withValues(alpha: isDark ? 0.25 : 0.18);
    canvas.drawCircle(
      Offset(size.width * 0.5, size.height * 0.46),
      size.width * 0.28,
      ringPaint,
    );
    canvas.drawCircle(
      Offset(size.width * 0.5, size.height * 0.46),
      size.width * 0.42,
      ringPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _PrismHeroPainter oldDelegate) =>
      oldDelegate.isDark != isDark;
}

class _Step2SecurityArchitecture extends StatelessWidget {
  final AppStrings s;
  final bool showNoLogsClaim;

  const _Step2SecurityArchitecture({
    required this.s,
    required this.showNoLogsClaim,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted = isDark ? PersiaColors.mutedDark : PersiaColors.mutedLight;

    Widget chip(IconData icon, Color iconColor, String label) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
        decoration: BoxDecoration(
          color: isDark
              ? const Color(0xFF151E2E).withValues(alpha: 0.92)
              : Colors.white,
          borderRadius: BorderRadius.circular(99),
          border: Border.all(
            color: isDark
                ? Colors.white.withValues(alpha: 0.10)
                : const Color(0xFFEDF2FA),
          ),
          boxShadow: [
            BoxShadow(
              color: (isDark ? Colors.black : const Color(0xFF0F285A))
                  .withValues(alpha: isDark ? 0.32 : 0.065),
              blurRadius: 18,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: iconColor),
            const SizedBox(width: 7),
            Text(
              label,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      );
    }

    return SingleChildScrollView(
      key: const Key('onboarding_security_architecture'),
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
      child: Column(
        children: [
          Text(
            s.onboardingSecurityLine1,
            style: Theme.of(context)
                .textTheme
                .headlineSmall
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                s.onboardingSecurityWordA,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: isDark
                          ? const Color(0xFF8FA0BA)
                          : const Color(0xFF9BA6B8),
                    ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 46,
                height: 25,
                padding: const EdgeInsets.all(3),
                alignment: Alignment.centerRight,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(99),
                  gradient: LinearGradient(
                    colors: isDark
                        ? const [Color(0xFF1A4B94), Color(0xFF2E9BFF)]
                        : const [Color(0xFFDCEEFF), Color(0xFF4AA8FF)],
                  ),
                ),
                child: Container(
                  width: 19,
                  height: 19,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [Color(0xFF2B8CFF), PersiaColors.primaryBlue],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                s.onboardingSecurityWordB,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: isDark
                          ? const Color(0xFF8FA0BA)
                          : const Color(0xFF9BA6B8),
                    ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            s.onboardingBody2,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12.5, color: muted, height: 1.5),
          ),
          const SizedBox(height: 22),

          // Top Browser/Device Pill
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF162033) : Colors.white,
              borderRadius: BorderRadius.circular(99),
              border: Border.all(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.12)
                    : const Color(0xFFEEF2F9),
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF102A60).withValues(alpha: 0.08),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Text(
              s.onboardingBrowserPill,
              style:
                  const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(height: 10),

          // Architectural Browser Window Card with Emerald Shield
          Container(
            width: 290,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF131C2D) : Colors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.10)
                    : const Color(0xFFEDF2FA),
              ),
              boxShadow: [
                BoxShadow(
                  color: (isDark ? Colors.black : const Color(0xFF16346E))
                      .withValues(alpha: isDark ? 0.42 : 0.08),
                  blurRadius: 34,
                  offset: const Offset(0, 14),
                ),
              ],
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        for (int i = 0; i < 3; i++) ...[
                          Container(
                            width: 6,
                            height: 6,
                            margin: const EdgeInsets.only(right: 4),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: isDark
                                  ? Colors.white.withValues(alpha: 0.25)
                                  : const Color(0xFFCBD5E1),
                            ),
                          ),
                        ],
                      ],
                    ),
                    Container(
                      width: 110,
                      height: 10,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(99),
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.08)
                            : const Color(0xFFEEF3FA),
                      ),
                    ),
                    Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: PersiaColors.mintSuccess.withValues(alpha: 0.16),
                      ),
                      child: const Icon(
                        Icons.verified_user_rounded,
                        size: 16,
                        color: PersiaColors.mintSuccess,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    for (int i = 0; i < 4; i++) ...[
                      if (i > 0) const SizedBox(width: 8),
                      Expanded(
                        child: Container(
                          height: 36,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            color: isDark
                                ? Colors.white.withValues(alpha: 0.05)
                                : const Color(0xFFF2F6FC),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: Container(
                        height: 52,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          color: isDark
                              ? Colors.white.withValues(alpha: 0.05)
                              : const Color(0xFFF2F6FC),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 3,
                      child: Container(
                        height: 52,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          color: isDark
                              ? Colors.white.withValues(alpha: 0.06)
                              : const Color(0xFFF2F6FC),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              height: 6,
                              width: 96,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(99),
                                color: isDark
                                    ? Colors.white.withValues(alpha: 0.16)
                                    : const Color(0xFFDCE5F2),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Container(
                              height: 6,
                              width: 64,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(99),
                                color: isDark
                                    ? Colors.white.withValues(alpha: 0.12)
                                    : const Color(0xFFE2EAF5),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Delicate Vertical Connector Lines
          SizedBox(
            width: 170,
            height: 24,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (int i = 0; i < 2; i++)
                  Container(
                    width: 1.5,
                    height: 24,
                    color: isDark
                        ? PersiaColors.skyAccent.withValues(alpha: 0.35)
                        : const Color(0xFFCFE3FC),
                  ),
              ],
            ),
          ),

          // Security Feature Node Chips
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 10,
            runSpacing: 10,
            children: [
              chip(Icons.vpn_key_rounded, PersiaColors.warningAmber,
                  s.chipEncrypted),
              chip(Icons.lock_rounded, const Color(0xFF8B5CF6),
                  s.chipDnsProtection),
              chip(Icons.shield_rounded, PersiaColors.skyAccent,
                  s.chipKillSwitch),
              if (showNoLogsClaim)
                chip(Icons.visibility_off_rounded, PersiaColors.mintSuccess,
                    s.chipNoLogs),
              chip(Icons.public_rounded, PersiaColors.primaryBlue,
                  s.chipGlobalNetwork),
            ],
          ),
        ],
      ),
    );
  }
}

class _Step3GoalPicker extends StatelessWidget {
  final AppStrings s;
  final bool isPersian;
  final String selectedGoal;
  final ValueChanged<String> onSelect;

  const _Step3GoalPicker({
    required this.s,
    required this.isPersian,
    required this.selectedGoal,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted = isDark ? PersiaColors.mutedDark : PersiaColors.mutedLight;

    final options = <(String, IconData, String, String)>[
      (
        'social',
        Icons.public_rounded,
        isPersian ? 'وب‌گردی و شبکه‌های اجتماعی' : 'Social & Everyday Browsing',
        isPersian
            ? 'تلگرام، اینستاگرام و دسترسی روزانه بدون قطعی'
            : 'Telegram, Instagram & uninterrupted browsing',
      ),
      (
        'gaming',
        Icons.sports_esports_rounded,
        isPersian ? 'گیمینگ و پینگ پایین' : 'Gaming & Low Ping',
        isPersian
            ? 'پینگ پایدار و بدون نوسان در بازی‌های آنلاین'
            : 'Low-jitter routes for online gaming (Paid)',
      ),
      (
        'streaming',
        Icons.play_circle_outline_rounded,
        isPersian ? 'استریم و یوتیوب بدون بافر' : 'Streaming & 4K YouTube',
        isPersian
            ? 'پهنای باند آزاد برای تماشای ویدیو با کیفیت بالا'
            : 'Full-bandwidth streaming with zero buffering',
      ),
      (
        'work',
        Icons.work_outline_rounded,
        isPersian ? 'کار، ترید و اتصال ثابت' : 'Remote Work & Trading',
        isPersian
            ? 'IP تمیز و پایدار اروپا برای کارهای حساس'
            : 'Clean, stable European IP for work sessions',
      ),
      (
        'iran_abroad',
        Icons.shield_outlined,
        isPersian
            ? 'دسترسی از خارج به سایت‌های ایرانی'
            : 'Iran Access from Abroad',
        isPersian
            ? 'درگاه امن ایران ویژه ایرانیان خارج از کشور'
            : 'Secure Iran gateway for banking & services',
      ),
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      children: [
        Text(
          s.onboardingGoalHeadline,
          style: Theme.of(context)
              .textTheme
              .titleLarge
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        Text(
          s.onboardingGoalSub,
          style: TextStyle(fontSize: 12.5, color: muted, height: 1.5),
        ),
        const SizedBox(height: 16),
        for (final opt in options) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _SelectableOptionCard(
              key: Key('onboarding_goal_${opt.$1}'),
              icon: opt.$2,
              title: opt.$3,
              subtitle: opt.$4,
              selected: selectedGoal == opt.$1,
              onTap: () => onSelect(opt.$1),
            ),
          ),
        ],
      ],
    );
  }
}

class _Step4NetworkPicker extends StatelessWidget {
  final AppStrings s;
  final bool isPersian;
  final String selectedNetwork;
  final ValueChanged<String> onSelect;

  const _Step4NetworkPicker({
    required this.s,
    required this.isPersian,
    required this.selectedNetwork,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted = isDark ? PersiaColors.mutedDark : PersiaColors.mutedLight;

    final options = <(String, IconData, String, String)>[
      (
        'mci',
        Icons.signal_cellular_alt_rounded,
        isPersian ? 'همراه اول' : 'MCI (Hamrah-e Aval)',
        isPersian
            ? 'بهینه‌سازی مسیر ضد اختلال روی دیتای همراه اول'
            : 'Anti-disruption routing tuned for MCI mobile',
      ),
      (
        'irancell',
        Icons.cell_tower_rounded,
        isPersian ? 'ایرانسل و رایتل' : 'Irancell / Rightel',
        isPersian
            ? 'پایدارسازی پکت و کاهش افت سرعت روی ایرانسل'
            : 'Packet stabilization for Irancell & Rightel',
      ),
      (
        'wifi',
        Icons.wifi_rounded,
        isPersian ? 'وای‌فای و فیبر خانگی' : 'Home Wi-Fi & Fiber',
        isPersian
            ? 'حداکثر سرعت دانلود و استریم روی اینترنت ثابت'
            : 'Peak throughput on ADSL, VDSL & Fiber',
      ),
      (
        'mixed',
        Icons.router_rounded,
        isPersian ? 'ترکیبی (موبایل و وای‌فای)' : 'Mixed (Mobile + Wi-Fi)',
        isPersian
            ? 'تغییر مسیر خودکار هنگام جابه‌جایی بین شبکه‌ها'
            : 'Seamless route switching across networks',
      ),
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      children: [
        Text(
          s.onboardingNetworkHeadline,
          style: Theme.of(context)
              .textTheme
              .titleLarge
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        Text(
          s.onboardingNetworkSub,
          style: TextStyle(fontSize: 12.5, color: muted, height: 1.5),
        ),
        const SizedBox(height: 16),
        for (final opt in options) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _SelectableOptionCard(
              key: Key('onboarding_network_${opt.$1}'),
              icon: opt.$2,
              title: opt.$3,
              subtitle: opt.$4,
              selected: selectedNetwork == opt.$1,
              onTap: () => onSelect(opt.$1),
            ),
          ),
        ],
      ],
    );
  }
}

class _Step5SummaryGift extends StatelessWidget {
  final AppStrings s;
  final bool isPersian;
  final String goal;
  final String network;

  const _Step5SummaryGift({
    required this.s,
    required this.isPersian,
    required this.goal,
    required this.network,
  });

  String _goalLabel() {
    switch (goal) {
      case 'gaming':
        return isPersian ? 'گیمینگ و پینگ پایین' : 'Gaming & Low Ping';
      case 'streaming':
        return isPersian ? 'استریم و ویدیو' : 'Streaming & Video';
      case 'work':
        return isPersian ? 'کار و اتصال پایدار' : 'Remote Work & Stability';
      case 'iran_abroad':
        return isPersian ? 'درگاه ایران از خارج' : 'Iran Access from Abroad';
      default:
        return isPersian ? 'وب‌گردی و شبکه‌های اجتماعی' : 'Social & Browsing';
    }
  }

  String _networkLabel() {
    switch (network) {
      case 'irancell':
        return isPersian ? 'ایرانسل و رایتل' : 'Irancell / Rightel';
      case 'wifi':
        return isPersian ? 'وای‌فای و فیبر خانگی' : 'Home Wi-Fi & Fiber';
      case 'mixed':
        return isPersian ? 'ترکیبی (موبایل و وای‌فای)' : 'Mixed (Mobile + Wi-Fi)';
      default:
        return isPersian ? 'همراه اول' : 'MCI (Hamrah-e Aval)';
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted = isDark ? PersiaColors.mutedDark : PersiaColors.mutedLight;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      children: [
        Text(
          s.onboardingReadyBadge,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w800,
            color: isDark ? PersiaColors.lightSky : PersiaColors.primaryBlue,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          s.onboardingReadyHeadline,
          style: Theme.of(context)
              .textTheme
              .titleLarge
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        Text(
          s.onboardingReadySub,
          style: TextStyle(fontSize: 12.5, color: muted, height: 1.5),
        ),
        const SizedBox(height: 16),

        // Real Saved Preferences Summary Card (Zero fabricated ping/scan claims)
        LiquidGlassCard(
          borderRadius: 24,
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              _SummaryRow(
                icon: Icons.check_circle_rounded,
                label: isPersian
                    ? 'اولویت کاربری: ${_goalLabel()}'
                    : 'Primary Goal: ${_goalLabel()}',
              ),
              const SizedBox(height: 12),
              _SummaryRow(
                icon: Icons.check_circle_rounded,
                label: isPersian
                    ? 'شبکه منتخب: ${_networkLabel()}'
                    : 'Selected Network: ${_networkLabel()}',
              ),
              const SizedBox(height: 12),
              _SummaryRow(
                icon: Icons.check_circle_rounded,
                label: isPersian
                    ? 'هسته رمزنگاری sing-box آماده اتصال'
                    : 'Encrypted sing-box tunnel ready',
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Architectural Deep-Sapphire Welcome Gift Card
        LiquidGlassCard(
          solidGradientSapphire: true,
          borderRadius: 24,
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                s.welcomeGiftBadge,
                style: const TextStyle(
                  color: Color(0xFFBAE6FD),
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                s.welcomeGiftHeadline,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                s.welcomeGiftSub,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.90),
                  fontSize: 12,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final IconData icon;
  final String label;
  const _SummaryRow({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: PersiaColors.mintSuccess),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}

class _SelectableOptionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  const _SelectableOptionCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted = isDark ? PersiaColors.mutedDark : PersiaColors.mutedLight;

    return InkWell(
      borderRadius: BorderRadius.circular(22),
      onTap: onTap,
      child: LiquidGlassCard(
        borderRadius: 22,
        highlighted: selected,
        padding: const EdgeInsets.all(13),
        child: Row(
          children: [
            SquircleIconWell(
              icon: icon,
              tone: selected ? SquircleTone.activeBlue : SquircleTone.blue,
              size: 42,
              iconSize: 20,
              radius: 13,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11, color: muted, height: 1.35),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: selected ? PersiaColors.primaryBlue : Colors.transparent,
                border: Border.all(
                  width: 1.8,
                  color: selected
                      ? PersiaColors.primaryBlue
                      : (isDark
                          ? Colors.white.withValues(alpha: 0.28)
                          : const Color(0xFFCBD5E1)),
                ),
              ),
              child: selected
                  ? const Icon(Icons.check_rounded,
                      size: 14, color: Colors.white)
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}
