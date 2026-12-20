import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/config/app_env.dart';
import '../../core/i18n/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../state/app_controller.dart';
import '../widgets/app_sheets.dart';
import '../widgets/liquid_glass.dart';
import '../widgets/persia_logo.dart';
import 'about_licenses_screen.dart';
import 'speed_test_screen.dart';

class SettingsScreen extends StatelessWidget {
  final AppController controller;
  final VoidCallback? onOpenAccount;
  final VoidCallback? onOpenSpeed;

  const SettingsScreen({
    super.key,
    required this.controller,
    this.onOpenAccount,
    this.onOpenSpeed,
  });

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return AnimatedBuilder(
      animation: c,
      builder: (context, _) {
        final s = AppStrings(c.isPersian);
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final muted = isDark ? PersiaColors.mutedDark : PersiaColors.mutedLight;
        final ver = c.appVersion;
        final ent = c.entitlement;

        final accountSub = ent.isPaid
            ? (c.isPersian
                ? 'اشتراک نامحدود فعال · مدیریت دستگاه‌ها'
                : 'Unlimited Plan · Manage devices')
            : ent.isAllowanceExhausted
                ? (c.isPersian
                    ? 'سهمیه رایگان تمام شد · ارتقا به نامحدود'
                    : 'Daily limit reached · Upgrade now')
                : ent.isTrial
                    ? (c.isPersian
                        ? 'تست رایگان (روز ${PersiaFormatters.localizeDigits('${ent.trialDay}', true)} از ${PersiaFormatters.localizeDigits('${ent.trialTotalDays}', true)})'
                        : 'Free Trial (Day ${ent.trialDay}/${ent.trialTotalDays})')
                    : (c.isPersian
                        ? 'سهمیه رایگان همیشگی · ارتقا به نامحدود'
                        : 'Free Forever · Upgrade plan');

        final dividerColor = isDark
            ? Colors.white.withValues(alpha: 0.06)
            : const Color(0xFFE7EFFA);

        return AmbientBackdrop(
          child: SafeArea(
            bottom: false,
            child: Column(
              children: [
                // PINNED HEADER + 2 QUICK CONTROL GLASS TILES
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          const PersiaLogo(size: 36),
                          const SizedBox(width: 10),
                          Text(
                            s.settingsTitle,
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: GestureDetector(
                              key: const Key('settings_lang_tile'),
                              onTap: c.toggleLanguage,
                              child: LiquidGlassCard(
                                borderRadius: 20,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 13,
                                  vertical: 11,
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(
                                          Icons.translate_rounded,
                                          size: 16,
                                          color: PersiaColors.skyAccent,
                                        ),
                                        const SizedBox(width: 7),
                                        Text(
                                          s.languageSetting,
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ],
                                    ),
                                    Text(
                                      c.isPersian ? 'فارسی' : 'English',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w800,
                                        color: isDark
                                            ? PersiaColors.lightSky
                                            : PersiaColors.primaryBlue,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: GestureDetector(
                              key: const Key('settings_theme_tile'),
                              onTap: c.toggleTheme,
                              child: LiquidGlassCard(
                                borderRadius: 20,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 13,
                                  vertical: 11,
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          c.isDark
                                              ? Icons.dark_mode_rounded
                                              : Icons.light_mode_rounded,
                                          size: 16,
                                          color: isDark
                                              ? PersiaColors.lightSky
                                              : PersiaColors.primaryBlue,
                                        ),
                                        const SizedBox(width: 7),
                                        Text(
                                          s.themeSetting,
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ],
                                    ),
                                    Text(
                                      c.isDark ? s.darkTheme : s.lightTheme,
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w800,
                                        color: isDark
                                            ? PersiaColors.lightSky
                                            : PersiaColors.primaryBlue,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // SCROLLABLE SETTINGS GROUPS
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 112),
                    children: [
                      // Account Shortcut Card
                      GestureDetector(
                        onTap: onOpenAccount,
                        child: LiquidGlassCard(
                          borderRadius: 24,
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            children: [
                              SquircleIconWell(
                                icon: Icons.person_outline_rounded,
                                tone: ent.isAllowanceExhausted
                                    ? SquircleTone.rose
                                    : SquircleTone.blue,
                                size: 40,
                                iconSize: 20,
                                radius: 13,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      c.session?.email ?? s.accountTitle,
                                      textDirection: TextDirection.ltr,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      accountSub,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: ent.isAllowanceExhausted
                                            ? PersiaColors.dangerRed
                                            : muted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Icon(
                                c.isPersian
                                    ? Icons.chevron_left_rounded
                                    : Icons.chevron_right_rounded,
                                size: 18,
                                color: muted,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // SECTION 1: CONNECTION & SECURITY
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Text(
                          s.connectionSecuritySection,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: muted,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      LiquidGlassCard(
                        borderRadius: 24,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        child: Column(
                          children: [
                            _SettingsRow(
                              icon: Icons.bolt_rounded,
                              tone: SquircleTone.blue,
                              title: s.autoReconnect,
                              subtitle: s.autoReconnectSub,
                              trailing: LiquidSwitch(
                                value: c.autoReconnect,
                                onChanged: c.setAutoReconnect,
                              ),
                            ),
                            Divider(height: 1, color: dividerColor),
                            _SettingsRow(
                              key: const Key('settings_killswitch_btn'),
                              icon: Icons.lock_rounded,
                              tone: SquircleTone.emerald,
                              title: s.killSwitch,
                              subtitle: s.killSwitchSub,
                              trailing: Icon(
                                c.isPersian
                                    ? Icons.chevron_left_rounded
                                    : Icons.chevron_right_rounded,
                                size: 18,
                                color: muted,
                              ),
                              onTap: () => showLiquidSheet(
                                context: context,
                                isPersian: c.isPersian,
                                builder: (_) =>
                                    KillSwitchGuideSheet(controller: c),
                              ),
                            ),
                            Divider(height: 1, color: dividerColor),
                            _SettingsRow(
                              key: const Key('settings_speed_test_btn'),
                              icon: Icons.speed_rounded,
                              tone: SquircleTone.blue,
                              title: s.speedTestTitle,
                              subtitle: s.speedTestSubtitle,
                              trailing: Icon(
                                c.isPersian
                                    ? Icons.chevron_left_rounded
                                    : Icons.chevron_right_rounded,
                                size: 18,
                                color: muted,
                              ),
                              onTap: onOpenSpeed ??
                                  () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            SpeedTestScreen(controller: c),
                                      ),
                                    );
                                  },
                            ),
                            Divider(height: 1, color: dividerColor),
                            _SettingsRow(
                              icon: Icons.verified_user_outlined,
                              tone: SquircleTone.emerald,
                              title: s.securityInfo,
                              subtitle: AppEnv.hasSpkiPins
                                  ? s.pinningActive
                                  : s.pinningOff,
                            ),
                            Divider(height: 1, color: dividerColor),
                            _SettingsRow(
                              icon: Icons.hub_outlined,
                              tone: SquircleTone.slate,
                              title: s.vpnCoreLabel,
                              subtitle: '${ver.coreEngine} ${ver.coreVersion}',
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // SECTION 2: NOTIFICATIONS & SUPPORT
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Text(
                          s.notificationsSupportSection,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: muted,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      LiquidGlassCard(
                        borderRadius: 24,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        child: Column(
                          children: [
                            _SettingsRow(
                              icon: Icons.notifications_off_outlined,
                              tone: SquircleTone.slate,
                              title: s.pauseNotifications,
                              subtitle: s.pauseNotificationsSub,
                              trailing: LiquidSwitch(
                                value: c.pauseNotifications,
                                onChanged: c.setPauseNotifications,
                              ),
                            ),
                            Divider(height: 1, color: dividerColor),
                            _SettingsRow(
                              key: const Key('settings_privacy_btn'),
                              icon: Icons.description_outlined,
                              tone: SquircleTone.blue,
                              title: s.privacyPolicyTitle,
                              subtitle: s.privacyPolicySub,
                              trailing: Icon(
                                c.isPersian
                                    ? Icons.chevron_left_rounded
                                    : Icons.chevron_right_rounded,
                                size: 18,
                                color: muted,
                              ),
                              onTap: () => showLiquidSheet(
                                context: context,
                                isPersian: c.isPersian,
                                builder: (_) => PrivacyLegalSheet(
                                  isPersian: c.isPersian,
                                  showNoLogsClaim:
                                      c.remoteConfig.showNoLogsClaim,
                                ),
                              ),
                            ),
                            Divider(height: 1, color: dividerColor),
                            _SettingsRow(
                              icon: Icons.send_rounded,
                              tone: SquircleTone.sky,
                              title: s.telegramSupport,
                              titleColor: const Color(0xFF1B92CE),
                              subtitle: s.telegramSupportSub,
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
                            Divider(height: 1, color: dividerColor),
                            _SettingsRow(
                              key: const Key('settings_about_licenses_tile'),
                              icon: Icons.gavel_rounded,
                              tone: SquircleTone.slate,
                              title: s.aboutLicensesTitle,
                              subtitle: s.aboutLicensesSubtitle,
                              trailing: Icon(
                                c.isPersian
                                    ? Icons.chevron_left_rounded
                                    : Icons.chevron_right_rounded,
                                size: 18,
                                color: muted,
                              ),
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        AboutLicensesScreen(controller: c),
                                  ),
                                );
                              },
                            ),
                            Divider(height: 1, color: dividerColor),
                            _SettingsRow(
                              icon: Icons.info_outline_rounded,
                              tone: SquircleTone.slate,
                              title: s.appVersionLabel,
                              trailing: Text(
                                'v${ver.versionName} (${ver.versionCode})',
                                textDirection: TextDirection.ltr,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: muted,
                                ),
                              ),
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

class _SettingsRow extends StatelessWidget {
  final IconData icon;
  final SquircleTone tone;
  final String title;
  final Color? titleColor;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  const _SettingsRow({
    super.key,
    required this.icon,
    required this.tone,
    required this.title,
    this.titleColor,
    this.subtitle,
    this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted = isDark ? PersiaColors.mutedDark : PersiaColors.mutedLight;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            SquircleIconWell(icon: icon, tone: tone, size: 32, iconSize: 16),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: titleColor,
                    ),
                  ),
                  if (subtitle != null && subtitle!.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      style: TextStyle(fontSize: 11, color: muted, height: 1.3),
                    ),
                  ],
                ],
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: 10),
              trailing!,
            ],
          ],
        ),
      ),
    );
  }
}
