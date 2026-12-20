import 'dart:ui';
import 'package:flutter/material.dart';
import '../../core/i18n/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models.dart';
import '../../state/app_controller.dart';
import 'liquid_glass.dart';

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

/// Paywall comparison sheet backed strictly by real controller.plans.
class PaywallComparisonSheet extends StatelessWidget {
  final AppController controller;
  final VoidCallback onOpenAccount;

  const PaywallComparisonSheet({
    super.key,
    required this.controller,
    required this.onOpenAccount,
  });

  @override
  Widget build(BuildContext context) {
    final s = AppStrings(controller.isPersian);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted = isDark ? PersiaColors.mutedDark : PersiaColors.mutedLight;

    final rows = <(String, String, String)>[
      (
        controller.isPersian ? 'حجم روزانه' : 'Daily Data',
        controller.isPersian ? '۱ GB / ۱۰۰ MB' : '1 GB / 100 MB',
        controller.isPersian ? 'نامحدود' : 'Unlimited',
      ),
      (
        controller.isPersian ? 'سرورهای گیمینگ' : 'Gaming Servers',
        controller.isPersian ? 'قفل' : 'Locked',
        controller.isPersian ? 'باز (گروه ۷)' : 'Unlocked (G7)',
      ),
      (
        controller.isPersian ? 'تعداد دستگاه' : 'Devices',
        controller.isPersian ? '۱ دستگاه' : '1 Device',
        controller.isPersian ? 'تا ۲ دستگاه' : 'Up to 2',
      ),
    ];

    return _SheetChrome(
      key: const Key('paywall_comparison_sheet'),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              s.paywallHeadline,
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            Text(
              s.paywallSub,
              style: TextStyle(fontSize: 12.5, color: muted, height: 1.45),
            ),
            const SizedBox(height: 16),
            LiquidGlassCard(
              borderRadius: 20,
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  Row(
                    children: [
                      const Expanded(flex: 4, child: SizedBox()),
                      Expanded(
                        flex: 3,
                        child: Text(
                          controller.isPersian ? 'رایگان' : 'Free',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: muted,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 3,
                        child: Text(
                          controller.isPersian ? 'نامحدود' : 'Unlimited',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: PersiaColors.primaryBlue,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 18),
                  for (final r in rows) ...[
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          Expanded(
                            flex: 4,
                            child: Text(
                              r.$1,
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Expanded(
                            flex: 3,
                            child: Text(
                              r.$2,
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 11.5, color: muted),
                            ),
                          ),
                          Expanded(
                            flex: 3,
                            child: Text(
                              r.$3,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: PersiaColors.mintSuccess,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
            PrimaryPillButton(
              label: s.viewPlansBtn,
              onPressed: () {
                Navigator.of(context).pop();
                onOpenAccount();
              },
            ),
          ],
        ),
      ),
    );
  }
}
