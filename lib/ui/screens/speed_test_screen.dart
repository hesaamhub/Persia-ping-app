import 'package:flutter/material.dart';
import '../../core/i18n/app_strings.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_theme.dart';
import '../../state/app_controller.dart';
import '../widgets/liquid_glass.dart';
import '../widgets/speed_gauge.dart';

class SpeedTestScreen extends StatelessWidget {
  final AppController controller;
  const SpeedTestScreen({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return AnimatedBuilder(
      animation: c,
      builder: (context, _) {
        final s = AppStrings(c.isPersian);
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final muted = isDark ? PersiaColors.mutedDark : PersiaColors.mutedLight;
        final result = c.lastSpeedTest;

        final stageLabel = switch (c.speedTestStage) {
          SpeedTestStage.probingLatency => s.speedStageLatency,
          SpeedTestStage.measuringDownload => s.speedStageDownload,
          SpeedTestStage.complete => s.speedStageComplete,
          SpeedTestStage.error => s.speedStageError,
          SpeedTestStage.idle =>
            result != null ? s.speedStageComplete : s.speedStageReady,
        };

        final displayLatency = c.runningSpeedTest
            ? c.liveSpeedLatencyMs
            : result?.latencyMs;
        final displayJitter = c.runningSpeedTest
            ? c.liveSpeedJitterMs
            : result?.jitterMs;

        return Directionality(
          textDirection: c.isPersian ? TextDirection.rtl : TextDirection.ltr,
          child: Scaffold(
            backgroundColor: Colors.transparent,
            body: AmbientBackdrop(
              dangerGlow: c.speedTestStage == SpeedTestStage.error,
              child: SafeArea(
                child: Column(
                  children: [
                    // Pinned Liquid Glass Header
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                      child: Row(
                        children: [
                          LiquidGlassOrb(
                            size: 40,
                            onTap: () => Navigator.of(context).maybePop(),
                            child: const Icon(
                              Icons.arrow_back_rounded,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  s.speedTestTitle,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleLarge
                                      ?.copyWith(fontWeight: FontWeight.w800),
                                ),
                                Text(
                                  s.speedTestSubtitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(fontSize: 11.5, color: muted),
                                ),
                              ],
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
                            borderRadius: 28,
                            padding: const EdgeInsets.fromLTRB(18, 22, 18, 22),
                            child: Column(
                              children: [
                                // Animated Code-Only Radial Speed Gauge
                                PersiaSpeedGauge(
                                  measuredMbps: result?.downloadMbps,
                                  isRunning: c.runningSpeedTest,
                                  stage: c.speedTestStage,
                                  stageLabel: stageLabel,
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  s.downloadLabel,
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                if (result != null &&
                                    result.isMeasured &&
                                    !c.runningSpeedTest) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    '${s.measuredThroughput} (${(result.bytesDownloaded / (1024 * 1024)).toStringAsFixed(1)} MB)',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: muted,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ],
                                if (c.errorMessage != null &&
                                    c.errorMessage!.isNotEmpty) ...[
                                  const SizedBox(height: 12),
                                  Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 10,
                                    ),
                                    decoration: BoxDecoration(
                                      color: PersiaColors.dangerRed
                                          .withValues(alpha: 0.10),
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: PersiaColors.dangerRed
                                            .withValues(alpha: 0.28),
                                      ),
                                    ),
                                    child: Text(
                                      c.errorMessage!,
                                      style: const TextStyle(
                                        color: PersiaColors.dangerRed,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 20),
                                Row(
                                  children: [
                                    Expanded(
                                      child: _MetricTile(
                                        icon: Icons.network_ping_rounded,
                                        label: s.latencyLabel,
                                        numericValue: displayLatency?.toDouble(),
                                        unit: 'ms',
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: _MetricTile(
                                        icon: Icons.graphic_eq_rounded,
                                        label: s.jitterLabel,
                                        numericValue: displayJitter?.toDouble(),
                                        unit: 'ms',
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 22),
                                PrimaryPillButton(
                                  key: const Key('run_speed_test_btn'),
                                  label: c.runningSpeedTest
                                      ? s.testingSpeed
                                      : (result != null
                                          ? s.speedRetestBtn
                                          : s.runSpeedTest),
                                  icon: Icons.speed_rounded,
                                  loading: c.runningSpeedTest,
                                  onPressed: c.runningSpeedTest
                                      ? null
                                      : c.runSpeedTest,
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
            ),
          ),
        );
      },
    );
  }
}

class _MetricTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final double? numericValue;
  final String unit;

  const _MetricTile({
    required this.icon,
    required this.label,
    required this.numericValue,
    required this.unit,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted = isDark ? PersiaColors.mutedDark : PersiaColors.mutedLight;
    final accent = isDark ? PersiaColors.lightSky : PersiaColors.primaryBlue;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.06)
            : const Color(0xFFF1F6FD),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.08)
              : Colors.white.withValues(alpha: 0.9),
        ),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14, color: accent),
              const SizedBox(width: 5),
              Text(label, style: TextStyle(fontSize: 11.5, color: muted)),
            ],
          ),
          const SizedBox(height: 6),
          if (numericValue != null)
            AnimatedRollingNumber(
              value: numericValue!,
              duration: const Duration(milliseconds: 520),
              textDirection: TextDirection.ltr,
              formatter: (v) => '${v.round()} $unit',
              style: const TextStyle(
                fontSize: 16.5,
                fontWeight: FontWeight.w800,
              ),
            )
          else
            const Text(
              '--',
              textDirection: TextDirection.ltr,
              style: TextStyle(
                fontSize: 16.5,
                fontWeight: FontWeight.w800,
              ),
            ),
        ],
      ),
    );
  }
}
