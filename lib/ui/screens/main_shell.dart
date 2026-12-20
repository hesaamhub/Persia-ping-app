import 'dart:ui';
import 'package:flutter/material.dart';
import '../../core/i18n/app_strings.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models.dart';
import '../../state/app_controller.dart';
import '../widgets/persia_logo.dart';
import 'account_screen.dart';
import 'home_screen.dart';
import 'locations_screen.dart';
import 'settings_screen.dart';
import 'speed_test_screen.dart';

/// Main authenticated shell with the preview's split floating Liquid Glass bottom bar:
/// - Physical LTR geometry:
///   Left glass capsule (3 tabs with sliding glass pill indicator):
///     [ Settings | Home (center) | Locations ]
///   Far-right detached circular glass orb: PersiaLogo mark -> Account & Subscription
class MainShell extends StatefulWidget {
  final AppController controller;
  const MainShell({super.key, required this.controller});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  // 0 = Settings, 1 = Home (default), 2 = Locations, 3 = Account
  int _index = 1;

  void _openSpeedTest() {
    Navigator.of(context).push(
      GlassPageRoute(
        builder: (_) => SpeedTestScreen(controller: widget.controller),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    return AnimatedBuilder(
      animation: c,
      builder: (context, _) {
        final s = AppStrings(c.isPersian);
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final isConnected = c.vpnPhase == VpnConnectionPhase.connected;
        final isHomeConnectedActive = _index == 1 && isConnected;
        final slideDuration =
            PersiaMotion.duration(context, PersiaMotion.standard);

        final capsuleActiveBg = isDark
            ? (isHomeConnectedActive
                ? PersiaColors.mintSuccess.withValues(alpha: 0.18)
                : PersiaColors.vibrantBlue.withValues(alpha: 0.20))
            : (isHomeConnectedActive
                ? const Color(0xFFE6FAF2)
                : const Color(0xFFEBF4FF));

        final pillAlignment = switch (_index) {
          0 => Alignment.centerLeft,
          2 => Alignment.centerRight,
          _ => Alignment.center,
        };

        final pages = [
          SettingsScreen(
            controller: c,
            onOpenAccount: () => setState(() => _index = 3),
            onOpenSpeed: _openSpeedTest,
          ),
          HomeScreen(
            controller: c,
            onOpenLocations: () => setState(() => _index = 2),
            onOpenAccount: () => setState(() => _index = 3),
            onOpenSpeed: _openSpeedTest,
          ),
          LocationsScreen(
            controller: c,
            onServerSelected: () => setState(() => _index = 1),
            onOpenAccount: () => setState(() => _index = 3),
          ),
          AccountScreen(controller: c),
        ];

        return Scaffold(
          extendBody: true,
          body: Stack(
            children: [
              IndexedStack(index: _index, children: pages),
              // Split Floating Liquid Glass Bottom Navigation Bar
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                    child: Directionality(
                      textDirection: TextDirection.ltr,
                      child: Row(
                        children: [
                          // Main 3-Tab Frosted Glass Capsule (Home is DEAD CENTER)
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(999),
                              child: BackdropFilter(
                                filter:
                                    ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                                child: Container(
                                  height: 60,
                                  padding: const EdgeInsets.all(5),
                                  decoration: BoxDecoration(
                                    color: isDark
                                        ? const Color(0xFF171C26)
                                            .withValues(alpha: 0.90)
                                        : Colors.white.withValues(alpha: 0.90),
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(
                                      color: isDark
                                          ? Colors.white.withValues(alpha: 0.10)
                                          : Colors.white,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: (isDark
                                                ? Colors.black
                                                : const Color(0xFF0F1C38))
                                            .withValues(
                                          alpha: isDark ? 0.50 : 0.10,
                                        ),
                                        blurRadius: 28,
                                        offset: const Offset(0, 12),
                                      ),
                                    ],
                                  ),
                                  child: Stack(
                                    children: [
                                      // Sliding Active Liquid Glass Pill
                                      Positioned.fill(
                                        child: AnimatedOpacity(
                                          duration: PersiaMotion.duration(
                                            context,
                                            PersiaMotion.fast,
                                          ),
                                          opacity: _index < 3 ? 1.0 : 0.0,
                                          child: AnimatedAlign(
                                            duration: slideDuration,
                                            curve: PersiaMotion.snappy,
                                            alignment: pillAlignment,
                                            child: FractionallySizedBox(
                                              widthFactor: 1 / 3,
                                              heightFactor: 1.0,
                                              child: AnimatedContainer(
                                                duration: slideDuration,
                                                curve: PersiaMotion.smooth,
                                                decoration: BoxDecoration(
                                                  color: capsuleActiveBg,
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                    999,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                      Row(
                                        children: [
                                          _NavCapsuleTab(
                                            key: const Key('nav_tab_settings'),
                                            icon: Icons.tune_rounded,
                                            label: s.navSettings,
                                            active: _index == 0,
                                            emeraldActive: false,
                                            onTap: () =>
                                                setState(() => _index = 0),
                                          ),
                                          _NavCapsuleTab(
                                            key: const Key('nav_tab_home'),
                                            icon: isConnected
                                                ? Icons.verified_user_rounded
                                                : Icons.shield_outlined,
                                            label: s.navHome,
                                            active: _index == 1,
                                            emeraldActive: isConnected,
                                            onTap: () =>
                                                setState(() => _index = 1),
                                          ),
                                          _NavCapsuleTab(
                                            key: const Key('nav_tab_locations'),
                                            icon: Icons.public_rounded,
                                            label: s.navLocations,
                                            active: _index == 2,
                                            emeraldActive: false,
                                            onTap: () =>
                                                setState(() => _index = 2),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          // Detached Far-Right Circular Frosted Glass Orb -> Account
                          Semantics(
                            button: true,
                            label: s.accountTitle,
                            child: TactilePress(
                              pressedScale: 0.93,
                              child: GestureDetector(
                                key: const Key('nav_tab_account'),
                                onTap: () => setState(() => _index = 3),
                                child: ClipOval(
                                  child: BackdropFilter(
                                    filter: ImageFilter.blur(
                                      sigmaX: 24,
                                      sigmaY: 24,
                                    ),
                                    child: AnimatedContainer(
                                      duration: PersiaMotion.duration(
                                        context,
                                        PersiaMotion.fast,
                                      ),
                                      curve: PersiaMotion.smooth,
                                      width: 60,
                                      height: 60,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: _index == 3
                                            ? (isDark
                                                ? const Color(0xFF1D2535)
                                                : Colors.white)
                                            : (isDark
                                                ? const Color(0xFF171C26)
                                                    .withValues(alpha: 0.90)
                                                : Colors.white
                                                    .withValues(alpha: 0.90)),
                                        border: Border.all(
                                          width: _index == 3 ? 2.0 : 1.0,
                                          color: _index == 3
                                              ? (isDark
                                                  ? PersiaColors.skyAccent
                                                  : PersiaColors.primaryBlue)
                                              : (isDark
                                                  ? Colors.white
                                                      .withValues(alpha: 0.10)
                                                  : Colors.white),
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: (_index == 3
                                                    ? PersiaColors.primaryBlue
                                                    : Colors.black)
                                                .withValues(
                                              alpha: _index == 3
                                                  ? 0.28
                                                  : (isDark ? 0.50 : 0.10),
                                            ),
                                            blurRadius: 24,
                                            offset: const Offset(0, 10),
                                          ),
                                        ],
                                      ),
                                      child: const PersiaLogo(
                                        size: 30,
                                        variant: PersiaLogoVariant.mark,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _NavCapsuleTab extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final bool emeraldActive;
  final VoidCallback onTap;

  const _NavCapsuleTab({
    super.key,
    required this.icon,
    required this.label,
    required this.active,
    required this.emeraldActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final activeFg = isDark
        ? (emeraldActive ? PersiaColors.emeraldBright : PersiaColors.lightSky)
        : (emeraldActive ? PersiaColors.emeraldDeep : PersiaColors.primaryBlue);
    final idleFg = isDark ? const Color(0xFF7F8A9E) : const Color(0xFF8B97AB);
    final dur = PersiaMotion.duration(context, PersiaMotion.fast);

    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox.expand(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedScale(
                scale: active ? 1.07 : 1.0,
                duration: dur,
                curve: PersiaMotion.smooth,
                child: Icon(
                  icon,
                  size: 20,
                  color: active ? activeFg : idleFg,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 9.5,
                  height: 1.0,
                  fontWeight: FontWeight.w800,
                  color: active ? activeFg : idleFg,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
