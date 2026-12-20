import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_theme.dart';
import '../../state/app_controller.dart';

/// Code-only radial Liquid Glass speed gauge driven exclusively by real
/// `/v1/speedfile` measurements. Never fabricates live Mbps numbers while
/// measuring — displays a clean radar sweep until real throughput arrives.
class PersiaSpeedGauge extends StatefulWidget {
  final double? measuredMbps;
  final bool isRunning;
  final SpeedTestStage stage;
  final String stageLabel;
  final String unitLabel;
  final double size;

  const PersiaSpeedGauge({
    super.key,
    required this.measuredMbps,
    required this.isRunning,
    required this.stage,
    required this.stageLabel,
    this.unitLabel = 'Mbps',
    this.size = 248,
  });

  /// Calibrated non-linear dial stops (6 equal 40-degree segments = 240° sweep).
  static const List<double> dialStops = [0, 5, 10, 25, 50, 100, 250];

  /// Maps a real throughput value in Mbps onto [0.0, 1.0] aligned with [dialStops].
  static double mbpsToFraction(double mbps) {
    if (!mbps.isFinite || mbps <= 0) return 0.0;
    if (mbps >= dialStops.last) return 1.0;
    final segments = dialStops.length - 1;
    for (int i = 0; i < segments; i++) {
      final lo = dialStops[i];
      final hi = dialStops[i + 1];
      if (mbps <= hi) {
        final local = (mbps - lo) / (hi - lo);
        return ((i + local) / segments).clamp(0.0, 1.0);
      }
    }
    return 1.0;
  }

  @override
  State<PersiaSpeedGauge> createState() => _PersiaSpeedGaugeState();
}

class _PersiaSpeedGaugeState extends State<PersiaSpeedGauge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _radarCtrl;

  @override
  void initState() {
    super.initState();
    _radarCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1450),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncRadar();
  }

  @override
  void didUpdateWidget(covariant PersiaSpeedGauge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isRunning != widget.isRunning) {
      _syncRadar();
    }
  }

  void _syncRadar() {
    final reduced = PersiaMotion.isReduced(context);
    if (widget.isRunning && !reduced) {
      if (!_radarCtrl.isAnimating) {
        _radarCtrl.repeat();
      }
    } else {
      if (_radarCtrl.isAnimating) {
        _radarCtrl.stop();
      }
    }
  }

  @override
  void dispose() {
    _radarCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted = isDark ? PersiaColors.mutedDark : PersiaColors.mutedLight;
    final hasMeasurement = !widget.isRunning && widget.measuredMbps != null;
    final targetFraction =
        hasMeasurement ? PersiaSpeedGauge.mbpsToFraction(widget.measuredMbps!) : 0.0;

    final badgeColor = switch (widget.stage) {
      SpeedTestStage.complete =>
        isDark ? PersiaColors.emeraldBright : PersiaColors.emeraldDeep,
      SpeedTestStage.error => PersiaColors.dangerRed,
      SpeedTestStage.probingLatency || SpeedTestStage.measuringDownload =>
        isDark ? PersiaColors.lightSky : PersiaColors.primaryBlue,
      SpeedTestStage.idle => muted,
    };

    return SizedBox(
      key: const Key('speed_test_gauge'),
      width: widget.size,
      height: widget.size * 0.86,
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(end: targetFraction),
        duration: PersiaMotion.duration(
          context,
          const Duration(milliseconds: 850),
        ),
        curve: PersiaMotion.smooth,
        builder: (context, animatedFraction, _) {
          return AnimatedBuilder(
            animation: _radarCtrl,
            builder: (context, _) {
              return Stack(
                alignment: Alignment.center,
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _SpeedGaugePainter(
                        fraction: animatedFraction,
                        radarProgress: _radarCtrl.value,
                        isRunning: widget.isRunning,
                        hasMeasurement: hasMeasurement,
                        isError: widget.stage == SpeedTestStage.error,
                        isDark: isDark,
                      ),
                    ),
                  ),
                  // Center numeric readout + honest stage pill
                  Positioned(
                    bottom: 8,
                    left: 16,
                    right: 16,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (hasMeasurement)
                          AnimatedRollingNumber(
                            key: const Key('speed_gauge_value'),
                            value: widget.measuredMbps!,
                            duration: const Duration(milliseconds: 780),
                            textDirection: TextDirection.ltr,
                            formatter: (v) => v >= 100
                                ? v.toStringAsFixed(0)
                                : v.toStringAsFixed(1),
                            style: Theme.of(context)
                                .textTheme
                                .displaySmall
                                ?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  height: 1.05,
                                  color: isDark
                                      ? Colors.white
                                      : PersiaColors.inkLight,
                                ),
                          )
                        else
                          Text(
                            '--.-',
                            key: const Key('speed_gauge_value'),
                            textDirection: TextDirection.ltr,
                            style: Theme.of(context)
                                .textTheme
                                .displaySmall
                                ?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  height: 1.05,
                                  color: muted.withValues(alpha: 0.65),
                                ),
                          ),
                        const SizedBox(height: 2),
                        Text(
                          widget.unitLabel,
                          textDirection: TextDirection.ltr,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.6,
                            color: muted,
                          ),
                        ),
                        const SizedBox(height: 10),
                        AnimatedContainer(
                          duration:
                              PersiaMotion.duration(context, PersiaMotion.fast),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: badgeColor.withValues(
                              alpha: isDark ? 0.16 : 0.11,
                            ),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: badgeColor.withValues(alpha: 0.28),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 6.5,
                                height: 6.5,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: badgeColor,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  widget.stageLabel,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: badgeColor,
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
              );
            },
          );
        },
      ),
    );
  }
}

