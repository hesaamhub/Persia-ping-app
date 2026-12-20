import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models.dart';

/// Normalized geographic coordinates (lon in [-180, 180], lat in [-60, 80])
/// for server hub plotting and smooth camera pan/zoom.
class _GeoCoord {
  final double lon;
  final double lat;
  final double zoom;
  const _GeoCoord(this.lon, this.lat, [this.zoom = 2.6]);
}

const Map<String, _GeoCoord> _kCountryCoords = {
  'DE': _GeoCoord(10.4, 51.1, 3.0),
  'NL': _GeoCoord(5.2, 52.2, 3.2),
  'GB': _GeoCoord(-1.5, 52.8, 3.0),
  'FR': _GeoCoord(2.3, 46.8, 2.9),
  'SE': _GeoCoord(16.5, 60.1, 2.7),
  'FI': _GeoCoord(25.7, 62.5, 2.7),
  'TR': _GeoCoord(32.8, 39.2, 2.9),
  'AE': _GeoCoord(54.8, 24.4, 3.0),
  'CH': _GeoCoord(8.2, 46.8, 3.2),
  'AT': _GeoCoord(14.5, 47.6, 3.1),
  'PL': _GeoCoord(19.1, 52.1, 2.9),
  'IT': _GeoCoord(12.5, 42.8, 2.9),
  'ES': _GeoCoord(-3.7, 40.4, 2.8),
  'US': _GeoCoord(-77.0, 39.0, 2.2),
  'CA': _GeoCoord(-79.4, 45.4, 2.2),
  'SG': _GeoCoord(103.8, 1.35, 2.8),
  'JP': _GeoCoord(139.7, 35.7, 2.6),
  'BR': _GeoCoord(-46.6, -23.5, 2.2),
  'BH': _GeoCoord(50.5, 26.0, 3.0),
  'IQ': _GeoCoord(44.4, 33.3, 2.9),
  'IR': _GeoCoord(51.4, 35.7, 2.7),
};

const _GeoCoord _kDefaultOrigin = _GeoCoord(51.4, 35.7, 2.5);

/// Full-bleed dark vector world map matching the preview's InteractiveWorldMap.
/// Pans and zooms smoothly to center the active server (or regional origin when
/// disconnected) into the open upper focal zone above the floating Liquid Glass cards.
class WorldMapCanvas extends StatefulWidget {
  final VpnConnectionPhase phase;
  final VpnServerNode? activeServer;
  final List<VpnServerNode> servers;
  final double anchorYRatio;

  const WorldMapCanvas({
    super.key,
    required this.phase,
    required this.activeServer,
    required this.servers,
    this.anchorYRatio = 0.29,
  });

  @override
  State<WorldMapCanvas> createState() => _WorldMapCanvasState();
}

