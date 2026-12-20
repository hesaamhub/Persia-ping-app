import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/config/app_env.dart';
import '../../core/i18n/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../state/app_controller.dart';
import '../widgets/liquid_glass.dart';
import '../widgets/persia_logo.dart';

class _OpenSourceComponent {
  final String name;
  final String license;
  final String details;
  final String? url;

  const _OpenSourceComponent({
    required this.name,
    required this.license,
    required this.details,
    this.url,
  });
}

class AboutLicensesScreen extends StatelessWidget {
  final AppController controller;
  final Future<bool> Function(Uri uri)? urlOpener;

  const AboutLicensesScreen({
    super.key,
    required this.controller,
    this.urlOpener,
  });

  static const List<_OpenSourceComponent> _components = [
    _OpenSourceComponent(
      name: 'SagerNet / sing-box (libbox v1.11.15)',
      license: 'GNU GPL-3.0-or-later',
      details: 'Universal proxy & TUN core compiled via sagernet/gomobile.',
      url: AppEnv.singboxRepoUrl,
    ),
    _OpenSourceComponent(
      name: 'Vazirmatn Font',
      license: 'SIL OFL-1.1',
      details: 'Persian/Arabic UI typeface by Saber Rastikerdar.',
      url: 'https://github.com/rastikerdar/vazirmatn',
    ),
    _OpenSourceComponent(
      name: 'Plus Jakarta Sans Font',
      license: 'SIL OFL-1.1',
      details: 'Latin geometric sans-serif typeface by Tokotype.',
      url: 'https://github.com/tokotype/PlusJakartaSans',
    ),
    _OpenSourceComponent(
      name: 'Flutter SDK & Official Plugins',
      license: 'BSD-3-Clause',
      details:
          'flutter, http, shared_preferences, google_sign_in, url_launcher, app_links, flutter_secure_storage.',
      url: 'https://github.com/flutter/flutter',
    ),
    _OpenSourceComponent(
      name: 'Cupertino Icons',
      license: 'MIT',
      details: 'Icon assets bundled with Flutter.',
    ),
    _OpenSourceComponent(
      name: 'Square OkHttp (4.12.0)',
      license: 'Apache-2.0',
      details: 'Android TLS transport & certificate pinning client.',
      url: 'https://github.com/square/okhttp',
    ),
    _OpenSourceComponent(
      name: 'Kotlinx Coroutines Android (1.9.0)',
      license: 'Apache-2.0',
      details: 'Structured concurrency for Android VpnService.',
      url: 'https://github.com/Kotlin/kotlinx.coroutines',
    ),
  ];

