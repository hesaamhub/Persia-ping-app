import 'dart:ui';
import 'package:flutter/material.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models.dart';

/// Atmospheric vertical gradient + soft top sapphire/rose radial glow matching
/// the preview's light & dark Liquid Glass canvas.
class AmbientBackdrop extends StatelessWidget {
  final Widget child;
  final bool dangerGlow;
  final bool pureWhiteLight;

  const AmbientBackdrop({
    super.key,
    required this.child,
    this.dangerGlow = false,
    this.pureWhiteLight = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colors = isDark
        ? const [
            PersiaColors.darkCanvasTop,
            PersiaColors.darkCanvas,
            PersiaColors.darkCanvasBottom,
          ]
        : pureWhiteLight
            ? const [
                Color(0xFFFFFFFF),
                Color(0xFFFBFDFF),
                Color(0xFFF3F8FF),
              ]
            : const [
                PersiaColors.lightCanvasTop,
                PersiaColors.lightCanvas,
                PersiaColors.lightCanvasBottom,
              ];

    final glowColor = dangerGlow
        ? PersiaColors.dangerRed
        : (isDark ? PersiaColors.skyAccent : PersiaColors.vibrantBlue);

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: colors,
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (!pureWhiteLight || isDark)
            Positioned(
              top: -90,
              left: -40,
              right: -40,
              height: 290,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: const Alignment(0, -0.3),
                      radius: 0.85,
                      colors: [
                        glowColor.withValues(alpha: isDark ? 0.28 : 0.24),
                        glowColor.withValues(alpha: isDark ? 0.08 : 0.06),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ),
          child,
        ],
      ),
    );
  }
}