class _WorldMapCanvasState extends State<WorldMapCanvas>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseCtrl;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (PersiaMotion.isReduced(context)) {
      if (_pulseCtrl.isAnimating) {
        _pulseCtrl.stop();
      }
      _pulseCtrl.value = 0.0;
    } else if (!_pulseCtrl.isAnimating) {
      _pulseCtrl.repeat();
    }
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  _GeoCoord _targetCoord() {
    final active = widget.activeServer;
    final showServer = (widget.phase == VpnConnectionPhase.connected ||
            widget.phase == VpnConnectionPhase.connecting) &&
        active != null;
    if (showServer) {
      final code = active.countryCode.trim().toUpperCase();
      return _kCountryCoords[code] ?? const _GeoCoord(10.4, 51.1, 2.7);
    }
    return _kDefaultOrigin;
  }

  @override
  Widget build(BuildContext context) {
    final target = _targetCoord();
    final isConnected = widget.phase == VpnConnectionPhase.connected;
    final isConnecting = widget.phase == VpnConnectionPhase.connecting;

    final uniqueCodes = <String>{};
    final hubCoords = <_GeoCoord>[];
    for (final s in widget.servers) {
      final cc = s.countryCode.trim().toUpperCase();
      if (cc.isEmpty || uniqueCodes.contains(cc)) continue;
      final coord = _kCountryCoords[cc];
      if (coord != null) {
        uniqueCodes.add(cc);
        hubCoords.add(coord);
      }
    }

    return Container(
      key: const Key('world_map_canvas'),
      color: PersiaColors.mapOcean,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth;
          final h = constraints.maxHeight;
          final anchorX = w * 0.5;
          final anchorY = h * widget.anchorYRatio;

          final camDuration =
              PersiaMotion.duration(context, PersiaMotion.mapCamera);

          return TweenAnimationBuilder<double>(
            duration: camDuration,
            curve: PersiaMotion.smooth,
            tween: Tween<double>(end: target.lon),
            builder: (context, animLon, _) {
              return TweenAnimationBuilder<double>(
                duration: camDuration,
                curve: PersiaMotion.smooth,
                tween: Tween<double>(end: target.lat),
                builder: (context, animLat, _) {
                  return TweenAnimationBuilder<double>(
                    duration: camDuration,
                    curve: PersiaMotion.smooth,
                    tween: Tween<double>(end: target.zoom),
                    builder: (context, animZoom, _) {
                      return AnimatedBuilder(
                        animation: _pulseCtrl,
                        builder: (context, _) {
                          final t = _pulseCtrl.value;
                          final ringColor = isConnected
                              ? PersiaColors.emeraldBright
                              : isConnecting
                                  ? PersiaColors.lightSky
                                  : PersiaColors.dangerSoft;
                          final dotColor = isConnected
                              ? PersiaColors.mintSuccess
                              : isConnecting
                                  ? PersiaColors.syncSlate
                                  : PersiaColors.dangerRed;

                          return Stack(
                            fit: StackFit.expand,
                            children: [
                              CustomPaint(
                                painter: _VectorWorldMapPainter(
                                  focusLon: animLon,
                                  focusLat: animLat,
                                  zoom: animZoom,
                                  anchorX: anchorX,
                                  anchorY: anchorY,
                                  phase: widget.phase,
                                  hubCoords: hubCoords,
                                  originCoord: _kDefaultOrigin,
                                  targetCoord: target,
                                  pulseProgress: t,
                                  reducedMotion: PersiaMotion.isReduced(context),
                                ),
                              ),
                              // Centered Live Pulsing Beacon at the exact focal anchor
                              Positioned(
                                left: anchorX - 28,
                                top: anchorY - 28,
                                width: 56,
                                height: 56,
                                child: IgnorePointer(
                                  child: Stack(
                                    alignment: Alignment.center,
                                    children: [
                                      if (!PersiaMotion.isReduced(context))
                                        Transform.scale(
                                          scale: 0.55 + t * 0.95,
                                          child: Opacity(
                                            opacity: (1.0 - t) * 0.45,
                                            child: Container(
                                              width: 48,
                                              height: 48,
                                              decoration: BoxDecoration(
                                                shape: BoxShape.circle,
                                                color: ringColor,
                                              ),
                                            ),
                                          ),
                                        ),
                                      Container(
                                        width: 30,
                                        height: 30,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: ringColor.withValues(
                                            alpha: 0.28,
                                          ),
                                        ),
                                      ),
                                      Container(
                                        width: 18,
                                        height: 18,
                                        alignment: Alignment.center,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: Colors.white,
                                          boxShadow: [
                                            BoxShadow(
                                              color: ringColor.withValues(
                                                alpha: 0.78,
                                              ),
                                              blurRadius: 18,
                                            ),
                                          ],
                                        ),
                                        child: Container(
                                          width: 9,
                                          height: 9,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: dotColor,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          );
                        },
                      );
                    },
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}

class _VectorWorldMapPainter extends CustomPainter {
  final double focusLon;
  final double focusLat;
  final double zoom;
  final double anchorX;
  final double anchorY;
  final VpnConnectionPhase phase;
  final List<_GeoCoord> hubCoords;
  final _GeoCoord originCoord;
  final _GeoCoord targetCoord;
  final double pulseProgress;
  final bool reducedMotion;

  _VectorWorldMapPainter({
    required this.focusLon,
    required this.focusLat,
    required this.zoom,
    required this.anchorX,
    required this.anchorY,
    required this.phase,
    required this.hubCoords,
    required this.originCoord,
    required this.targetCoord,
    required this.pulseProgress,
    required this.reducedMotion,
  });

  static const double _baseW = 960;
  static const double _baseH = 480;

  Offset _project(double lon, double lat) {
    final x = (lon + 180.0) / 360.0 * _baseW;
    final clampedLat = lat.clamp(-65.0, 82.0);
    final y = (85.0 - clampedLat) / 150.0 * _baseH;
    return Offset(x, y);
  }

  // Stylized crisp vector landmass polygons (lon, lat pairs) covering world continents
  static const List<List<List<double>>> _continents = [
    // North America
    [
      [-165, 65], [-140, 70], [-115, 70], [-92, 63], [-78, 62], [-64, 52],
      [-55, 47], [-70, 41], [-76, 35], [-81, 25], [-90, 29], [-97, 25],
      [-88, 16], [-80, 9], [-85, 11], [-95, 16], [-106, 22], [-117, 32],
      [-124, 42], [-132, 54], [-152, 60],
    ],
    // Greenland
    [
      [-52, 60], [-42, 66], [-22, 74], [-28, 81], [-50, 79], [-60, 72],
    ],
    // South America
    [
      [-80, 9], [-72, 11], [-60, 8], [-50, 2], [-35, -6], [-39, -18],
      [-48, -26], [-58, -36], [-66, -46], [-70, -54], [-75, -46],
      [-72, -32], [-71, -18], [-80, -4],
    ],
    // Europe (Mainland + Scandinavia)
    [
      [-9, 37], [-9, 43], [-2, 44], [-4, 48], [2, 51], [6, 53], [10, 54],
      [9, 58], [5, 61], [12, 66], [20, 70], [30, 70], [32, 65], [28, 60],
      [22, 60], [21, 55], [30, 54], [38, 56], [42, 48], [32, 46], [28, 41],
      [23, 37], [18, 40], [15, 38], [11, 44], [5, 43], [0, 39], [-5, 36],
    ],
    // United Kingdom & Ireland
    [
      [-6, 50], [-5, 55], [-3, 58], [1, 53], [1, 51],
    ],
    // Africa
    [
      [-17, 15], [-10, 35], [10, 37], [25, 32], [33, 31], [43, 12], [51, 11],
      [42, -2], [40, -14], [35, -24], [28, -33], [18, -34], [14, -22],
      [12, -6], [8, 4], [-8, 5], [-16, 11],
    ],
    // Middle East & Asia
    [
      [27, 41], [36, 42], [44, 41], [50, 39], [55, 38], [66, 37], [76, 40],
      [90, 48], [115, 53], [135, 55], [155, 62], [175, 66], [160, 70],
      [130, 72], [100, 74], [70, 70], [50, 66], [42, 56], [42, 48],
      [48, 30], [56, 26], [59, 22], [52, 16], [44, 13], [35, 29], [35, 36],
      [27, 37],
    ],
    // South & East Asia Extension (India, SE Asia, China)
    [
      [62, 25], [68, 24], [73, 18], [77, 8], [82, 16], [89, 22], [96, 16],
      [101, 6], [104, 1], [106, 10], [109, 20], [115, 22], [122, 31],
      [121, 39], [129, 36], [134, 44], [140, 52], [118, 52], [92, 47],
      [75, 38], [62, 34],
    ],
    // Japan
    [
      [130, 32], [136, 35], [141, 38], [144, 44], [140, 42], [136, 36],
    ],
    // Australia
    [
      [114, -22], [124, -16], [136, -12], [145, -16], [153, -28], [148, -38],
      [136, -35], [124, -33], [115, -34], [113, -26],
    ],
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final focusPt = _project(focusLon, focusLat);

    canvas.save();
    canvas.translate(anchorX - focusPt.dx * zoom, anchorY - focusPt.dy * zoom);
    canvas.scale(zoom, zoom);

    // Subtle Graticule Grid
    final gridPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.035)
      ..strokeWidth = 0.6 / zoom;
    for (int lon = -150; lon <= 150; lon += 30) {
      final top = _project(lon.toDouble(), 80);
      final bot = _project(lon.toDouble(), -60);
      canvas.drawLine(top, bot, gridPaint);
    }
    for (int lat = -40; lat <= 60; lat += 20) {
      final left = _project(-180, lat.toDouble());
      final right = _project(180, lat.toDouble());
      canvas.drawLine(left, right, gridPaint);
    }

    // Continental Landmass Polygons
    final landFill = Paint()
      ..color = const Color(0xFF232A38)
      ..style = PaintingStyle.fill;
    final landStroke = Paint()
      ..color = const Color(0xFF353F54)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9 / zoom;

    for (final poly in _continents) {
      final path = Path();
      for (int i = 0; i < poly.length; i++) {
        final pt = _project(poly[i][0], poly[i][1]);
        if (i == 0) {
          path.moveTo(pt.dx, pt.dy);
        } else {
          path.lineTo(pt.dx, pt.dy);
        }
      }
      path.close();
      canvas.drawPath(path, landFill);
      canvas.drawPath(path, landStroke);
    }

    // Active Location Highlight Glow Ring on Map Surface
    final activePt = _project(targetCoord.lon, targetCoord.lat);
    final isConnected = phase == VpnConnectionPhase.connected;
    final isConnecting = phase == VpnConnectionPhase.connecting;
    final zoneColor = isConnected
        ? PersiaColors.emeraldBright
        : isConnecting
            ? PersiaColors.lightSky
            : PersiaColors.dangerSoft;

    canvas.drawCircle(
      activePt,
      26 / zoom,
      Paint()..color = zoneColor.withValues(alpha: 0.14),
    );
    canvas.drawCircle(
      activePt,
      26 / zoom,
      Paint()
        ..color = zoneColor.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1 / zoom,
    );

    // Luminous Server Hub Dots for Real Server Countries
    final hubHaloPaint = Paint()
      ..color = PersiaColors.lightSky.withValues(alpha: 0.22);
    final hubCorePaint = Paint()
      ..color = const Color(0xFFE2EEFF).withValues(alpha: 0.88);
    for (final hub in hubCoords) {
      final pt = _project(hub.lon, hub.lat);
      canvas.drawCircle(pt, 5.5 / zoom, hubHaloPaint);
      canvas.drawCircle(pt, 2.3 / zoom, hubCorePaint);
    }

    // Continuous Luminous Tunnel Arc when Connected or Connecting
    if (isConnected || isConnecting) {
      final origPt = _project(originCoord.lon, originCoord.lat);
      final dx = activePt.dx - origPt.dx;
      final dy = activePt.dy - origPt.dy;
      final dist = math.sqrt(dx * dx + dy * dy);
      if (dist > 6) {
        final mid = Offset(
          (origPt.dx + activePt.dx) / 2,
          (origPt.dy + activePt.dy) / 2 - math.min(48.0, dist * 0.24),
        );
        final arcPath = Path()
          ..moveTo(origPt.dx, origPt.dy)
          ..quadraticBezierTo(mid.dx, mid.dy, activePt.dx, activePt.dy);

        // Outer soft glow
        canvas.drawPath(
          arcPath,
          Paint()
            ..color = (isConnected
                    ? PersiaColors.emeraldBright
                    : PersiaColors.lightSky)
                .withValues(alpha: 0.24)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 6.0 / zoom
            ..strokeCap = StrokeCap.round,
        );

        // Inner luminous route beam
        canvas.drawPath(
          arcPath,
          Paint()
            ..shader = LinearGradient(
              colors: isConnected
                  ? const [
                      Color(0x3338BDF8),
                      PersiaColors.skyAccent,
                      PersiaColors.emeraldBright,
                    ]
                  : const [
                      Color(0x2294A3B8),
                      Color(0x9994A3B8),
                      PersiaColors.lightSky,
                    ],
            ).createShader(Rect.fromPoints(origPt, activePt))
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.2 / zoom
            ..strokeCap = StrokeCap.round,
        );

        // Origin anchor dot
        canvas.drawCircle(
          origPt,
          3.2 / zoom,
          Paint()..color = PersiaColors.skyAccent.withValues(alpha: 0.85),
        );

        // Animated flowing packet pulse along the encrypted Bezier arc
        if (isConnected && !reducedMotion) {
          final t = Curves.easeInOutCubic.transform(pulseProgress);
          final inv = 1.0 - t;
          final px = inv * inv * origPt.dx +
              2 * inv * t * mid.dx +
              t * t * activePt.dx;
          final py = inv * inv * origPt.dy +
              2 * inv * t * mid.dy +
              t * t * activePt.dy;
          final packetPos = Offset(px, py);
          canvas.drawCircle(
            packetPos,
            7.0 / zoom,
            Paint()..color = PersiaColors.emeraldBright.withValues(alpha: 0.34),
          );
          canvas.drawCircle(
            packetPos,
            2.9 / zoom,
            Paint()..color = Colors.white.withValues(alpha: 0.96),
          );
        }
      }
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _VectorWorldMapPainter oldDelegate) =>
      oldDelegate.focusLon != focusLon ||
      oldDelegate.focusLat != focusLat ||
      oldDelegate.zoom != zoom ||
      oldDelegate.anchorX != anchorX ||
      oldDelegate.anchorY != anchorY ||
      oldDelegate.phase != phase ||
      oldDelegate.hubCoords.length != hubCoords.length ||
      oldDelegate.pulseProgress != pulseProgress ||
      oldDelegate.reducedMotion != reducedMotion;
}
