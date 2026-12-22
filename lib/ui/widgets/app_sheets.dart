import 'dart:ui';
import 'package:flutter/material.dart';
import '../../core/i18n/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models.dart';
import '../../state/app_controller.dart';
import 'liquid_glass.dart';
import 'persia_logo.dart';

/// Shows a Liquid Glass modal bottom sheet with proper RTL/LTR directionality.
Future<T?> showLiquidSheet<T>({
  required BuildContext context,
  required bool isPersian,
  required WidgetBuilder builder,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => Directionality(
      textDirection: isPersian ? TextDirection.rtl : TextDirection.ltr,
      child: builder(ctx),
    ),
  );
}

class _SheetChrome extends StatelessWidget {
  final Widget child;
  final double maxHeightFactor;

  const _SheetChrome({
    super.key,
    required this.child,
    this.maxHeightFactor = 0.86,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final maxHeight = MediaQuery.of(context).size.height * maxHeightFactor;
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
            child: Container(
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF121A2A).withValues(alpha: 0.94)
                    : Colors.white.withValues(alpha: 0.95),
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(30)),
                border: Border(
                  top: BorderSide(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.14)
                        : Colors.white,
                  ),
                ),
              ),
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(height: 10),
                    Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.22)
                            : const Color(0xFFCBD5E1),
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                    Flexible(child: child),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Privacy & Legal transparency sheet shown from Login & Settings.
class PrivacyLegalSheet extends StatelessWidget {
  final bool isPersian;
  final bool showNoLogsClaim;

  const PrivacyLegalSheet({
    super.key,
    required this.isPersian,
    this.showNoLogsClaim = false,
  });