/// Frosted Liquid Glass card surface matching preview's 24-28px translucent glass.
class LiquidGlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final double borderRadius;
  final bool highlighted;
  final bool danger;
  final bool solidGradientSapphire;
  final Color? overrideFill;
  final Color? overrideBorder;
  final double blurSigma;

  const LiquidGlassCard({
    super.key,
    required this.child,
    this.padding,
    this.borderRadius = 24,
    this.highlighted = false,
    this.danger = false,
    this.solidGradientSapphire = false,
    this.overrideFill,
    this.overrideBorder,
    this.blurSigma = 18,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (solidGradientSapphire) {
      return Container(
        padding: padding,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(borderRadius),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              PersiaColors.deepBlue,
              PersiaColors.primaryBlue,
              PersiaColors.skyAccent,
            ],
          ),
          boxShadow: [
            BoxShadow(
              color: PersiaColors.primaryBlue.withValues(alpha: 0.30),
              blurRadius: 28,
              offset: const Offset(0, 14),
            ),
          ],
        ),
        child: child,
      );
    }

    final fillColor = overrideFill ??
        (danger
            ? (isDark
                ? const Color(0xFF2B121B).withValues(alpha: 0.88)
                : const Color(0xFFFFF3F5).withValues(alpha: 0.94))
            : highlighted
                ? (isDark
                    ? const Color(0xFF162540).withValues(alpha: 0.90)
                    : Colors.white.withValues(alpha: 0.96))
                : (isDark
                    ? const Color(0xFF151D2C).withValues(alpha: 0.78)
                    : Colors.white.withValues(alpha: 0.84)));

    final borderColor = overrideBorder ??
        (danger
            ? PersiaColors.dangerSoft.withValues(alpha: isDark ? 0.45 : 0.65)
            : highlighted
                ? PersiaColors.skyAccent.withValues(alpha: 0.72)
                : (isDark
                    ? Colors.white.withValues(alpha: 0.11)
                    : Colors.white.withValues(alpha: 0.95)));

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: [
          BoxShadow(
            color: (isDark ? Colors.black : const Color(0xFF102A60))
                .withValues(alpha: isDark ? 0.38 : 0.08),
            blurRadius: 26,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              color: fillColor,
              borderRadius: BorderRadius.circular(borderRadius),
              border: Border.all(
                color: borderColor,
                width: highlighted ? 1.4 : 1.0,
              ),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Circular frosted glass icon button (used in Home top row, Locations sort/search, Onboarding back).
class LiquidGlassOrb extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double size;
  final bool active;
  final bool darkMapSurface;
  final String? semanticLabel;

  const LiquidGlassOrb({
    super.key,
    required this.child,
    required this.onTap,
    this.size = 40,
    this.active = false,
    this.darkMapSurface = false,
    this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fill = active
        ? PersiaColors.vibrantBlue
        : darkMapSurface
            ? const Color(0xFF101622).withValues(alpha: 0.76)
            : isDark
                ? const Color(0xFF171F30).withValues(alpha: 0.84)
                : Colors.white.withValues(alpha: 0.86);

    final border = active
        ? PersiaColors.lightSky.withValues(alpha: 0.7)
        : darkMapSurface
            ? Colors.white.withValues(alpha: 0.16)
            : isDark
                ? Colors.white.withValues(alpha: 0.14)
                : Colors.white.withValues(alpha: 0.96);

    return Semantics(
      button: true,
      label: semanticLabel,
      child: TactilePress(
        enabled: onTap != null,
        pressedScale: 0.93,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(size),
            child: ClipOval(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                child: AnimatedContainer(
                  duration: PersiaMotion.duration(context, PersiaMotion.fast),
                  curve: PersiaMotion.smooth,
                  width: size,
                  height: size,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: fill,
                    shape: BoxShape.circle,
                    border: Border.all(color: border),
                    boxShadow: [
                      BoxShadow(
                        color: (active ? PersiaColors.primaryBlue : Colors.black)
                            .withValues(
                          alpha: active
                              ? 0.36
                              : (isDark || darkMapSurface ? 0.38 : 0.08),
                        ),
                        blurRadius: 18,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: child,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

enum SquircleTone {
  blue,
  emerald,
  sky,
  slate,
  rose,
  activeBlue,
}

/// Uniform 32x32 (or customizable) iOS-style squircle icon well used across Settings, Account, Onboarding.
class SquircleIconWell extends StatelessWidget {
  final IconData icon;
  final SquircleTone tone;
  final double size;
  final double iconSize;
  final double radius;

  const SquircleIconWell({
    super.key,
    required this.icon,
    this.tone = SquircleTone.blue,
    this.size = 34,
    this.iconSize = 17,
    this.radius = 10,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    late Color bg;
    late Color fg;
    late Color border;

    switch (tone) {
      case SquircleTone.activeBlue:
        bg = PersiaColors.primaryBlue;
        fg = Colors.white;
        border = PersiaColors.lightSky.withValues(alpha: 0.45);
        break;
      case SquircleTone.emerald:
        bg = isDark
            ? PersiaColors.mintSuccess.withValues(alpha: 0.16)
            : const Color(0xFFEAFAF4);
        fg = isDark ? PersiaColors.emeraldBright : PersiaColors.emeraldDeep;
        border = isDark
            ? PersiaColors.mintSuccess.withValues(alpha: 0.25)
            : Colors.white;
        break;
      case SquircleTone.sky:
        bg = isDark
            ? const Color(0xFF2AABEE).withValues(alpha: 0.16)
            : const Color(0xFFEAF6FE);
        fg = isDark ? const Color(0xFF5CC4F8) : const Color(0xFF178BC4);
        border = isDark
            ? const Color(0xFF2AABEE).withValues(alpha: 0.24)
            : Colors.white;
        break;
      case SquircleTone.rose:
        bg = PersiaColors.dangerRed.withValues(alpha: isDark ? 0.16 : 0.12);
        fg = PersiaColors.dangerRed;
        border = PersiaColors.dangerRed.withValues(alpha: 0.24);
        break;
      case SquircleTone.slate:
        bg = isDark
            ? Colors.white.withValues(alpha: 0.06)
            : const Color(0xFFF0F4FA);
        fg = isDark ? PersiaColors.mutedDark : const Color(0xFF556580);
        border = isDark
            ? Colors.white.withValues(alpha: 0.09)
            : Colors.white;
        break;
      case SquircleTone.blue:
        bg = isDark
            ? PersiaColors.skyAccent.withValues(alpha: 0.16)
            : const Color(0xFFEDF4FF);
        fg = isDark ? PersiaColors.lightSky : PersiaColors.primaryBlue;
        border = isDark
            ? PersiaColors.skyAccent.withValues(alpha: 0.22)
            : Colors.white;
        break;
    }

    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: border),
      ),
      child: Icon(icon, size: iconSize, color: fg),
    );
  }
}

/// Primary sapphire pill CTA button matching preview's 50px gradient pill.
class PrimaryPillButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final bool danger;
  final bool secondary;
  final IconData? icon;
  final Widget? leading;
  final double height;

  const PrimaryPillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.danger = false,
    this.secondary = false,
    this.icon,
    this.leading,
    this.height = 50,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final disabled = onPressed == null || loading;

    final decoration = secondary
        ? BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            color: isDark
                ? Colors.white.withValues(alpha: 0.10)
                : const Color(0xFFF3F8FF),
            border: Border.all(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.18)
                  : const Color(0xFFD7E5F8),
            ),
          )
        : BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            gradient: LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: danger
                  ? const [
                      Color(0xFFE11D48),
                      PersiaColors.dangerRed,
                      Color(0xFFFB7185),
                    ]
                  : const [
                      Color(0xFF1465F0),
                      Color(0xFF2182FF),
                      Color(0xFF3CA5FF),
                    ],
            ),
            boxShadow: disabled
                ? null
                : [
                    BoxShadow(
                      color: (danger
                              ? PersiaColors.dangerRed
                              : PersiaColors.primaryBlue)
                          .withValues(alpha: 0.32),
                      blurRadius: 30,
                      offset: const Offset(0, 14),
                    ),
                  ],
          );

    final fgColor = secondary
        ? (isDark ? Colors.white : PersiaColors.inkLight)
        : Colors.white;

    return TactilePress(
      enabled: !disabled,
      pressedScale: 0.975,
      child: AnimatedOpacity(
        duration: PersiaMotion.duration(context, PersiaMotion.fast),
        opacity: disabled ? 0.6 : 1.0,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: disabled ? null : onPressed,
            borderRadius: BorderRadius.circular(999),
            child: Ink(
              height: height,
              width: double.infinity,
              decoration: decoration,
              child: Center(
                child: loading
                    ? SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: fgColor,
                        ),
                      )
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (leading != null) ...[
                            leading!,
                            const SizedBox(width: 10),
                          ] else if (icon != null) ...[
                            Icon(icon, size: 18, color: fgColor),
                            const SizedBox(width: 8),
                          ],
                          Flexible(
                            child: Text(
                              label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: fgColor,
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.2,
                              ),
                            ),
                          ),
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

/// Renders either the neutral sapphire Shield badge for Iran Gateway (NEVER an Iran flag!)
/// or a crisp flag badge for standard global server locations.
class ServerBadgeIcon extends StatelessWidget {
  final VpnServerNode node;
  final bool circle;
  final double size;

  const ServerBadgeIcon({
    super.key,
    required this.node,
    this.circle = false,
    this.size = 36,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isIran = node.isIranGateway || node.countryCode.toUpperCase() == 'IR';
    final width = circle ? size : size * 1.24;
    final height = size;
    final radius = circle ? size : 11.0;

    if (isIran) {
      return Container(
        width: width,
        height: height,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              PersiaColors.deepBlue,
              PersiaColors.primaryBlue,
              PersiaColors.skyAccent,
            ],
          ),
          boxShadow: [
            BoxShadow(
              color: PersiaColors.primaryBlue.withValues(alpha: 0.22),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Icon(
          Icons.shield_rounded,
          size: size * 0.52,
          color: Colors.white,
        ),
      );
    }

    return Container(
      width: width,
      height: height,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.08)
            : const Color(0xFFEEF4FC),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.14)
              : Colors.black.withValues(alpha: 0.07),
        ),
      ),
      child: Text(
        node.flagEmoji,
        style: TextStyle(fontSize: size * 0.56, height: 1.0),
      ),
    );
  }
}

/// Sleek sapphire pill toggle switch matching the preview's LiquidSwitch.
class LiquidSwitch extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;

  const LiquidSwitch({
    super.key,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: () => onChanged(!value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        width: 46,
        height: 26,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          gradient: value
              ? const LinearGradient(
                  colors: [PersiaColors.primaryBlue, PersiaColors.skyAccent],
                )
              : null,
          color: value
              ? null
              : (isDark
                  ? Colors.white.withValues(alpha: 0.16)
                  : const Color(0xFFCBD5E1)),
          boxShadow: value
              ? [
                  BoxShadow(
                    color: PersiaColors.primaryBlue.withValues(alpha: 0.32),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: AnimatedAlign(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          alignment: value ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
          child: Container(
            width: 20,
            height: 20,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Color(0x26000000),
                  blurRadius: 4,
                  offset: Offset(0, 1),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 4-bar signal strength indicator shown only when real latencyMs > 0.
class SignalStrengthBars extends StatelessWidget {
  final int latencyMs;

  const SignalStrengthBars({super.key, required this.latencyMs});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final activeBars = latencyMs <= 0
        ? 0
        : latencyMs <= 45
            ? 4
            : latencyMs <= 85
                ? 3
                : latencyMs <= 140
                    ? 2
                    : 1;
    final activeColor = latencyMs <= 45
        ? PersiaColors.mintSuccess
        : latencyMs <= 85
            ? PersiaColors.skyAccent
            : PersiaColors.warningAmber;
    final idleColor = isDark
        ? Colors.white.withValues(alpha: 0.14)
        : Colors.black.withValues(alpha: 0.10);

    const heights = [5.0, 8.0, 11.0, 14.0];
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (int i = 0; i < heights.length; i++) ...[
          if (i > 0) const SizedBox(width: 2.5),
          Container(
            width: 3,
            height: heights[i],
            decoration: BoxDecoration(
              color: i < activeBars ? activeColor : idleColor,
              borderRadius: BorderRadius.circular(99),
            ),
          ),
        ],
      ],
    );
  }
}
