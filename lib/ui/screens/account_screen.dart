import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/i18n/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models.dart';
import '../../state/app_controller.dart';
import '../widgets/app_sheets.dart';
import '../widgets/liquid_glass.dart';
import '../widgets/persia_logo.dart';
import 'devices_screen.dart';

class AccountScreen extends StatefulWidget {
  final AppController controller;
  const AccountScreen({super.key, required this.controller});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  int _selectedUsers = 1;
  String? _selectedPlanId;
  final _promoCtrl = TextEditingController();

  @override
  void dispose() {
    _promoCtrl.dispose();
    super.dispose();
  }

  Future<void> _startTwoStepDeleteAccount(BuildContext context) async {
    final s = AppStrings(widget.controller.isPersian);
    final step1 = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        key: const Key('delete_account_step1_dialog'),
        title: Text(s.deleteAccountStep1Title),
        content: Text(s.deleteAccountStep1Body),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(s.cancelBtn),
          ),
          FilledButton(
            key: const Key('delete_account_step1_confirm'),
            style: FilledButton.styleFrom(
              backgroundColor: PersiaColors.dangerRed,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(s.deleteAccountStep1Confirm),
          ),
        ],
      ),
    );
    if (step1 != true || !context.mounted) return;

    final step2 = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        key: const Key('delete_account_step2_dialog'),
        title: Text(s.deleteAccountStep2Title),
        content: Text(s.deleteAccountStep2Body),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(s.cancelBtn),
          ),
          FilledButton(
            key: const Key('delete_account_step2_confirm'),
            style: FilledButton.styleFrom(
              backgroundColor: PersiaColors.dangerRed,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(s.deleteAccountStep2Confirm),
          ),
        ],
      ),
    );
    if (step2 == true) {
      await widget.controller.deleteAccount();
    }
  }

  List<SubscriptionPlan> _plansForUsers(List<SubscriptionPlan> all) {
    if (all.isEmpty) return const [];
    final matching = _selectedUsers == 1
        ? all.where((p) => p.maxDevices <= 1).toList()
        : all.where((p) => p.maxDevices >= 2).toList();
    final list = matching.isNotEmpty ? matching : List<SubscriptionPlan>.from(all);
    list.sort((a, b) => a.durationDays.compareTo(b.durationDays));
    return list;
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
        final ent = c.entitlement;
        final isExhausted = ent.isAllowanceExhausted;
        final visiblePlans = _plansForUsers(c.plans);

        final SubscriptionPlan? activePlan = visiblePlans.isEmpty
            ? null
            : visiblePlans.firstWhere(
                (p) => p.id == _selectedPlanId,
                orElse: () => visiblePlans.last,
              );
        final longestDuration = visiblePlans.isEmpty
            ? 0
            : visiblePlans
                .map((p) => p.durationDays)
                .reduce((a, b) => a > b ? a : b);

        final membershipTitle = ent.isPaid
            ? s.unlimitedPlan
            : isExhausted
                ? s.limitReachedTitle
                : ent.isTrial
                    ? (c.isPersian
                        ? 'تست رایگان · روز ${PersiaFormatters.localizeDigits('${ent.trialDay}', true)} از ${PersiaFormatters.localizeDigits('${ent.trialTotalDays}', true)}'
                        : 'Free Trial · Day ${ent.trialDay} of ${ent.trialTotalDays}')
                    : ent.localizedPlanName(c.isPersian);

        final membershipBadge = ent.isPaid
            ? (c.isPersian ? 'نامحدود' : 'Unlimited')
            : isExhausted
                ? (c.isPersian ? 'نیاز به ارتقا' : 'Upgrade')
                : (c.isPersian ? 'فعال' : 'Active');

        return AmbientBackdrop(
          dangerGlow: isExhausted,
          child: SafeArea(
            bottom: false,
            child: Column(
              children: [
                // PINNED HEADER
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                  child: Row(
                    children: [
                      const PersiaLogo(size: 36),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.accountTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(fontWeight: FontWeight.w800),
                            ),
                            if ((c.session?.email ?? '').isNotEmpty)
                              Text(
                                c.session!.email,
                                textDirection: TextDirection.ltr,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 11.5, color: muted),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.verified_user_rounded,
                            size: 15,
                            color: isExhausted
                                ? PersiaColors.dangerRed
                                : ent.isPaid
                                    ? PersiaColors.mintSuccess
                                    : (isDark
                                        ? PersiaColors.lightSky
                                        : PersiaColors.primaryBlue),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            membershipBadge,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: isExhausted
                                  ? PersiaColors.dangerRed
                                  : ent.isPaid
                                      ? PersiaColors.mintSuccess
                                      : (isDark
                                          ? PersiaColors.lightSky
                                          : PersiaColors.primaryBlue),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // SCROLLABLE BODY
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 112),
                    children: [
                      // Real Error Banner (MUST preserve Key('account_error_banner')!)
                      if (c.errorMessage != null) ...[
                        LiquidGlassCard(
                          key: const Key('account_error_banner'),
                          danger: true,
                          borderRadius: 20,
                          padding: const EdgeInsets.all(13),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.error_outline_rounded,
                                color: PersiaColors.dangerRed,
                                size: 18,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  c.errorMessage!,
                                  style: const TextStyle(
                                    color: PersiaColors.dangerRed,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],

                      if (c.infoMessage != null) ...[
                        LiquidGlassCard(
                          borderRadius: 20,
                          padding: const EdgeInsets.all(13),
                          overrideBorder:
                              PersiaColors.mintSuccess.withValues(alpha: 0.5),
                          child: Text(
                            c.infoMessage!,
                            style: const TextStyle(
                              color: PersiaColors.mintSuccess,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],

                      // 1. LIVE MEMBERSHIP & DAILY ALLOWANCE HERO CARD
                      LiquidGlassCard(
                        key: const Key('account_membership_card'),
                        borderRadius: 26,
                        solidGradientSapphire: ent.isPaid,
                        danger: isExhausted,
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        s.activeSubscription,
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: ent.isPaid
                                              ? const Color(0xFFBAE6FD)
                                              : muted,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        membershipTitle,
                                        style: TextStyle(
                                          fontSize: 16.5,
                                          fontWeight: FontWeight.w800,
                                          color:
                                              ent.isPaid ? Colors.white : null,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  c.isPersian
                                      ? '${PersiaFormatters.localizeDigits('${ent.devicesUsed}', true)} از ${PersiaFormatters.localizeDigits('${ent.maxDevices}', true)} دستگاه'
                                      : '${ent.devicesUsed}/${ent.maxDevices} devices',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: ent.isPaid ? Colors.white : muted,
                                  ),
                                ),
                              ],
                            ),
                            if (!ent.isPaid) ...[
                              const SizedBox(height: 14),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(99),
                                child: Container(
                                  height: 6,
                                  width: double.infinity,
                                  color: isExhausted
                                      ? PersiaColors.dangerRed
                                          .withValues(alpha: 0.24)
                                      : (isDark
                                          ? Colors.white.withValues(alpha: 0.12)
                                          : const Color(0xFFDCE6F5)),
                                  child: FractionallySizedBox(
                                    alignment:
                                        AlignmentDirectional.centerStart,
                                    widthFactor:
                                        ent.usageRatio.clamp(0.04, 1.0),
                                    child: Container(
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          colors: isExhausted
                                              ? const [
                                                  PersiaColors.dangerRed,
                                                  Color(0xFFFF6B86),
                                                ]
                                              : const [
                                                  PersiaColors.primaryBlue,
                                                  PersiaColors.skyAccent,
                                                  PersiaColors.emeraldBright,
                                                ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    c.isPersian
                                        ? '${PersiaFormatters.formatDataCompact(ent.dailyUsedMb)} از ${PersiaFormatters.formatDataCompact(ent.dailyLimitMb)} امروز'
                                        : '${PersiaFormatters.formatDataCompact(ent.dailyUsedMb)} / ${PersiaFormatters.formatDataCompact(ent.dailyLimitMb)} today',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: isExhausted
                                          ? PersiaColors.dangerRed
                                          : muted,
                                    ),
                                  ),
                                  if (ent.trialEligible && !ent.canConnect)
                                    TextButton(
                                      onPressed: c.busy ? null : c.claimTrial,
                                      style: TextButton.styleFrom(
                                        padding: EdgeInsets.zero,
                                        minimumSize: const Size(0, 24),
                                      ),
                                      child: Text(
                                        s.claimTrial,
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              InkWell(
                                borderRadius: BorderRadius.circular(14),
                                onTap: () => showLiquidSheet(
                                  context: context,
                                  isPersian: c.isPersian,
                                  builder: (_) => PaywallComparisonSheet(
                                    controller: c,
                                    onOpenAccount: () {},
                                  ),
                                ),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 9,
                                  ),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(14),
                                    color: isExhausted
                                        ? PersiaColors.dangerRed
                                        : (isDark
                                            ? Colors.white
                                                .withValues(alpha: 0.08)
                                            : const Color(0xFFEAF3FF)),
                                  ),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        s.comparePlansBtn,
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w800,
                                          color: isExhausted
                                              ? Colors.white
                                              : (isDark
                                                  ? PersiaColors.lightSky
                                                  : PersiaColors.primaryBlue),
                                        ),
                                      ),
                                      Icon(
                                        c.isPersian
                                            ? Icons.chevron_left_rounded
                                            : Icons.chevron_right_rounded,
                                        size: 16,
                                        color: isExhausted
                                            ? Colors.white
                                            : (isDark
                                                ? PersiaColors.lightSky
                                                : PersiaColors.primaryBlue),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),

                      // 2. UNLIMITED PLANS SECTION + 1 / 2 USERS SEGMENTED TOGGLE
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  s.availablePlans,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  s.plansSubline,
                                  style: TextStyle(fontSize: 11, color: muted),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          LiquidGlassCard(
                            borderRadius: 999,
                            padding: const EdgeInsets.all(3),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _UsersPill(
                                  key: const Key('account_plan_users_1'),
                                  label: s.oneUserLabel,
                                  active: _selectedUsers == 1,
                                  onTap: () =>
                                      setState(() => _selectedUsers = 1),
                                ),
                                _UsersPill(
                                  key: const Key('account_plan_users_2'),
                                  label: s.twoUsersLabel,
                                  active: _selectedUsers == 2,
                                  onTap: () =>
                                      setState(() => _selectedUsers = 2),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      if (visiblePlans.isEmpty)
                        LiquidGlassCard(
                          borderRadius: 22,
                          padding: const EdgeInsets.all(18),
                          child: Column(
                            children: [
                              Text(
                                s.noPlansAvailable,
                                textAlign: TextAlign.center,
                                style: TextStyle(fontSize: 12.5, color: muted),
                              ),
                              const SizedBox(height: 10),
                              OutlinedButton.icon(
                                onPressed: c.refreshUserData,
                                icon: const Icon(Icons.refresh_rounded, size: 17),
                                label: Text(s.retryBtn),
                              ),
                            ],
                          ),
                        )
                      else ...[
                        for (final plan in visiblePlans) ...[
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: _PlanSelectionCard(
                              plan: plan,
                              selected: activePlan?.id == plan.id,
                              isBestValue: visiblePlans.length > 1 &&
                                  plan.durationDays == longestDuration,
                              isPersian: c.isPersian,
                              s: s,
                              onTap: () =>
                                  setState(() => _selectedPlanId = plan.id),
                            ),
                          ),
                        ],
                        const SizedBox(height: 4),
                        TextField(
                          key: const Key('account_promo_input'),
                          controller: _promoCtrl,
                          textDirection: TextDirection.ltr,
                          decoration: InputDecoration(
                            labelText: s.promoCodeLabel,
                            prefixIcon: const Icon(
                              Icons.confirmation_number_outlined,
                              size: 19,
                            ),
                            isDense: true,
                          ),
                        ),
                        const SizedBox(height: 12),
                        if (c.requiresVpnDisconnectForCheckout) ...[
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: PersiaColors.warningAmber.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: PersiaColors.warningAmber.withValues(alpha: 0.35),
                              ),
                            ),
                            child: Text(
                              s.vpnMustBeOffForPurchase,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: PersiaColors.warningAmber,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                        ],
                        if (activePlan != null)
                          PrimaryPillButton(
                            key: const Key('account_subscribe_btn'),
                            label:
                                '${s.buyPlan} · ${PersiaFormatters.formatToman(activePlan.priceAmount, c.isPersian)}',
                            loading: c.busy,
                            onPressed: c.busy || c.requiresVpnDisconnectForCheckout
                                ? null
                                : () => c.startCheckout(
                                      activePlan,
                                      discountCode: _promoCtrl.text,
                                    ),
                          ),
                        const SizedBox(height: 10),
                        Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 14,
                          runSpacing: 6,
                          children: [
                            _TrustItem(
                              icon: Icons.verified_user_rounded,
                              color: PersiaColors.mintSuccess,
                              label: s.instantActivation,
                            ),
                            _TrustItem(
                              icon: Icons.send_rounded,
                              color: const Color(0xFF229ED9),
                              label: s.telegramSupport,
                            ),
                            if (c.remoteConfig.showNoLogsClaim)
                              _TrustItem(
                                icon: Icons.visibility_off_rounded,
                                color: PersiaColors.skyAccent,
                                label: s.chipNoLogs,
                              ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 18),

                      // 3. CONNECTED DEVICES SHORTCUT CARD
                      LiquidGlassCard(
                        borderRadius: 24,
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            const SquircleIconWell(
                              icon: Icons.smartphone_rounded,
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
                                    s.devicesTitle,
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    c.isPersian
                                        ? '${PersiaFormatters.localizeDigits('${ent.devicesUsed}', true)} از ${PersiaFormatters.localizeDigits('${ent.maxDevices}', true)} اسلات فعال'
                                        : '${ent.devicesUsed} of ${ent.maxDevices} active slots',
                                    style: TextStyle(fontSize: 11.5, color: muted),
                                  ),
                                ],
                              ),
                            ),
                            TextButton(
                              key: const Key('account_manage_devices_btn'),
                              onPressed: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        DevicesScreen(controller: c),
                                  ),
                                );
                              },
                              child: Text(
                                s.manageDevicesBtn,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // 4. SUPPORT & ACCOUNT MANAGEMENT GLASS CARD
                      LiquidGlassCard(
                        borderRadius: 24,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        child: Column(
                          children: [
                            _AccountActionRow(
                              icon: Icons.send_rounded,
                              tone: SquircleTone.sky,
                              label: s.telegramSupport,
                              labelColor: const Color(0xFF1B92CE),
                              trailing: Icon(
                                c.isPersian
                                    ? Icons.chevron_left_rounded
                                    : Icons.chevron_right_rounded,
                                size: 18,
                                color: const Color(0xFF229ED9),
                              ),
                              onTap: () {
                                final url = c.remoteConfig.supportTelegramUrl;
                                if (url.isNotEmpty) {
                                  launchUrl(
                                    Uri.parse(url),
                                    mode: LaunchMode.externalApplication,
                                  );
                                }
                              },
                            ),
                            Divider(
                              height: 1,
                              color: isDark
                                  ? Colors.white.withValues(alpha: 0.06)
                                  : const Color(0xFFE7EFFA),
                            ),
                            _AccountActionRow(
                              icon: Icons.logout_rounded,
                              tone: SquircleTone.slate,
                              label: s.signOut,
                              onTap: c.busy ? null : c.signOut,
                            ),
                            Divider(
                              height: 1,
                              color: isDark
                                  ? Colors.white.withValues(alpha: 0.06)
                                  : const Color(0xFFE7EFFA),
                            ),
                            _AccountActionRow(
                              key: const Key('delete_account_btn'),
                              icon: Icons.delete_forever_outlined,
                              tone: SquircleTone.rose,
                              label: s.deleteAccount,
                              labelColor: PersiaColors.dangerRed,
                              onTap: c.busy
                                  ? null
                                  : () => _startTwoStepDeleteAccount(context),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _UsersPill extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _UsersPill({
    super.key,
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted = isDark ? PersiaColors.mutedDark : PersiaColors.mutedLight;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          gradient: active
              ? const LinearGradient(
                  colors: [PersiaColors.primaryBlue, PersiaColors.skyAccent],
                )
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: active ? Colors.white : muted,
          ),
        ),
      ),
    );
  }
}

class _PlanSelectionCard extends StatelessWidget {
  final SubscriptionPlan plan;
  final bool selected;
  final bool isBestValue;
  final bool isPersian;
  final AppStrings s;
  final VoidCallback onTap;

  const _PlanSelectionCard({
    required this.plan,
    required this.selected,
    required this.isBestValue,
    required this.isPersian,
    required this.s,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted = isDark ? PersiaColors.mutedDark : PersiaColors.mutedLight;
    final dailyCost = plan.durationDays > 0
        ? (plan.priceAmount / plan.durationDays).round()
        : plan.priceAmount;

    return GestureDetector(
      onTap: onTap,
      child: LiquidGlassCard(
        borderRadius: 24,
        highlighted: selected,
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: selected ? PersiaColors.primaryBlue : Colors.transparent,
                border: Border.all(
                  width: 2,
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
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    plan.localizedName(isPersian),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    isPersian
                        ? 'معادل روزی ${PersiaFormatters.formatToman(dailyCost, true)}'
                        : '~${PersiaFormatters.formatToman(dailyCost, false)} / day',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: isBestValue ? PersiaColors.mintSuccess : muted,
                    ),
                  ),
                  if (isBestValue) ...[
                    const SizedBox(height: 3),
                    Text(
                      s.bestValueBadge,
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        color: PersiaColors.mintSuccess,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  PersiaFormatters.formatToman(plan.priceAmount, isPersian),
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  isPersian
                      ? '${PersiaFormatters.localizeDigits('${plan.durationDays}', true)} روز · ${PersiaFormatters.localizeDigits('${plan.maxDevices}', true)} کاربر'
                      : '${plan.durationDays}d · ${plan.maxDevices} user${plan.maxDevices == 1 ? '' : 's'}',
                  style: TextStyle(fontSize: 10.5, color: muted),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TrustItem extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;

  const _TrustItem({
    required this.icon,
    required this.color,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted = isDark ? PersiaColors.mutedDark : PersiaColors.mutedLight;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: color),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            color: muted,
          ),
        ),
      ],
    );
  }
}

class _AccountActionRow extends StatelessWidget {
  final IconData icon;
  final SquircleTone tone;
  final String label;
  final Color? labelColor;
  final Widget? trailing;
  final VoidCallback? onTap;

  const _AccountActionRow({
    super.key,
    required this.icon,
    required this.tone,
    required this.label,
    this.labelColor,
    this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            SquircleIconWell(icon: icon, tone: tone, size: 32, iconSize: 16),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: labelColor,
                ),
              ),
            ),
            if (trailing != null) trailing!,
          ],
        ),
      ),
    );
  }
}
