import 'package:flutter/material.dart';
import '../../core/i18n/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models.dart';
import '../../state/app_controller.dart';
import '../widgets/app_sheets.dart';
import '../widgets/liquid_glass.dart';
import '../widgets/persia_logo.dart';
import 'devices_screen.dart';

enum _LocationFilter { all, gaming, fav, iran }

enum _LocationSort { popular, ping, alpha }

class _CountryGroup {
  final String code;
  final String nameEn;
  final String nameFa;
  final bool isIranGateway;
  final List<VpnServerNode> nodes;

  const _CountryGroup({
    required this.code,
    required this.nameEn,
    required this.nameFa,
    required this.isIranGateway,
    required this.nodes,
  });
}

class LocationsScreen extends StatefulWidget {
  final AppController controller;
  final VoidCallback onServerSelected;
  final VoidCallback? onOpenAccount;

  const LocationsScreen({
    super.key,
    required this.controller,
    required this.onServerSelected,
    this.onOpenAccount,
  });

  @override
  State<LocationsScreen> createState() => _LocationsScreenState();
}

class _LocationsScreenState extends State<LocationsScreen> {
  _LocationFilter _filter = _LocationFilter.all;
  _LocationSort _sort = _LocationSort.popular;
  final Set<String> _expandedCodes = <String>{};
  bool _paywallVisible = false;
  bool _seededExpansion = false;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_handleControllerUpdate);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _maybeShowPaywall();
    });
  }

  @override
  void didUpdateWidget(covariant LocationsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_handleControllerUpdate);
      widget.controller.addListener(_handleControllerUpdate);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_handleControllerUpdate);
    super.dispose();
  }

  void _handleControllerUpdate() {
    if (!mounted) return;
    _maybeShowPaywall();
  }

  void _maybeShowPaywall() {
    if (!widget.controller.paywallPromptPending || _paywallVisible) return;
    _paywallVisible = true;
    widget.controller.clearPaywallPrompt();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => _DeviceLimitPaywallSheet(
        controller: widget.controller,
      ),
    ).whenComplete(() {
      _paywallVisible = false;
    });
  }

  List<_CountryGroup> _buildGroups(AppController c) {
    final map = <String, List<VpnServerNode>>{};
    for (final node in c.servers) {
      if (_filter == _LocationFilter.gaming && !node.isGaming) continue;
      if (_filter == _LocationFilter.fav && !c.isFavorite(node.id)) continue;
      if (_filter == _LocationFilter.iran && !node.isIranGateway) continue;
      final key = node.countryCode.isNotEmpty
          ? node.countryCode.toUpperCase()
          : node.countryName;
      map.putIfAbsent(key, () => <VpnServerNode>[]).add(node);
    }

    final groups = <_CountryGroup>[];
    for (final entry in map.entries) {
      final nodes = List<VpnServerNode>.from(entry.value)
        ..sort((a, b) {
          final la = a.latencyMs > 0 ? a.latencyMs : 99999;
          final lb = b.latencyMs > 0 ? b.latencyMs : 99999;
          return la.compareTo(lb);
        });
      final first = nodes.first;
      groups.add(
        _CountryGroup(
          code: entry.key,
          nameEn: first.countryName,
          nameFa: first.countryNameFa,
          isIranGateway: nodes.any((n) => n.isIranGateway),
          nodes: nodes,
        ),
      );
    }

    if (_sort == _LocationSort.ping) {
      groups.sort((a, b) {
        final la = a.nodes.first.latencyMs > 0 ? a.nodes.first.latencyMs : 99999;
        final lb = b.nodes.first.latencyMs > 0 ? b.nodes.first.latencyMs : 99999;
        return la.compareTo(lb);
      });
    } else if (_sort == _LocationSort.alpha) {
      groups.sort((a, b) {
        final na = c.isPersian ? a.nameFa : a.nameEn;
        final nb = c.isPersian ? b.nameFa : b.nameEn;
        return na.compareTo(nb);
      });
    }

    if (!_seededExpansion && groups.isNotEmpty) {
      _seededExpansion = true;
      _expandedCodes.add(groups.first.code);
    }
    return groups;
  }

  void _handleSelectNode(AppController c, VpnServerNode node) {
    if (node.isGaming && !c.entitlement.isPaid) {
      showLiquidSheet(
        context: context,
        isPersian: c.isPersian,
        builder: (_) => PaywallComparisonSheet(
          controller: c,
          onOpenAccount: widget.onOpenAccount ?? () {},
        ),
      );
      return;
    }
    c.selectServer(node, isAuto: false);
    widget.onServerSelected();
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
        final groups = _buildGroups(c);
        final recent = c.recentServers.where((n) => !n.isIranGateway).toList();
        final showGamingLock =
            _filter == _LocationFilter.gaming && !c.entitlement.isPaid;

        final sectionTitle = switch (_filter) {
          _LocationFilter.gaming => s.gamingSectionHeader,
          _LocationFilter.fav => s.savedSectionHeader,
          _LocationFilter.iran => s.iranSectionHeader,
          _LocationFilter.all => s.countriesRegionsHeader,
        };

        final sortLabel = switch (_sort) {
          _LocationSort.ping => s.sortPing,
          _LocationSort.alpha => s.sortAlpha,
          _LocationSort.popular => s.sortPopular,
        };

        return AmbientBackdrop(
          child: SafeArea(
            bottom: false,
            child: Column(
              children: [
                // PINNED LIQUID GLASS HEADER
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          const PersiaLogo(size: 36),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              s.locationsTitle,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(fontWeight: FontWeight.w800),
                            ),
                          ),
                          PopupMenuButton<_LocationSort>(
                            key: const Key('locations_sort_btn'),
                            initialValue: _sort,
                            onSelected: (v) => setState(() => _sort = v),
                            itemBuilder: (_) => [
                              PopupMenuItem(
                                value: _LocationSort.popular,
                                child: Text(s.sortPopular),
                              ),
                              PopupMenuItem(
                                value: _LocationSort.ping,
                                child: Text(s.sortPing),
                              ),
                              PopupMenuItem(
                                value: _LocationSort.alpha,
                                child: Text(s.sortAlpha),
                              ),
                            ],
                            child: const IgnorePointer(
                              child: LiquidGlassOrb(
                                onTap: null,
                                size: 38,
                                child: Icon(
                                  Icons.swap_vert_rounded,
                                  size: 18,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          LiquidGlassOrb(
                            key: const Key('locations_refresh_btn'),
                            size: 38,
                            onTap: c.refreshUserData,
                            semanticLabel: s.refreshServers,
                            child: const Icon(Icons.refresh_rounded, size: 18),
                          ),
                          const SizedBox(width: 8),
                          LiquidGlassOrb(
                            key: const Key('locations_spotlight_btn'),
                            size: 38,
                            semanticLabel: s.searchLocations,
                            onTap: () => showLiquidSheet(
                              context: context,
                              isPersian: c.isPersian,
                              builder: (_) => SpotlightSearchSheet(
                                controller: c,
                                onSelect: (node, isAuto) =>
                                    _handleSelectNode(c, node),
                              ),
                            ),
                            child: const Icon(Icons.search_rounded, size: 18),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // 4-Segment Liquid Glass Category Bar
                      LiquidGlassCard(
                        borderRadius: 999,
                        padding: const EdgeInsets.all(4),
                        child: Row(
                          children: [
                            _CategoryChip(
                              key: const Key('locations_filter_all'),
                              icon: Icons.public_rounded,
                              label: s.filterAll,
                              active: _filter == _LocationFilter.all,
                              onTap: () =>
                                  setState(() => _filter = _LocationFilter.all),
                            ),
                            _CategoryChip(
                              key: const Key('locations_filter_gaming'),
                              icon: Icons.sports_esports_rounded,
                              label: s.filterGaming,
                              active: _filter == _LocationFilter.gaming,
                              onTap: () => setState(
                                () => _filter = _LocationFilter.gaming,
                              ),
                            ),
                            _CategoryChip(
                              key: const Key('locations_filter_fav'),
                              icon: Icons.star_rounded,
                              label: s.filterSaved,
                              active: _filter == _LocationFilter.fav,
                              onTap: () =>
                                  setState(() => _filter = _LocationFilter.fav),
                            ),
                            _CategoryChip(
                              key: const Key('locations_filter_iran'),
                              icon: Icons.shield_outlined,
                              label: s.filterIran,
                              active: _filter == _LocationFilter.iran,
                              onTap: () => setState(
                                () => _filter = _LocationFilter.iran,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // SCROLLABLE DIRECTORY
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 2, 16, 112),
                    children: [
                      // Fastest Auto Location Card
                      GestureDetector(
                        key: const Key('locations_fastest_auto_card'),
                        onTap: () {
                          c.selectFastestServer();
                          widget.onServerSelected();
                        },
                        child: LiquidGlassCard(
                          borderRadius: 24,
                          highlighted: c.autoMode,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 13,
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 44,
                                height: 36,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(12),
                                  gradient: const LinearGradient(
                                    colors: [
                                      PersiaColors.primaryBlue,
                                      PersiaColors.vibrantBlue,
                                      PersiaColors.mintSuccess,
                                    ],
                                  ),
                                ),
                                child: const Icon(
                                  Icons.bolt_rounded,
                                  color: Colors.white,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      s.autoOptimal,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      s.autoOptimalSub,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: muted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              if (c.autoMode)
                                Container(
                                  width: 24,
                                  height: 24,
                                  decoration: const BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: PersiaColors.mintSuccess,
                                  ),
                                  child: const Icon(
                                    Icons.check_rounded,
                                    color: Colors.white,
                                    size: 15,
                                  ),
                                )
                              else
                                Text(
                                  s.autoBadge,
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

                      // Horizontal Recent Connections Strip
                      if (_filter == _LocationFilter.all &&
                          recent.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: Text(
                            s.recentConnections,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: muted,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          height: 46,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: recent.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(width: 8),
                            itemBuilder: (context, idx) {
                              final node = recent[idx];
                              final sel = !c.autoMode &&
                                  c.selectedServer?.id == node.id;
                              return GestureDetector(
                                onTap: () => _handleSelectNode(c, node),
                                child: LiquidGlassCard(
                                  borderRadius: 999,
                                  highlighted: sel,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      ServerBadgeIcon(
                                        node: node,
                                        circle: true,
                                        size: 24,
                                      ),
                                      const SizedBox(width: 7),
                                      Text(
                                        node.localizedCountry(c.isPersian),
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w700,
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

                      // Section Header + Reset Filter + Active Sort
                      const SizedBox(height: 14),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                sectionTitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: muted,
                                ),
                              ),
                            ),
                            Row(
                              children: [
                                if (_filter != _LocationFilter.all ||
                                    _sort != _LocationSort.popular) ...[
                                  GestureDetector(
                                    onTap: () => setState(() {
                                      _filter = _LocationFilter.all;
                                      _sort = _LocationSort.popular;
                                    }),
                                    child: Text(
                                      s.resetFilters,
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                        color: isDark
                                            ? PersiaColors.lightSky
                                            : PersiaColors.primaryBlue,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                ],
                                Text(
                                  sortLabel,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: muted,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),

                      // Gaming Lock Card for Trial / Free Users (Group 7 enforcement!)
                      if (showGamingLock) ...[
                        LiquidGlassCard(
                          key: const Key('locations_gaming_lock_card'),
                          borderRadius: 24,
                          padding: const EdgeInsets.all(18),
                          child: Column(
                            children: [
                              const SquircleIconWell(
                                icon: Icons.lock_outline_rounded,
                                tone: SquircleTone.blue,
                                size: 46,
                                iconSize: 22,
                                radius: 14,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                s.gamingLockedTitle,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                s.gamingLockedBody,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: muted,
                                  height: 1.5,
                                ),
                              ),
                              const SizedBox(height: 14),
                              PrimaryPillButton(
                                key: const Key('locations_unlock_gaming_btn'),
                                label: s.unlockGamingCta,
                                height: 44,
                                onPressed: () => showLiquidSheet(
                                  context: context,
                                  isPersian: c.isPersian,
                                  builder: (_) => PaywallComparisonSheet(
                                    controller: c,
                                    onOpenAccount:
                                        widget.onOpenAccount ?? () {},
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ] else if (groups.isEmpty) ...[
                        LiquidGlassCard(
                          borderRadius: 24,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 28,
                          ),
                          child: Column(
                            children: [
                              SquircleIconWell(
                                icon: _filter == _LocationFilter.fav
                                    ? Icons.star_outline_rounded
                                    : Icons.public_off_rounded,
                                tone: SquircleTone.blue,
                                size: 46,
                                iconSize: 22,
                                radius: 14,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                _filter == _LocationFilter.fav
                                    ? s.noSavedServersTitle
                                    : s.noServersAvailable,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              if (_filter == _LocationFilter.fav) ...[
                                const SizedBox(height: 6),
                                Text(
                                  s.noSavedServersBody,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: muted,
                                    height: 1.45,
                                  ),
                                ),
                              ],
                              // Never an unexplained empty list: say what failed.
                              if (_filter == _LocationFilter.all &&
                                  (c.bindBlockMessage ?? c.errorMessage)
                                          ?.trim()
                                          .isNotEmpty ==
                                      true) ...[
                                const SizedBox(height: 6),
                                Text(
                                  (c.bindBlockMessage ?? c.errorMessage)!.trim(),
                                  textAlign: TextAlign.center,
                                  textDirection: TextDirection.ltr,
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    color: muted,
                                    height: 1.4,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 14),
                              PrimaryPillButton(
                                label: _filter != _LocationFilter.all
                                    ? s.showAllLocations
                                    : s.refreshServers,
                                height: 44,
                                onPressed: () {
                                  if (_filter != _LocationFilter.all) {
                                    setState(
                                      () => _filter = _LocationFilter.all,
                                    );
                                  } else {
                                    // Pull servers even when the entitlement looks
                                    // inactive: an empty list must never be a dead end.
                                    c.refreshServersOnly();
                                    c.refreshUserData();
                                  }
                                },
                              ),
                            ],
                          ),
                        ),
                      ] else ...[
                        for (final group in groups) ...[
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: _CountryAccordionCard(
                              group: group,
                              expanded: _expandedCodes.contains(group.code),
                              controller: c,
                              s: s,
                              onToggleExpand: () => setState(() {
                                if (_expandedCodes.contains(group.code)) {
                                  _expandedCodes.remove(group.code);
                                } else {
                                  _expandedCodes.add(group.code);
                                }
                              }),
                              onSelectNode: (node) =>
                                  _handleSelectNode(c, node),
                            ),
                          ),
                        ],
                      ],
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

class _CategoryChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _CategoryChip({
    super.key,
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final idleColor = isDark ? PersiaColors.mutedDark : const Color(0xFF4B5B76);

    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            gradient: active
                ? const LinearGradient(
                    colors: [PersiaColors.primaryBlue, PersiaColors.skyAccent],
                  )
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 14,
                color: active ? Colors.white : idleColor,
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: active ? Colors.white : idleColor,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CountryAccordionCard extends StatelessWidget {
  final _CountryGroup group;
  final bool expanded;
  final AppController controller;
  final AppStrings s;
  final VoidCallback onToggleExpand;
  final ValueChanged<VpnServerNode> onSelectNode;

  const _CountryAccordionCard({
    required this.group,
    required this.expanded,
    required this.controller,
    required this.s,
    required this.onToggleExpand,
    required this.onSelectNode,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted = isDark ? PersiaColors.mutedDark : PersiaColors.mutedLight;
    final hasActiveNode = !controller.autoMode &&
        group.nodes.any((n) => n.id == controller.selectedServer?.id);
    final countryName = controller.isPersian ? group.nameFa : group.nameEn;

    final subtitle = group.isIranGateway
        ? s.iranAbroadSubtitle
        : controller.isPersian
            ? '${PersiaFormatters.localizeDigits('${group.nodes.length}', true)} سرور در دسترس'
            : '${group.nodes.length} ${group.nodes.length == 1 ? 'server' : 'servers'}';

    return LiquidGlassCard(
      borderRadius: 24,
      highlighted: hasActiveNode,
      child: Column(
        children: [
          InkWell(
            onTap: onToggleExpand,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  ServerBadgeIcon(
                    node: group.nodes.first,
                    circle: false,
                    size: 34,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                countryName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            if (hasActiveNode) ...[
                              const SizedBox(width: 6),
                              Text(
                                controller.isPersian ? '· فعال' : '· Active',
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                  color: PersiaColors.mintSuccess,
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: TextStyle(fontSize: 11, color: muted),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    width: 30,
                    height: 30,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: expanded
                          ? PersiaColors.primaryBlue.withValues(alpha: 0.14)
                          : (isDark
                              ? Colors.white.withValues(alpha: 0.06)
                              : const Color(0xFFEEF4FC)),
                    ),
                    child: Icon(
                      expanded
                          ? Icons.keyboard_arrow_up_rounded
                          : Icons.keyboard_arrow_down_rounded,
                      size: 18,
                      color: expanded
                          ? (isDark
                              ? PersiaColors.lightSky
                              : PersiaColors.primaryBlue)
                          : muted,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (expanded) ...[
            Divider(
              height: 1,
              color: isDark
                  ? Colors.white.withValues(alpha: 0.08)
                  : const Color(0xFFE6EEF9),
            ),
            for (int i = 0; i < group.nodes.length; i++) ...[
              if (i > 0)
                Divider(
                  height: 1,
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.06)
                      : const Color(0xFFE9F0FA),
                ),
              _ServerCityRow(
                node: group.nodes[i],
                controller: controller,
                s: s,
                onTap: () => onSelectNode(group.nodes[i]),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _ServerCityRow extends StatelessWidget {
  final VpnServerNode node;
  final AppController controller;
  final AppStrings s;
  final VoidCallback onTap;

  const _ServerCityRow({
    required this.node,
    required this.controller,
    required this.s,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted = isDark ? PersiaColors.mutedDark : PersiaColors.mutedLight;
    final isCurrent =
        !controller.autoMode && controller.selectedServer?.id == node.id;
    final isFav = controller.isFavorite(node.id);
    final isLocked = node.isGaming && !controller.entitlement.isPaid;

    return Container(
      color: isCurrent
          ? PersiaColors.primaryBlue.withValues(alpha: isDark ? 0.18 : 0.09)
          : Colors.transparent,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: onTap,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          node.localizedLabel(controller.isPersian),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: isCurrent
                                ? (isDark
                                    ? PersiaColors.lightSky
                                    : PersiaColors.primaryBlue)
                                : null,
                          ),
                        ),
                      ),
                      if (isLocked) ...[
                        const SizedBox(width: 6),
                        const Icon(
                          Icons.lock_outline_rounded,
                          size: 14,
                          color: PersiaColors.warningAmber,
                        ),
                      ],
                    ],
                  ),
                  if (node.isGaming) ...[
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        const Icon(
                          Icons.sports_esports_rounded,
                          size: 12,
                          color: PersiaColors.skyAccent,
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            s.gamingOptimizedTag,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 10.5, color: muted),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (node.latencyMs > 0) ...[
            SignalStrengthBars(latencyMs: node.latencyMs),
            const SizedBox(width: 8),
            Text(
              '${node.latencyMs} ms',
              textDirection: TextDirection.ltr,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                color: node.latencyMs <= 45
                    ? PersiaColors.mintSuccess
                    : node.latencyMs <= 85
                        ? PersiaColors.primaryBlue
                        : PersiaColors.warningAmber,
              ),
            ),
            const SizedBox(width: 4),
          ],
          IconButton(
            key: Key('favorite_server_${node.id}'),
            onPressed: () => controller.toggleFavoriteServer(node.id),
            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
            padding: EdgeInsets.zero,
            icon: Icon(
              isFav ? Icons.star_rounded : Icons.star_outline_rounded,
              size: 20,
              color: isFav ? PersiaColors.warningAmber : muted,
            ),
          ),
        ],
      ),
    );
  }
}

/// Preserved device-limit paywall sheet (keeps all existing test keys intact!).
class _DeviceLimitPaywallSheet extends StatelessWidget {
  final AppController controller;
  const _DeviceLimitPaywallSheet({required this.controller});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings(controller.isPersian);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final plans = controller.plans;
    final message = controller.bindBlockMessage ?? s.deviceLimitReachedMessage;

    return Directionality(
      textDirection:
          controller.isPersian ? TextDirection.rtl : TextDirection.ltr,
      child: SafeArea(
        child: Padding(
          key: const Key('device_limit_paywall_sheet'),
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.devices_rounded,
                      color: PersiaColors.primaryBlue,
                      size: 28,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        s.upgradeOrManageTitle,
                        style: Theme.of(context)
                            .textTheme
                            .titleLarge
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  message,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 16),
                if (plans.isNotEmpty) ...[
                  if (controller.requiresVpnDisconnectForCheckout) ...[
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 10),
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
                  ],
                  Text(
                    s.availablePlans,
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 10),
                  ...plans.map(
                    (plan) => Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.06)
                            : const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isDark
                              ? Colors.white.withValues(alpha: 0.12)
                              : const Color(0xFFE2E8F0),
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  plan.localizedName(controller.isPersian),
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleSmall
                                      ?.copyWith(fontWeight: FontWeight.w700),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${plan.durationDays}d · ${plan.maxDevices}x · ${plan.priceAmount} ${s.tomanCurrency}',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          FilledButton(
                            onPressed: controller.busy ||
                                    controller.requiresVpnDisconnectForCheckout
                                ? null
                                : () {
                                    Navigator.of(context).pop();
                                    controller.startCheckout(plan);
                                  },
                            child: Text(s.buyPlan),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        key: const Key('paywall_manage_devices_btn'),
                        onPressed: () {
                          Navigator.of(context).pop();
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) =>
                                  DevicesScreen(controller: controller),
                            ),
                          );
                        },
                        icon: const Icon(Icons.smartphone_rounded),
                        label: Text(s.manageDevicesBtn),
                      ),
                    ),
                    const SizedBox(width: 10),
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(s.closeBtn),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