  Future<void> _openExternalUrl(String rawUrl) async {
    final uri = Uri.tryParse(rawUrl);
    if (uri == null) return;
    if (urlOpener != null) {
      await urlOpener!(uri);
      return;
    }
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings(controller.isPersian);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted = isDark ? PersiaColors.mutedDark : PersiaColors.mutedLight;
    final ver = controller.appVersion;

    return Directionality(
      textDirection:
          controller.isPersian ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: AmbientBackdrop(
          child: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                  child: Row(
                    children: [
                      LiquidGlassOrb(
                        size: 40,
                        onTap: () => Navigator.of(context).maybePop(),
                        child: const Icon(Icons.arrow_back_rounded, size: 20),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          s.aboutLicensesTitle,
                          style: Theme.of(context)
                              .textTheme
                              .titleLarge
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
                    children: [
                      LiquidGlassCard(
                        borderRadius: 26,
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const PersiaLogo(size: 48),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        s.appName,
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleLarge
                                            ?.copyWith(
                                              fontWeight: FontWeight.w800,
                                            ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${s.appVersionLabel}: ${ver.versionName} (${ver.versionCode})',
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall
                                            ?.copyWith(color: muted),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            const Divider(height: 1),
                            const SizedBox(height: 12),
                            _KeyValueRow(
                              label: s.appLicenseLabel,
                              value: s.appLicenseValue,
                              valueWeight: FontWeight.w700,
                            ),
                            const SizedBox(height: 8),
                            _KeyValueRow(
                              label: s.vpnCoreLabel,
                              value: '${ver.coreEngine} ${ver.coreVersion}',
                              valueWeight: FontWeight.w600,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              s.trademarkNotice,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(color: muted, height: 1.45),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      LiquidGlassCard(
                        borderRadius: 24,
                        padding: EdgeInsets.zero,
                        child: Column(
                          children: [
                            Material(
                              type: MaterialType.transparency,
                              child: ListTile(
                              key: const Key('about_singbox_link'),
                              leading: const SquircleIconWell(
                                icon: Icons.hub_outlined,
                                tone: SquircleTone.blue,
                                size: 38,
                                iconSize: 19,
                                radius: 11,
                              ),
                              title: Text(
                                s.singboxCreditTitle,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13.5,
                                ),
                              ),
                              subtitle: Text(
                                '${s.singboxCreditSubtitle}\n${AppEnv.singboxRepoUrl}',
                                style: TextStyle(fontSize: 11.5, color: muted),
                              ),
                              isThreeLine: true,
                              trailing: const Icon(
                                Icons.open_in_new_rounded,
                                size: 18,
                              ),
                              onTap: () =>
                                  _openExternalUrl(AppEnv.singboxRepoUrl),
                              ),
                            ),
                            const Divider(height: 1),
                            Material(
                              type: MaterialType.transparency,
                              child: ListTile(
                              key: const Key('about_source_link'),
                              leading: const SquircleIconWell(
                                icon: Icons.code_rounded,
                                tone: SquircleTone.sky,
                                size: 38,
                                iconSize: 19,
                                radius: 11,
                              ),
                              title: Text(
                                s.sourceCodeTitle,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13.5,
                                ),
                              ),
                              subtitle: Text(
                                '${s.sourceCodeSubtitle}\n${AppEnv.sourceRepoUrl}',
                                style: TextStyle(fontSize: 11.5, color: muted),
                              ),
                              isThreeLine: true,
                              trailing: const Icon(
                                Icons.open_in_new_rounded,
                                size: 18,
                              ),
                              onTap: () =>
                                  _openExternalUrl(AppEnv.sourceRepoUrl),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Text(
                          s.openSourceComponentsTitle,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: muted,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      LiquidGlassCard(
                        borderRadius: 24,
                        padding: EdgeInsets.zero,
                        child: Column(
                          children: [
                            for (int i = 0; i < _components.length; i++) ...[
                              if (i > 0) const Divider(height: 1),
                              Material(
                                type: MaterialType.transparency,
                                child: ListTile(
                                title: Text(
                                  _components[i].name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13.5,
                                  ),
                                ),
                                subtitle: Text(
                                  '${_components[i].license} — ${_components[i].details}',
                                  style: TextStyle(fontSize: 11.5, color: muted),
                                ),
                                trailing: _components[i].url != null
                                    ? const Icon(
                                        Icons.open_in_new_rounded,
                                        size: 18,
                                      )
                                    : null,
                                onTap: _components[i].url != null
                                    ? () =>
                                        _openExternalUrl(_components[i].url!)
                                    : null,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          key: const Key('about_flutter_licenses_btn'),
                          onPressed: () {
                            showLicensePage(
                              context: context,
                              applicationName: s.appName,
                              applicationVersion:
                                  '${ver.versionName} (${ver.versionCode})',
                              applicationLegalese:
                                  'GNU GPL v3.0 (flutter_app/ client). ${s.trademarkNotice}',
                            );
                          },
                          icon: const Icon(Icons.description_outlined),
                          label: Text(s.viewAllPackageLicensesBtn),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Label/value pair for the license summary card. Long localized labels must
/// never overflow a narrow (390dp) card, so the label flexes and the value
/// keeps its intrinsic width.
class _KeyValueRow extends StatelessWidget {
  final String label;
  final String value;
  final FontWeight valueWeight;

  const _KeyValueRow({
    required this.label,
    required this.value,
    this.valueWeight = FontWeight.w600,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(label, style: textTheme.bodyMedium),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: textTheme.bodyMedium?.copyWith(fontWeight: valueWeight),
          ),
        ),
      ],
    );
  }
}