  @override
  Widget build(BuildContext context) {
    final s = AppStrings(isPersian);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted = isDark ? PersiaColors.mutedDark : PersiaColors.mutedLight;

    final items = <(IconData, String, String)>[
      (
        Icons.lock_outline_rounded,
        isPersian ? 'رمزنگاری سرتاسری تونل' : 'End-to-End Tunnel Encryption',
        isPersian
            ? 'تمام ترافیک شبکه شما از طریق هسته متن‌باز sing-box و پروتکل‌های مدرن رمزنگاری می‌شود.'
            : 'All VPN traffic is encrypted via the open-source sing-box core using modern protocols.',
      ),
      if (showNoLogsClaim)
        (
          Icons.visibility_off_outlined,
          isPersian ? 'عدم ثبت فعالیت مرور' : 'No Browsing Activity Logs',
          isPersian
              ? 'پرشیا پینگ تاریخچه وب‌سایت‌ها، درخواست‌های DNS یا محتوای ترافیک شما را ذخیره نمی‌کند.'
              : 'Persia Ping does not store your browsing history, DNS queries, or traffic contents.',
        ),
      (
        Icons.devices_rounded,
        isPersian ? 'داده‌های حداقلی حساب' : 'Minimal Account Data',
        isPersian
            ? 'تنها ایمیل حساب، وضعیت اشتراک و شناسه دستگاه‌ها برای مدیریت ظرفیت و سهمیه نگهداری می‌شود.'
            : 'Only your account email, subscription status, and device bindings are stored for quota and slot enforcement.',
      ),
      (
        Icons.delete_forever_outlined,
        isPersian ? 'حق حذف کامل حساب' : 'Full Account Deletion',
        isPersian
            ? 'هر زمان بخواهید می‌توانید از صفحه حساب کاربری تمام دستگاه‌ها و اطلاعات خود را دائمی حذف کنید.'
            : 'You can permanently delete your account and revoke all bound devices anytime from Account.',
      ),
    ];

    return _SheetChrome(
      key: const Key('privacy_legal_sheet'),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const SquircleIconWell(
                  icon: Icons.verified_user_outlined,
                  tone: SquircleTone.blue,
                  size: 40,
                  iconSize: 20,
                  radius: 12,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.privacyPolicyTitle,
                        style: Theme.of(context)
                            .textTheme
                            .titleLarge
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      Text(
                        s.privacyPolicySub,
                        style: TextStyle(fontSize: 12, color: muted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            for (final item in items) ...[
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SquircleIconWell(
                      icon: item.$1,
                      tone: SquircleTone.slate,
                      size: 34,
                      iconSize: 17,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.$2,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            item.$3,
                            style: TextStyle(
                              fontSize: 12,
                              color: muted,
                              height: 1.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 8),
            PrimaryPillButton(
              label: s.closeBtn,
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    );
  }
}

/// 3-step Android OS Always-on VPN / Kill Switch guide sheet.
class KillSwitchGuideSheet extends StatelessWidget {
  final AppController controller;

  const KillSwitchGuideSheet({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings(controller.isPersian);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted = isDark ? PersiaColors.mutedDark : PersiaColors.mutedLight;

    return _SheetChrome(
      key: const Key('kill_switch_guide_sheet'),
      child: AnimatedBuilder(
        animation: controller,
        builder: (context, _) => SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const SquircleIconWell(
                    icon: Icons.lock_rounded,
                    tone: SquircleTone.emerald,
                    size: 40,
                    iconSize: 20,
                    radius: 12,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      s.killSwitchGuideTitle,
                      style: Theme.of(context)
                          .textTheme
                          .titleLarge
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              LiquidGlassCard(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                borderRadius: 20,
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.killSwitch,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            s.killSwitchSub,
                            style: TextStyle(fontSize: 11.5, color: muted),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    LiquidSwitch(
                      value: controller.killSwitch,
                      onChanged: controller.setKillSwitch,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Text(
                s.killSwitchGuideBody,
                style: TextStyle(fontSize: 12.5, color: muted, height: 1.5),
              ),
              const SizedBox(height: 12),
              for (final step in [
                s.killSwitchStep1,
                s.killSwitchStep2,
                s.killSwitchStep3,
              ]) ...[
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.check_circle_rounded,
                        size: 18,
                        color: PersiaColors.mintSuccess,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          step,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            height: 1.45,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 10),
              PrimaryPillButton(
                label: s.closeBtn,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Trial & Daily Free Allowance breakdown sheet (real 3d × 1 GB/d -> 100 MB/d).
class TrialSplashSheet extends StatelessWidget {
  final AppController controller;
  final VoidCallback onOpenAccount;

  const TrialSplashSheet({
    super.key,
    required this.controller,
    required this.onOpenAccount,
  });

  @override
  Widget build(BuildContext context) {
    final s = AppStrings(controller.isPersian);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted = isDark ? PersiaColors.mutedDark : PersiaColors.mutedLight;
    final ent = controller.entitlement;

    return _SheetChrome(
      key: const Key('trial_splash_sheet'),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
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
                    s.trialSplashTitle,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    s.welcomeGiftHeadline,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _TrialPhaseTile(
              icon: Icons.bolt_rounded,
              tone: SquircleTone.blue,
              title: s.trialPhase1Title,
              subtitle: s.trialPhase1Sub,
              muted: muted,
            ),
            const SizedBox(height: 12),
            _TrialPhaseTile(
              icon: Icons.all_inclusive_rounded,
              tone: SquircleTone.emerald,
              title: s.trialPhase2Title,
              subtitle: s.trialPhase2Sub,
              muted: muted,
            ),
            const SizedBox(height: 18),
            if (ent.trialEligible && !ent.isPaid && !ent.isTrial)
              PrimaryPillButton(
                label: s.claimTrial,
                loading: controller.busy,
                onPressed: () async {
                  await controller.claimTrial();
                  if (context.mounted) Navigator.of(context).pop();
                },
              )
            else if (!ent.isPaid)
              PrimaryPillButton(
                label: s.choosePlanCta,
                onPressed: () {
                  Navigator.of(context).pop();
                  onOpenAccount();
                },
              )
            else
              PrimaryPillButton(
                label: s.closeBtn,
                onPressed: () => Navigator.of(context).pop(),
              ),
          ],
        ),
      ),
    );
  }
}

class _TrialPhaseTile extends StatelessWidget {
  final IconData icon;
  final SquircleTone tone;
  final String title;
  final String subtitle;
  final Color muted;

  const _TrialPhaseTile({
    required this.icon,
    required this.tone,
    required this.title,
    required this.subtitle,
    required this.muted,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SquircleIconWell(icon: icon, tone: tone, size: 38, iconSize: 19),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: TextStyle(fontSize: 12, color: muted, height: 1.45),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Spotlight-style frosted glass server search sheet (real controller.servers only).
class SpotlightSearchSheet extends StatefulWidget {
  final AppController controller;
  final void Function(VpnServerNode node, bool isAuto) onSelect;

  const SpotlightSearchSheet({
    super.key,
    required this.controller,
    required this.onSelect,
  });

  @override
  State<SpotlightSearchSheet> createState() => _SpotlightSearchSheetState();
}

class _SpotlightSearchSheetState extends State<SpotlightSearchSheet> {
  final _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final s = AppStrings(c.isPersian);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted = isDark ? PersiaColors.mutedDark : PersiaColors.mutedLight;

    final q = _query.trim().toLowerCase();
    final matches = c.servers.where((node) {
      if (q.isEmpty) return true;
      return node.countryName.toLowerCase().contains(q) ||
          node.countryNameFa.toLowerCase().contains(q) ||
          node.city.toLowerCase().contains(q) ||
          node.cityFa.toLowerCase().contains(q) ||
          node.labelEn.toLowerCase().contains(q) ||
          node.labelFa.toLowerCase().contains(q) ||
          node.countryCode.toLowerCase().contains(q);
    }).toList();

    return _SheetChrome(
      key: const Key('spotlight_search_sheet'),
      maxHeightFactor: 0.80,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              key: const Key('spotlight_search_input'),
              controller: _searchCtrl,
              autofocus: true,
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: s.searchLocations,
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _query.isNotEmpty
                    ? IconButton(
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() => _query = '');
                        },
                        icon: const Icon(Icons.close_rounded, size: 18),
                      )
                    : null,
              ),
            ),
            const SizedBox(height: 12),
            if (matches.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 28),
                child: Column(
                  children: [
                    Icon(Icons.public_off_rounded, size: 36, color: muted),
                    const SizedBox(height: 8),
                    Text(
                      c.servers.isEmpty ? s.noServersAvailable : s.noSearchMatches,
                      style: TextStyle(color: muted, fontSize: 13),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              )
            else
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: matches.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, idx) {
                    final node = matches[idx];
                    final selected =
                        !c.autoMode && c.selectedServer?.id == node.id;
                    return InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: () {
                        Navigator.of(context).pop();
                        widget.onSelect(node, false);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(18),
                          color: selected
                              ? PersiaColors.primaryBlue.withValues(alpha: 0.14)
                              : (isDark
                                  ? Colors.white.withValues(alpha: 0.05)
                                  : const Color(0xFFF3F8FF)),
                          border: Border.all(
                            color: selected
                                ? PersiaColors.skyAccent.withValues(alpha: 0.6)
                                : Colors.transparent,
                          ),
                        ),
                        child: Row(
                          children: [
                            ServerBadgeIcon(node: node, circle: true, size: 32),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${node.localizedCountry(c.isPersian)} · ${node.localizedLabel(c.isPersian)}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13.5,
                                    ),
                                  ),
                                  if (node.localizedSubtitle(c.isPersian) !=
                                      null)
                                    Text(
                                      node.localizedSubtitle(c.isPersian)!,
                                      style:
                                          TextStyle(fontSize: 11, color: muted),
                                    ),
                                ],
                              ),
                            ),
                            if (node.latencyMs > 0) ...[
                              SignalStrengthBars(latencyMs: node.latencyMs),
                              const SizedBox(width: 8),
                              Text(
                                '${node.latencyMs} ms',
                                textDirection: TextDirection.ltr,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Full-featured upgrade paywall styled after the interactive web preview while
/// using only real plans, entitlement state and checkout from AppController.
class PaywallComparisonSheet extends StatefulWidget {
  final AppController controller;
  final VoidCallback onOpenAccount;

  const PaywallComparisonSheet({
    super.key,
    required this.controller,
    required this.onOpenAccount,
  });

  @override
  State<PaywallComparisonSheet> createState() => _PaywallComparisonSheetState();
}

class _PaywallComparisonSheetState extends State<PaywallComparisonSheet> {
  int _users = 1;
  String? _selectedPlanId;

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final s = AppStrings(c.isPersian);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted = isDark ? PersiaColors.mutedDark : PersiaColors.mutedLight;
    final matchingPlans = c.plans
        .where((p) => _users == 1 ? p.maxDevices <= 1 : p.maxDevices >= 2)
        .toList()
      ..sort((a, b) => b.durationDays.compareTo(a.durationDays));
    final plans = matchingPlans.isNotEmpty ? matchingPlans : c.plans;
    final selectedPlans = plans.where((p) => p.id == _selectedPlanId);
    final selected = selectedPlans.isNotEmpty
        ? selectedPlans.first
        : (plans.isEmpty ? null : plans.first);
    final bestDays = plans.isEmpty
        ? 0
        : plans.map((p) => p.durationDays).reduce((a, b) => a > b ? a : b);

    return _SheetChrome(
      key: const Key('paywall_comparison_sheet'),
      maxHeightFactor: 0.92,
      child: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const PersiaLogo(size: 38),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              c.entitlement.isAllowanceExhausted
                                  ? (c.isPersian
                                      ? 'بدون انتظار، نامحدود متصل بمانید'
                                      : 'Keep Connecting Without Limits')
                                  : (c.isPersian
                                      ? 'اینترنت آزاد، نامحدود و همیشه پایدار'
                                      : 'Truly Unlimited, Unstoppable Internet'),
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w800),
                            ),
                            Text(
                              c.isPersian
                                  ? 'انتخاب پلن مناسب برای ادامه اتصال'
                                  : 'Choose a plan that works for you',
                              style: TextStyle(fontSize: 11.5, color: muted),
                            ),
                          ],
                        ),
                      ),
                      LiquidGlassOrb(
                        size: 36,
                        onTap: () => Navigator.of(context).pop(),
                        child: const Icon(Icons.close_rounded, size: 18),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    c.isPersian
                        ? 'اینترنت آزاد، بدون محدودیت حجم و با دسترسی به همه سرورها.'
                        : 'Full access to every server with no daily data cap.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 11.5, color: muted, height: 1.5),
                  ),
                  const SizedBox(height: 12),
                  LiquidGlassCard(
                    borderRadius: 20,
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              flex: 4,
                              child: Text(
                                c.isPersian ? 'امکانات کلیدی' : 'Key features',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                  color: muted,
                                ),
                              ),
                            ),
                            Expanded(
                              flex: 3,
                              child: Text(
                                c.isPersian ? 'رایگان' : 'Free',
                                textAlign: TextAlign.center,
                                style: TextStyle(fontSize: 10.5, color: muted),
                              ),
                            ),
                            Expanded(
                              flex: 3,
                              child: Text(
                                c.isPersian ? 'نامحدود' : 'Unlimited',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  color: PersiaColors.primaryBlue,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const Divider(height: 16),
                        _PaywallFeatureRow(
                          icon: Icons.all_inclusive_rounded,
                          label: c.isPersian ? 'حجم مصرفی' : 'Daily data',
                          free: c.isPersian ? '۱۰۰ مگ / ۱ گیگ' : '100 MB / 1 GB',
                          pro: c.isPersian ? 'کاملاً نامحدود' : 'Unlimited',
                        ),
                        _PaywallFeatureRow(
                          icon: Icons.sports_esports_rounded,
                          label: c.isPersian ? 'سرورهای گیمینگ' : 'Gaming servers',
                          free: c.isPersian ? 'قفل' : 'Locked',
                          pro: c.isPersian ? 'باز و اختصاصی' : 'Unlocked',
                        ),
                        _PaywallFeatureRow(
                          icon: Icons.devices_rounded,
                          label: c.isPersian ? 'دستگاه هم‌زمان' : 'Devices',
                          free: c.isPersian ? '۱ دستگاه' : '1 device',
                          pro: c.isPersian ? 'تا ۲ دستگاه' : 'Up to 2',
                        ),
                        _PaywallFeatureRow(
                          icon: Icons.bolt_rounded,
                          label: c.isPersian ? 'اولویت شبکه' : 'Network priority',
                          free: c.isPersian ? 'استاندارد' : 'Standard',
                          pro: c.isPersian ? 'حداکثر' : 'Priority',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          s.availablePlans,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      LiquidGlassCard(
                        borderRadius: 999,
                        padding: const EdgeInsets.all(3),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _PaywallUserChoice(
                              key: const Key('paywall-users-1'),
                              label: s.oneUserLabel,
                              active: _users == 1,
                              onTap: () => setState(() {
                                _users = 1;
                                _selectedPlanId = null;
                              }),
                            ),
                            _PaywallUserChoice(
                              key: const Key('paywall-users-2'),
                              label: s.twoUsersLabel,
                              active: _users == 2,
                              onTap: () => setState(() {
                                _users = 2;
                                _selectedPlanId = null;
                              }),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (plans.isEmpty)
                    LiquidGlassCard(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        s.noPlansAvailable,
                        textAlign: TextAlign.center,
                        style: TextStyle(color: muted),
                      ),
                    )
                  else
                    for (final plan in plans)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: _PaywallPlanChoice(
                          key: Key('paywall-plan-${plan.id}'),
                          plan: plan,
                          isPersian: c.isPersian,
                          selected: selected?.id == plan.id,
                          bestValue: plan.durationDays == bestDays && plans.length > 1,
                          onTap: () => setState(() => _selectedPlanId = plan.id),
                        ),
                      ),
                ],
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(18, 10, 18, 16),
            decoration: BoxDecoration(
              color: isDark
                  ? const Color(0xFF0C121E).withValues(alpha: 0.94)
                  : const Color(0xFFEDF5FF).withValues(alpha: 0.96),
              border: Border(
                top: BorderSide(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.08)
                      : Colors.white,
                ),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (c.requiresVpnDisconnectForCheckout) ...[
                  Text(
                    s.vpnMustBeOffForPurchase,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: PersiaColors.warningAmber,
                    ),
                  ),
                  const SizedBox(height: 7),
                ],
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 12,
                  runSpacing: 4,
                  children: [
                    _PaywallTrustItem(
                      icon: Icons.verified_user_rounded,
                      color: PersiaColors.mintSuccess,
                      label: s.instantActivation,
                    ),
                    _PaywallTrustItem(
                      icon: Icons.send_rounded,
                      color: const Color(0xFF229ED9),
                      label: s.telegramSupport,
                    ),
                    if (c.remoteConfig.showNoLogsClaim)
                      _PaywallTrustItem(
                        icon: Icons.visibility_off_rounded,
                        color: PersiaColors.skyAccent,
                        label: s.chipNoLogs,
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                PrimaryPillButton(
                  key: const Key('paywall-primary-cta'),
                  label: selected == null
                      ? s.noPlansAvailable
                      : '${s.buyPlan} · ${PersiaFormatters.formatToman(selected.priceAmount, c.isPersian)}',
                  loading: c.busy,
                  onPressed: selected == null || c.busy ||
                          c.requiresVpnDisconnectForCheckout
                      ? null
                      : () => c.startCheckout(selected),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PaywallTrustItem extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;

  const _PaywallTrustItem({
    required this.icon,
    required this.color,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: Theme.of(context).brightness == Brightness.dark
                ? PersiaColors.mutedDark
                : PersiaColors.mutedLight,
          ),
        ),
      ],
    );
  }
}

class _PaywallUserChoice extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _PaywallUserChoice({
    super.key,
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onTap,
      style: TextButton.styleFrom(
        minimumSize: const Size(44, 34),
        padding: const EdgeInsets.symmetric(horizontal: 10),
        foregroundColor: active ? Colors.white : PersiaColors.mutedLight,
        backgroundColor: active ? PersiaColors.primaryBlue : Colors.transparent,
        shape: const StadiumBorder(),
      ),
      child: Text(
        label,
        style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800),
      ),
    );
  }
}

class _PaywallFeatureRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String free;
  final String pro;

  const _PaywallFeatureRow({
    required this.icon,
    required this.label,
    required this.free,
    required this.pro,
  });

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).brightness == Brightness.dark
        ? PersiaColors.mutedDark
        : PersiaColors.mutedLight;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(
            flex: 4,
            child: Row(
              children: [
                Icon(icon, size: 14, color: PersiaColors.skyAccent),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              free,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 9.5, color: muted),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              pro,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 9.5,
                color: PersiaColors.mintSuccess,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PaywallPlanChoice extends StatelessWidget {
  final SubscriptionPlan plan;
  final bool isPersian;
  final bool selected;
  final bool bestValue;
  final VoidCallback onTap;

  const _PaywallPlanChoice({
    super.key,
    required this.plan,
    required this.isPersian,
    required this.selected,
    required this.bestValue,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted = isDark ? PersiaColors.mutedDark : PersiaColors.mutedLight;
    final daily = plan.durationDays > 0
        ? (plan.priceAmount / plan.durationDays).round()
        : plan.priceAmount;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: LiquidGlassCard(
        borderRadius: 22,
        highlighted: selected,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        child: Row(
          children: [
            Icon(
              selected ? Icons.check_circle_rounded : Icons.circle_outlined,
              color: selected ? PersiaColors.primaryBlue : muted,
              size: 20,
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    plan.localizedName(isPersian),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
                  ),
                  Text(
                    isPersian
                        ? 'روزی ${PersiaFormatters.formatToman(daily, true)}'
                        : '${PersiaFormatters.formatToman(daily, false)} / day',
                    style: TextStyle(
                      fontSize: 10,
                      color: bestValue ? PersiaColors.mintSuccess : muted,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (bestValue)
                    Text(
                      isPersian ? 'به‌صرفه‌ترین' : 'Best value',
                      style: const TextStyle(
                        fontSize: 9.5,
                        color: PersiaColors.mintSuccess,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Text(
              PersiaFormatters.formatToman(plan.priceAmount, isPersian),
              style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800),
            ),
          ],
        ),
      ),
    );
  }
}