class _SpeedGaugePainter extends CustomPainter {
  final double fraction;
  final double radarProgress;
  final bool isRunning;
  final bool hasMeasurement;
  final bool isError;
  final bool isDark;

  _SpeedGaugePainter({
    required this.fraction,
    required this.radarProgress,
    required this.isRunning,
    required this.hasMeasurement,
    required this.isError,
    required this.isDark,
  });

  static const double _startAngle = 5 * math.pi / 6; // 150°
  static const double _sweepTotal = 4 * math.pi / 3; // 240°

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.56);
    final radius = math.min(size.width, size.height * 1.12) * 0.44;
    final arcRect = Rect.fromCircle(center: center, radius: radius);

    // 1. Subtle recessed ambient glow inside the dial
    final innerGlow = Paint()
      ..shader = RadialGradient(
        colors: [
          (isError
                  ? PersiaColors.dangerRed
                  : hasMeasurement
                      ? PersiaColors.mintSuccess
                      : PersiaColors.primaryBlue)
              .withValues(alpha: isDark ? 0.14 : 0.08),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(center: center, radius: radius * 0.92));
    canvas.drawCircle(center, radius * 0.92, innerGlow);

    // 2. Base Liquid Glass Track
    final trackPaint = Paint()
      ..color = isDark
          ? Colors.white.withValues(alpha: 0.09)
          : const Color(0xFFDCE7F7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(arcRect, _startAngle, _sweepTotal, false, trackPaint);

    // 3. Graduated Tick Marks & Calibrated Scale Labels
    const minorTicks = 30;
    final stops = PersiaSpeedGauge.dialStops;
    for (int i = 0; i <= minorTicks; i++) {
      final t = i / minorTicks;
      final angle = _startAngle + _sweepTotal * t;
      final isMajor = i % 5 == 0;
      final lit = hasMeasurement && t <= fraction + 0.005;
      final innerR = radius - (isMajor ? 22 : 17);
      final outerR = radius - 11;
      final p1 = Offset(
        center.dx + math.cos(angle) * innerR,
        center.dy + math.sin(angle) * innerR,
      );
      final p2 = Offset(
        center.dx + math.cos(angle) * outerR,
        center.dy + math.sin(angle) * outerR,
      );
      canvas.drawLine(
        p1,
        p2,
        Paint()
          ..color = lit
              ? (t > 0.65
                  ? PersiaColors.emeraldBright
                  : PersiaColors.skyAccent)
              : (isDark
                  ? Colors.white.withValues(alpha: isMajor ? 0.34 : 0.14)
                  : const Color(0xFF64748B)
                      .withValues(alpha: isMajor ? 0.45 : 0.22))
          ..strokeWidth = isMajor ? 2.0 : 1.1
          ..strokeCap = StrokeCap.round,
      );
    }

    // Major numeric labels along outer rim
    for (int i = 0; i < stops.length; i++) {
      final t = i / (stops.length - 1);
      final angle = _startAngle + _sweepTotal * t;
      final labelR = radius + 16;
      final pos = Offset(
        center.dx + math.cos(angle) * labelR,
        center.dy + math.sin(angle) * labelR,
      );
      final tp = TextPainter(
        text: TextSpan(
          text: stops[i].toInt().toString(),
          style: TextStyle(
            fontSize: 9.5,
            fontWeight: FontWeight.w700,
            color: isDark
                ? Colors.white.withValues(alpha: 0.48)
                : const Color(0xFF64748B),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, pos - Offset(tp.width / 2, tp.height / 2));
    }

    // 4. Active Sweeping Radar Comet during Real Measurement
    if (isRunning) {
      const cometSpan = _sweepTotal * 0.28;
      final headT = radarProgress;
      final cometStart =
          _startAngle + (_sweepTotal - cometSpan) * headT;

      // Soft outer bloom
      canvas.drawArc(
        arcRect,
        cometStart,
        cometSpan,
        false,
        Paint()
          ..color = PersiaColors.skyAccent.withValues(alpha: 0.28)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 22
          ..strokeCap = StrokeCap.round,
      );

      // Luminous sapphire comet stroke
      canvas.drawArc(
        arcRect,
        cometStart,
        cometSpan,
        false,
        Paint()
          ..shader = const LinearGradient(
            colors: [
              PersiaColors.primaryBlue,
              PersiaColors.skyAccent,
              PersiaColors.lightSky,
            ],
          ).createShader(arcRect)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 14
          ..strokeCap = StrokeCap.round,
      );
      return;
    }

    // 5. Measured Throughput Sweep Arc + Glowing Precision Needle
    if (hasMeasurement && fraction > 0.002) {
      final activeSweep = _sweepTotal * fraction;

      // Soft ambient outer bloom
      canvas.drawArc(
        arcRect,
        _startAngle,
        activeSweep,
        false,
        Paint()
          ..color = (fraction > 0.55
                  ? PersiaColors.mintSuccess
                  : PersiaColors.skyAccent)
              .withValues(alpha: isDark ? 0.28 : 0.22)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 22
          ..strokeCap = StrokeCap.round,
      );

      // Sapphire -> Sky -> Emerald calibrated arc
      canvas.drawArc(
        arcRect,
        _startAngle,
        activeSweep,
        false,
        Paint()
          ..shader = const SweepGradient(
            startAngle: 0.0,
            endAngle: _sweepTotal,
            transform: GradientRotation(_startAngle),
            colors: [
              PersiaColors.primaryBlue,
              PersiaColors.vibrantBlue,
              PersiaColors.skyAccent,
              PersiaColors.mintSuccess,
              PersiaColors.emeraldBright,
            ],
          ).createShader(arcRect)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 14
          ..strokeCap = StrokeCap.round,
      );

      // Tip beacon + subtle pointer tick at measured position
      final tipAngle = _startAngle + activeSweep;
      final tipCenter = Offset(
        center.dx + math.cos(tipAngle) * radius,
        center.dy + math.sin(tipAngle) * radius,
      );
      final innerTip = Offset(
        center.dx + math.cos(tipAngle) * (radius - 26),
        center.dy + math.sin(tipAngle) * (radius - 26),
      );
      final pointerColor = fraction > 0.55
          ? PersiaColors.emeraldBright
          : PersiaColors.skyAccent;

      canvas.drawLine(
        innerTip,
        tipCenter,
        Paint()
          ..color = pointerColor
          ..strokeWidth = 2.6
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawCircle(
        tipCenter,
        8.5,
        Paint()..color = pointerColor.withValues(alpha: 0.34),
      );
      canvas.drawCircle(
        tipCenter,
        5.0,
        Paint()..color = Colors.white,
      );
      canvas.drawCircle(
        tipCenter,
        2.6,
        Paint()..color = pointerColor,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SpeedGaugePainter oldDelegate) =>
      oldDelegate.fraction != fraction ||
      oldDelegate.radarProgress != radarProgress ||
      oldDelegate.isRunning != isRunning ||
      oldDelegate.hasMeasurement != hasMeasurement ||
      oldDelegate.isError != isError ||
      oldDelegate.isDark != isDark;
}
