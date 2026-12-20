import 'package:flutter/material.dart';

/// Shared code-only motion tokens & reduced-motion utilities for Persia Ping.
/// Every animation in the client honors `MediaQuery.disableAnimationsOf(context)`.
class PersiaMotion {
  static const Duration fast = Duration(milliseconds: 160);
  static const Duration standard = Duration(milliseconds: 280);
  static const Duration gentle = Duration(milliseconds: 460);
  static const Duration mapCamera = Duration(milliseconds: 650);

  static const Curve smooth = Curves.easeOutCubic;
  static const Curve snappy = Curves.easeOutQuart;
  static const Curve spring = Curves.easeOutBack;

  static bool isReduced(BuildContext context) =>
      MediaQuery.disableAnimationsOf(context);

  static Duration duration(BuildContext context, Duration normal) =>
      isReduced(context) ? Duration.zero : normal;
}

/// Tactile press-scale wrapper using raw pointer listeners so it never steals
/// gestures from child InkWells, buttons, or scrollables.
class TactilePress extends StatefulWidget {
  final Widget child;
  final bool enabled;
  final double pressedScale;

  const TactilePress({
    super.key,
    required this.child,
    this.enabled = true,
    this.pressedScale = 0.97,
  });

  @override
  State<TactilePress> createState() => _TactilePressState();
}

class _TactilePressState extends State<TactilePress> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (!widget.enabled || _pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final reduced = PersiaMotion.isReduced(context);
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: widget.enabled ? (_) => _setPressed(true) : null,
      onPointerUp: widget.enabled ? (_) => _setPressed(false) : null,
      onPointerCancel: widget.enabled ? (_) => _setPressed(false) : null,
      child: AnimatedScale(
        scale: (_pressed && widget.enabled && !reduced)
            ? widget.pressedScale
            : 1.0,
        duration: PersiaMotion.duration(
          context,
          const Duration(milliseconds: 115),
        ),
        curve: PersiaMotion.smooth,
        child: widget.child,
      ),
    );
  }
}

/// Smoothly interpolates numeric readouts (Mbps, ms, MB) while snapping
/// immediately when system reduced motion is enabled.
class AnimatedRollingNumber extends StatelessWidget {
  final double value;
  final String Function(double value) formatter;
  final TextStyle? style;
  final TextDirection? textDirection;
  final Duration duration;

  const AnimatedRollingNumber({
    super.key,
    required this.value,
    required this.formatter,
    this.style,
    this.textDirection,
    this.duration = const Duration(milliseconds: 620),
  });

  @override
  Widget build(BuildContext context) {
    final safeValue = value.isFinite ? value : 0.0;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: safeValue),
      duration: PersiaMotion.duration(context, duration),
      curve: PersiaMotion.smooth,
      builder: (context, animated, _) {
        return Text(
          formatter(animated),
          textDirection: textDirection,
          style: style,
        );
      },
    );
  }
}

/// Crisp fade + subtle vertical slide route transition for secondary screens
/// (Speed Test, Devices, About & Licenses) that respects reduced motion.
class GlassPageRoute<T> extends PageRouteBuilder<T> {
  GlassPageRoute({required WidgetBuilder builder})
      : super(
          transitionDuration: const Duration(milliseconds: 260),
          reverseTransitionDuration: const Duration(milliseconds: 210),
          pageBuilder: (context, animation, secondaryAnimation) =>
              builder(context),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            if (PersiaMotion.isReduced(context)) {
              return child;
            }
            final curved = CurvedAnimation(
              parent: animation,
              curve: PersiaMotion.smooth,
              reverseCurve: Curves.easeInCubic,
            );
            return FadeTransition(
              opacity: curved,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, 0.035),
                  end: Offset.zero,
                ).animate(curved),
                child: child,
              ),
            );
          },
        );
}
