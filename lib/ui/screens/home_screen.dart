import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import '../../core/i18n/app_strings.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models.dart';
import '../../state/app_controller.dart';
import '../widgets/app_sheets.dart';
import '../widgets/liquid_glass.dart';
import '../widgets/world_map_canvas.dart';

enum _DrawerSortMode { popular, ping, alpha }

class HomeScreen extends StatefulWidget {
  final AppController controller;
  final VoidCallback onOpenLocations;
  final VoidCallback onOpenAccount;
  final VoidCallback? onOpenSpeed;

  const HomeScreen({
    super.key,
    required this.controller,
    required this.onOpenLocations,
    required this.onOpenAccount,
    this.onOpenSpeed,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _drawerExpanded = false;
  bool _pillExpanded = false;
  _DrawerSortMode _sortMode = _DrawerSortMode.popular;
  int _handshakeStep = 0;
  Timer? _clockTimer;
  Timer? _handshakeTimer;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onControllerChanged);
    _syncTimers();
  }

  @override
  void didUpdateWidget(covariant HomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onControllerChanged);
      widget.controller.addListener(_onControllerChanged);
      _syncTimers();
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerChanged);
    _clockTimer?.cancel();
    _handshakeTimer?.cancel();
    super.dispose();
  }

  void _onControllerChanged() {
    _syncTimers();
  }

  void _syncTimers() {
    final phase = widget.controller.vpnPhase;
    if (phase == VpnConnectionPhase.connected) {
      _handshakeTimer?.cancel();
      _handshakeTimer = null;
      _handshakeStep = 2;
      _clockTimer ??= Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() {});
      });
    } else if (phase == VpnConnectionPhase.connecting) {
      _clockTimer?.cancel();
      _clockTimer = null;
      if (_handshakeTimer == null) {
        _handshakeStep = 0;
        _handshakeTimer = Timer.periodic(const Duration(milliseconds: 550), (t) {
          if (!mounted ||
              widget.controller.vpnPhase != VpnConnectionPhase.connecting) {
            t.cancel();
            _handshakeTimer = null;
            return;
          }
          if (_handshakeStep < 2) {
            setState(() => _handshakeStep++);
          }
        });
      }
    } else {
      _clockTimer?.cancel();
      _clockTimer = null;
      _handshakeTimer?.cancel();
      _handshakeTimer = null;
      _handshakeStep = 0;
    }
  }

  String _formatElapsed(DateTime? since) {
    if (since == null) return '00:00:00';
    final d = DateTime.now().difference(since);
    final safe = d.isNegative ? Duration.zero : d;
    final h = safe.inHours.toString().padLeft(2, '0');
    final m = (safe.inMinutes % 60).toString().padLeft(2, '0');
    final sec = (safe.inSeconds % 60).toString().padLeft(2, '0');
    return '$h:$m:$sec';
  }

  List<VpnServerNode> _sortedServers(List<VpnServerNode> input, bool isFa) {
    final list = List<VpnServerNode>.from(input);
    if (_sortMode == _DrawerSortMode.ping) {
      list.sort((a, b) {
        final la = a.latencyMs > 0 ? a.latencyMs : 99999;
        final lb = b.latencyMs > 0 ? b.latencyMs : 99999;
        return la.compareTo(lb);
      });
    } else if (_sortMode == _DrawerSortMode.alpha) {
      list.sort(
        (a, b) => a.localizedCountry(isFa).compareTo(b.localizedCountry(isFa)),
      );
    }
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
        final isConnected = c.vpnPhase == VpnConnectionPhase.connected;
        final isConnecting = c.vpnPhase == VpnConnectionPhase.connecting ||
            c.vpnPhase == VpnConnectionPhase.verifying;
        final isDegraded = c.vpnPhase == VpnConnectionPhase.degraded;
        final isExhausted = ent.isAllowanceExhausted && !isConnected;
        final activeServer = c.selectedServer ?? c.fastestAvailableServer;
        final recent = c.recentServers;

        final broadcastText = c.isPersian
            ? c.remoteConfig.broadcastBannerFa.trim()
            : c.remoteConfig.broadcastBannerEn.trim();

        final handshakeHeadline = switch (_handshakeStep) {
          0 => s.handshakeStep1Title,
          1 => s.handshakeStep2Title,
          _ => s.handshakeStep3Title,
        };

        final cardHeadline = isConnected && activeServer != null
            ? '${activeServer.localizedCity(c.isPersian)}, ${activeServer.localizedCountry(c.isPersian)}'
            : isDegraded
                ? (c.isPersian ? 'ترافیک عبور نمی‌کند' : 'Traffic is not flowing')
                : isConnecting
                    ? handshakeHeadline
                    : isExhausted
                        ? s.limitReachedTitle
                        : s.statusUnprotected;

        final cardSubtitle = isConnected && activeServer != null
            ? (activeServer.latencyMs > 0
                ? '${s.encryptedTunnelActive} · ${activeServer.latencyMs} ms'
                : '${s.encryptedTunnelActive} · ${activeServer.protocolLabel}')
            : isDegraded
                ? (c.errorMessage ??
                    (c.isPersian
                        ? 'سرور دیگری انتخاب کنید یا دوباره تلاش کنید.'
                        : 'Pick another server or try again.'))
                : isConnecting
                    ? s.statusConnecting
                    : isExhausted
                    ? s.limitReachedSub
                    : activeServer != null
                        ? (c.autoMode
                            ? s.readyForQuickConnect
                            : '${activeServer.localizedCountry(c.isPersian)} · ${activeServer.localizedLabel(c.isPersian)}')
                        : s.noServersAvailable;

        final ctaLabel = isExhausted
            ? s.choosePlanCta
            : (!ent.canConnect && ent.trialEligible)
                ? s.claimTrial
                : isConnected
                    ? s.disconnect
                    : isDegraded
                        ? (c.isPersian ? 'تلاش دوباره' : 'Retry')
                        : isConnecting
                        ? s.cancelConnect
                        : s.quickConnect;

        return Stack(
          fit: StackFit.expand,
          children: [
            // 1. FULL-BLEED ANIMATED VECTOR WORLD MAP
            WorldMapCanvas(
              phase: c.vpnPhase,
              activeServer: activeServer,
              servers: c.servers,
              anchorYRatio: _drawerExpanded ? 0.19 : 0.29,
            ),

            // 2. STATE-DRIVEN ATMOSPHERIC TOP SCRIM (smoothly morphs rose -> slate -> emerald)
            IgnorePointer(
              child: AnimatedContainer(
                duration: PersiaMotion.duration(context, PersiaMotion.gentle),
                curve: PersiaMotion.smooth,
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(0, -1.0),
                    radius: 1.15,
                    colors: isConnected
                        ? [
                            PersiaColors.vibrantBlue.withValues(alpha: 0.34),
                            PersiaColors.mintSuccess.withValues(alpha: 0.15),
                            Colors.transparent,
                          ]
                        : isConnecting
                            ? [
                                const Color(0xFF94A3B8).withValues(alpha: 0.28),
                                const Color(0xFF334155).withValues(alpha: 0.14),
                                Colors.transparent,
                              ]
                            : [
                                const Color(0xFFE84162).withValues(alpha: 0.36),
                                const Color(0xFF9E2042).withValues(alpha: 0.15),
                                Colors.transparent,
                              ],
                  ),
                ),
              ),
            ),

            // 3. BOTTOM MIST SO FLOATING CARDS & BOTTOM NAV POP CLEANLY
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: 360,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: isDark
                          ? [
                              Colors.transparent,
                              const Color(0xFF0E1117).withValues(alpha: 0.48),
                              const Color(0xFF0E1117).withValues(alpha: 0.88),
                            ]
                          : [
                              Colors.transparent,
                              const Color(0xFF101828).withValues(alpha: 0.32),
                              const Color(0xFFECF4FF).withValues(alpha: 0.88),
                            ],
                    ),
                  ),
                ),
              ),
            ),

            // 4. FOREGROUND FLOATING LIQUID GLASS LAYERS
            SafeArea(
              bottom: false,
              child: Column(
                children: [
                  // TOP ROW: Gift Orb + Expandable Status Pill + Spotlight Search Orb
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        LiquidGlassOrb(
                          key: const Key('home_trial_gift_btn'),
                          size: 38,
                          darkMapSurface: true,
                          semanticLabel: s.trialSplashTitle,
                          onTap: () => showLiquidSheet(
                            context: context,
                            isPersian: c.isPersian,
                            builder: (_) => TrialSplashSheet(
                              controller: c,
                              onOpenAccount: widget.onOpenAccount,
                            ),
                          ),
                          child: const Icon(
                            Icons.card_giftcard_rounded,
                            size: 18,
                            color: Color(0xFFBAE6FD),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Center(
                            child: _ExpandableStatusPill(
                              key: const Key('home_status_pill'),
                              phase: c.vpnPhase,
                              isExhausted: isExhausted,
                              expanded: _pillExpanded,
                              isPersian: c.isPersian,
                              s: s,
                              activeServer: activeServer,
                              elapsedText: _formatElapsed(c.connectedSince),
                              coreVersion: c.lastConnectedCoreVersion ??
                                  c.appVersion.coreVersion,
                              onToggle: () => setState(
                                () => _pillExpanded = !_pillExpanded,
                              ),
                              onOpenSpeed: widget.onOpenSpeed,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        LiquidGlassOrb(
                          key: const Key('home_spotlight_btn'),
                          size: 38,
                          darkMapSurface: true,
                          semanticLabel: s.searchLocations,
                          onTap: () => showLiquidSheet(
                            context: context,
                            isPersian: c.isPersian,
                            builder: (_) => SpotlightSearchSheet(
                              controller: c,
                              onSelect: (node, isAuto) {
                                if (isExhausted) {
                                  widget.onOpenAccount();
                                  return;
                                }
                                c.selectServer(node, isAuto: isAuto);
                              },
                            ),
                          ),
                          child: const Icon(
                            Icons.search_rounded,
                            size: 18,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Optional Remote Broadcast Banner
                  if (c.remoteConfig.broadcastBannerEnabled &&
                      broadcastText.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                      child: LiquidGlassCard(
                        borderRadius: 18,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.campaign_rounded,
                              size: 18,
                              color: PersiaColors.primaryBlue,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                broadcastText,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                  const Spacer(),

                  // LOWER FLOATING LIQUID GLASS STACK (clears floating bottom nav)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 94),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Real Error Banner (MUST preserve Key('vpn_error_banner')!)
                        if (c.errorMessage != null) ...[
                          LiquidGlassCard(
                            key: const Key('vpn_error_banner'),
                            danger: true,
                            borderRadius: 20,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 11,
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.error_outline_rounded,
                                  color: PersiaColors.dangerRed,
                                  size: 19,
                                ),
                                const SizedBox(width: 10),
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
                                IconButton(
                                  onPressed: c.clearMessages,
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(),
                                  icon: const Icon(
                                    Icons.close_rounded,
                                    size: 17,
                                    color: PersiaColors.dangerRed,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
                        ],

                        if (c.infoMessage != null) ...[
                          LiquidGlassCard(
                            borderRadius: 20,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            overrideBorder:
                                PersiaColors.mintSuccess.withValues(alpha: 0.5),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.check_circle_outline_rounded,
                                  color: PersiaColors.mintSuccess,
                                  size: 18,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    c.infoMessage!,
                                    style: const TextStyle(
                                      color: PersiaColors.mintSuccess,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
                        ],

                        // 1. FREE DAILY ALLOWANCE GLASS CARD (Hidden when Paid or Drawer Expanded)
                        if (!ent.isPaid && !_drawerExpanded) ...[
                          GestureDetector(
                            key: const Key('daily_allowance_card'),
                            onTap: isExhausted
                                ? widget.onOpenAccount
                                : () => showLiquidSheet(
                                      context: context,
                                      isPersian: c.isPersian,
                                      builder: (_) => TrialSplashSheet(
                                        controller: c,
                                        onOpenAccount: widget.onOpenAccount,
                                      ),
                                    ),
                            child: LiquidGlassCard(
                              danger: isExhausted,
                              borderRadius: 24,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                              child: Column(
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Row(
                                          children: [
                                            Flexible(
                                              child: Text(
                                                s.dailyAllowance,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontSize: 12.5,
                                                  fontWeight: FontWeight.w800,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            Text(
                                              isExhausted
                                                  ? '· ${s.exhaustedBadge}'
                                                  : ent.isTrial
                                                      ? (c.isPersian
                                                          ? '· روز ${PersiaFormatters.localizeDigits('${ent.trialDay}', true)} از ${PersiaFormatters.localizeDigits('${ent.trialTotalDays}', true)}'
                                                          : '· Day ${ent.trialDay}/${ent.trialTotalDays}')
                                                      : '· ${s.freeForeverBadge}',
                                              style: TextStyle(
                                                fontSize: 10.5,
                                                fontWeight: FontWeight.w800,
                                                color: isExhausted
                                                    ? PersiaColors.dangerRed
                                                    : (isDark
                                                        ? PersiaColors.lightSky
                                                        : PersiaColors
                                                            .primaryBlue),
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
                                  const SizedBox(height: 9),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(99),
                                    child: Container(
                                      height: 6,
                                      width: double.infinity,
                                      color: isExhausted
                                          ? PersiaColors.dangerRed
                                              .withValues(alpha: 0.22)
                                          : (isDark
                                              ? Colors.white
                                                  .withValues(alpha: 0.12)
                                              : const Color(0xFFDCE6F5)),
                                      child: FractionallySizedBox(
                                        alignment:
                                            AlignmentDirectional.centerStart,
                                        widthFactor: ent.usageRatio
                                            .clamp(0.04, 1.0),
                                        child: Container(
                                          decoration: BoxDecoration(
                                            gradient: LinearGradient(
                                              colors: isExhausted
                                                  ? const [
                                                      PersiaColors.dangerRed,
                                                      Color(0xFFFF6B86),
                                                    ]
                                                  : ent.isLowRemaining
                                                      ? const [
                                                          Color(0xFFFBBF24),
                                                          Color(0xFFF97316),
                                                        ]
                                                      : const [
                                                          PersiaColors
                                                              .primaryBlue,
                                                          PersiaColors
                                                              .skyAccent,
                                                          PersiaColors
                                                              .emeraldBright,
                                                        ],
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 7),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          c.isPersian
                                              ? '${PersiaFormatters.formatDataCompact(ent.dailyUsedMb)} از ${PersiaFormatters.formatDataCompact(ent.dailyLimitMb)} مصرف امروز'
                                              : '${PersiaFormatters.formatDataCompact(ent.dailyUsedMb)} of ${PersiaFormatters.formatDataCompact(ent.dailyLimitMb)} used',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w600,
                                            color: isExhausted
                                                ? PersiaColors.dangerRed
                                                : muted,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Flexible(
                                        child: Text(
                                          ent.localizedPlanName(c.isPersian),
                                          maxLines: 1,
                                          textAlign: TextAlign.end,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w600,
                                            color: muted,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                        ],

                        // 2. FLOATING MAIN CONNECTION LIQUID GLASS CARD
                        LiquidGlassCard(
                          borderRadius: 28,
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    width: 44,
                                    height: 44,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(15),
                                      color: (isConnected
                                              ? PersiaColors.mintSuccess
                                              : isConnecting
                                                  ? PersiaColors.skyAccent
                                                  : PersiaColors.dangerRed)
                                          .withValues(alpha: 0.16),
                                      border: Border.all(
                                        color: (isConnected
                                                ? PersiaColors.mintSuccess
                                                : isConnecting
                                                    ? PersiaColors.skyAccent
                                                    : PersiaColors.dangerRed)
                                            .withValues(alpha: 0.42),
                                      ),
                                    ),
                                    child: Icon(
                                      isConnected
                                          ? Icons.verified_user_rounded
                                          : isConnecting
                                              ? Icons.shield_outlined
                                              : isExhausted
                                                  ? Icons.gpp_maybe_rounded
                                                  : Icons.gpp_bad_outlined,
                                      size: 22,
                                      color: isConnected
                                          ? PersiaColors.mintSuccess
                                          : isConnecting
                                              ? PersiaColors.skyAccent
                                              : PersiaColors.dangerRed,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          cardHeadline,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 15.5,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          cardSubtitle,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            color: muted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  InkWell(
                                    key: const Key('home_drawer_expand_btn'),
                                    borderRadius: BorderRadius.circular(12),
                                    onTap: () => setState(
                                      () => _drawerExpanded = !_drawerExpanded,
                                    ),
                                    child: Container(
                                      width: 34,
                                      height: 34,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(12),
                                        color: isDark
                                            ? Colors.white
                                                .withValues(alpha: 0.08)
                                            : const Color(0xFFEEF4FC),
                                      ),
                                      child: Icon(
                                        _drawerExpanded
                                            ? Icons.close_fullscreen_rounded
                                            : Icons.open_in_full_rounded,
                                        size: 16,
                                      ),
                                    ),
                                  ),
                                ],
                              ),

                              // 3-Stage Handshake Progress Bar while Connecting
                              if (isConnecting) ...[
                                const SizedBox(height: 12),
                                Row(
                                  key: const Key('home_handshake_stages'),
                                  children: [
                                    for (int i = 0; i < 3; i++) ...[
                                      if (i > 0) const SizedBox(width: 6),
                                      Expanded(
                                        child: ClipRRect(
                                          borderRadius:
                                              BorderRadius.circular(99),
                                          child: Container(
                                            height: 5,
                                            color: isDark
                                                ? Colors.white
                                                    .withValues(alpha: 0.12)
                                                : const Color(0xFFDCE8F8),
                                            child: AnimatedFractionallySizedBox(
                                              duration: const Duration(
                                                milliseconds: 300,
                                              ),
                                              alignment: AlignmentDirectional
                                                  .centerStart,
                                              widthFactor:
                                                  i <= _handshakeStep
                                                      ? 1.0
                                                      : 0.0,
                                              child: Container(
                                                color: i == 2
                                                    ? PersiaColors.mintSuccess
                                                    : PersiaColors.skyAccent,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ],

                              const SizedBox(height: 14),

                              // Primary Action Pill CTA
                              PrimaryPillButton(
                                key: const Key('home_primary_cta'),
                                label: ctaLabel,
                                danger: isExhausted,
                                // "Cancel" must look and behave like a live action
                                // while connecting/verifying, not like a dead button.
                                secondary: isConnected || isConnecting,
                                loading: c.busy && !isConnecting,
                                height: 48,
                                onPressed: () {
                                  if (isExhausted) {
                                    widget.onOpenAccount();
                                  } else if (!ent.canConnect &&
                                      ent.trialEligible) {
                                    c.claimTrial();
                                  } else {
                                    c.toggleVpnConnection();
                                  }
                                },
                              ),

                              // Expandable Inline Quick Server Drawer
                              if (_drawerExpanded) ...[
                                const SizedBox(height: 14),
                                Divider(
                                  height: 1,
                                  color: isDark
                                      ? Colors.white.withValues(alpha: 0.10)
                                      : const Color(0xFFE2EAF5),
                                ),
                                const SizedBox(height: 10),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      s.quickServerPicker,
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                        color: muted,
                                      ),
                                    ),
                                    Row(
                                      children: [
                                        PopupMenuButton<_DrawerSortMode>(
                                          initialValue: _sortMode,
                                          onSelected: (m) =>
                                              setState(() => _sortMode = m),
                                          itemBuilder: (_) => [
                                            PopupMenuItem(
                                              value: _DrawerSortMode.popular,
                                              child: Text(s.sortPopular),
                                            ),
                                            PopupMenuItem(
                                              value: _DrawerSortMode.ping,
                                              child: Text(s.sortPing),
                                            ),
                                            PopupMenuItem(
                                              value: _DrawerSortMode.alpha,
                                              child: Text(s.sortAlpha),
                                            ),
                                          ],
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 5,
                                            ),
                                            decoration: BoxDecoration(
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                              color: isDark
                                                  ? Colors.white
                                                      .withValues(alpha: 0.08)
                                                  : const Color(0xFFF2F6FD),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                const Icon(
                                                  Icons.swap_vert_rounded,
                                                  size: 14,
                                                  color: PersiaColors.skyAccent,
                                                ),
                                                const SizedBox(width: 4),
                                                Text(
                                                  _sortMode ==
                                                          _DrawerSortMode.ping
                                                      ? s.sortPing
                                                      : _sortMode ==
                                                              _DrawerSortMode
                                                                  .alpha
                                                          ? s.sortAlpha
                                                          : s.sortPopular,
                                                  style: const TextStyle(
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        TextButton(
                                          onPressed: widget.onOpenLocations,
                                          style: TextButton.styleFrom(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                            ),
                                            minimumSize: const Size(0, 28),
                                          ),
                                          child: Text(
                                            s.navLocations,
                                            style: const TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                if (c.servers.isEmpty)
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 14,
                                    ),
                                    child: Text(
                                      s.noServersAvailable,
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: muted,
                                      ),
                                    ),
                                  )
                                else
                                  ConstrainedBox(
                                    key: const Key('home_expanded_drawer'),
                                    constraints:
                                        const BoxConstraints(maxHeight: 195),
                                    child: ListView.separated(
                                      shrinkWrap: true,
                                      itemCount: c.servers.length,
                                      separatorBuilder: (_, __) =>
                                          const SizedBox(height: 6),
                                      itemBuilder: (context, idx) {
                                        final list = _sortedServers(
                                          c.servers,
                                          c.isPersian,
                                        );
                                        final node = list[idx];
                                        final sel = !c.autoMode &&
                                            activeServer?.id == node.id;
                                        return InkWell(
                                          borderRadius:
                                              BorderRadius.circular(16),
                                          onTap: () {
                                            if (isExhausted) {
                                              widget.onOpenAccount();
                                              return;
                                            }
                                            c.selectServer(node, isAuto: false);
                                            setState(
                                              () => _drawerExpanded = false,
                                            );
                                          },
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 8,
                                            ),
                                            decoration: BoxDecoration(
                                              borderRadius:
                                                  BorderRadius.circular(16),
                                              color: sel
                                                  ? PersiaColors.primaryBlue
                                                      .withValues(alpha: 0.14)
                                                  : (isDark
                                                      ? Colors.white.withValues(
                                                          alpha: 0.04,
                                                        )
                                                      : const Color(
                                                          0xFFF5F8FE,
                                                        )),
                                              border: Border.all(
                                                color: sel
                                                    ? PersiaColors.skyAccent
                                                        .withValues(alpha: 0.55)
                                                    : Colors.transparent,
                                              ),
                                            ),
                                            child: Row(
                                              children: [
                                                ServerBadgeIcon(
                                                  node: node,
                                                  circle: true,
                                                  size: 28,
                                                ),
                                                const SizedBox(width: 10),
                                                Expanded(
                                                  child: Text(
                                                    '${node.localizedCountry(c.isPersian)} · ${node.localizedLabel(c.isPersian)}',
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: const TextStyle(
                                                      fontSize: 12.5,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                    ),
                                                  ),
                                                ),
                                                if (node.latencyMs > 0)
                                                  Text(
                                                    '${node.latencyMs} ms',
                                                    textDirection:
                                                        TextDirection.ltr,
                                                    style: TextStyle(
                                                      fontSize: 11,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color: node.latencyMs <=
                                                              45
                                                          ? PersiaColors
                                                              .mintSuccess
                                                          : PersiaColors
                                                              .primaryBlue,
                                                    ),
                                                  ),
                                              ],
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                              ],
                            ],
                          ),
                        ),

                        // 3. HORIZONTAL RECENT CONNECTIONS STRIP
                        if (!_drawerExpanded && recent.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          SizedBox(
                            key: const Key('recent_connections_strip'),
                            height: 52,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: recent.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(width: 8),
                              itemBuilder: (context, idx) {
                                final node = recent[idx];
                                final sel =
                                    !c.autoMode && activeServer?.id == node.id;
                                return GestureDetector(
                                  onTap: () {
                                    if (isExhausted) {
                                      widget.onOpenAccount();
                                      return;
                                    }
                                    c.selectServer(node, isAuto: false);
                                  },
                                  child: LiquidGlassCard(
                                    borderRadius: 20,
                                    highlighted: sel,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 6,
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        ServerBadgeIcon(
                                          node: node,
                                          circle: true,
                                          size: 26,
                                        ),
                                        const SizedBox(width: 8),
                                        Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              node.localizedCountry(
                                                c.isPersian,
                                              ),
                                              style: const TextStyle(
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.w800,
                                                height: 1.1,
                                              ),
                                            ),
                                            Text(
                                              node.localizedCity(c.isPersian),
                                              style: TextStyle(
                                                fontSize: 10,
                                                color: muted,
                                                height: 1.15,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ExpandableStatusPill extends StatelessWidget {
  final VpnConnectionPhase phase;
  final bool isExhausted;
  final bool expanded;
  final bool isPersian;
  final AppStrings s;
  final VpnServerNode? activeServer;
  final String elapsedText;
  final String coreVersion;
  final VoidCallback onToggle;
  final VoidCallback? onOpenSpeed;

  const _ExpandableStatusPill({
    super.key,
    required this.phase,
    required this.isExhausted,
    required this.expanded,
    required this.isPersian,
    required this.s,
    required this.activeServer,
    required this.elapsedText,
    required this.coreVersion,
    required this.onToggle,
    this.onOpenSpeed,
  });

  @override
  Widget build(BuildContext context) {
    final isConnected = phase == VpnConnectionPhase.connected;
    // "verifying" is still in-flight; "degraded" means the tunnel exists but
    // carries nothing, so it must read as not-protected.
    final isBusy = phase == VpnConnectionPhase.connecting ||
        phase == VpnConnectionPhase.verifying;
    final isDegraded = phase == VpnConnectionPhase.degraded;

    final dotColor = isConnected
        ? PersiaColors.emeraldBright
        : isDegraded
            ? PersiaColors.dangerSoft
            : isBusy
                ? PersiaColors.lightSky
                : PersiaColors.dangerSoft;

    final pillLabel = isExhausted
        ? s.exhaustedBadge
        : isConnected
            ? s.pillOn
            : phase == VpnConnectionPhase.verifying
                ? s.pillVerifying
                : isDegraded
                    ? s.pillDegraded
                    : isBusy
                        ? s.pillConnecting
                        : s.pillOff;

    return GestureDetector(
      onTap: onToggle,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(expanded ? 22 : 999),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            constraints: BoxConstraints(maxWidth: expanded ? 260 : 210),
            padding: EdgeInsets.symmetric(
              horizontal: 14,
              vertical: expanded ? 11 : 9,
            ),
            decoration: BoxDecoration(
              color: const Color(0xFF101622).withValues(alpha: 0.80),
              borderRadius: BorderRadius.circular(expanded ? 22 : 999),
              border: Border.all(
                color: isConnected
                    ? PersiaColors.emeraldBright.withValues(alpha: 0.45)
                    : Colors.white.withValues(alpha: 0.16),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.42),
                  blurRadius: 22,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: dotColor,
                      ),
                    ),
                    const SizedBox(width: 7),
                    Flexible(
                      child: Text(
                        pillLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    if (isConnected) ...[
                      const SizedBox(width: 6),
                      Text(
                        elapsedText,
                        textDirection: TextDirection.ltr,
                        style: const TextStyle(
                          color: PersiaColors.emeraldBright,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                    const SizedBox(width: 4),
                    Icon(
                      expanded
                          ? Icons.keyboard_arrow_up_rounded
                          : Icons.keyboard_arrow_down_rounded,
                      size: 16,
                      color: Colors.white70,
                    ),
                  ],
                ),
                if (expanded) ...[
                  const SizedBox(height: 10),
                  Divider(
                    height: 1,
                    color: Colors.white.withValues(alpha: 0.12),
                  ),
                  const SizedBox(height: 8),
                  _PillDetailRow(
                    label: s.protocolLabel,
                    value: activeServer?.protocolLabel ?? 'SING-BOX',
                  ),
                  const SizedBox(height: 5),
                  _PillDetailRow(
                    label: s.tunnelCoreLabel,
                    value: 'sing-box $coreVersion',
                  ),
                  if (isConnected) ...[
                    const SizedBox(height: 5),
                    _PillDetailRow(
                      label: s.sessionDurationLabel,
                      value: elapsedText,
                    ),
                  ],
                  if (onOpenSpeed != null) ...[
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: onOpenSpeed,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: PersiaColors.lightSky,
                          side: BorderSide(
                            color: PersiaColors.lightSky.withValues(alpha: 0.4),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          minimumSize: const Size(0, 32),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(99),
                          ),
                        ),
                        icon: const Icon(Icons.speed_rounded, size: 15),
                        label: Text(
                          s.navSpeed,
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PillDetailRow extends StatelessWidget {
  final String label;
  final String value;
  const _PillDetailRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(color: Colors.white60, fontSize: 11),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            value,
            textDirection: TextDirection.ltr,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}
