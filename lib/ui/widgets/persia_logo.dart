import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';

enum PersiaLogoVariant {
  icon,
  mark,
}

/// Persia Ping brand mark matching the preview's slanted geometric ribbon-P.
/// - [PersiaLogoVariant.icon]: luminous white-to-sky squircle container + sapphire ribbon-P.
/// - [PersiaLogoVariant.mark]: standalone sapphire ribbon-P for detached bottom-nav orb.
class PersiaLogo extends StatelessWidget {
  final double size;
  final PersiaLogoVariant variant;

  const PersiaLogo({
    super.key,
    this.size = 56,
    this.variant = PersiaLogoVariant.icon,
  });

  @override
  Widget build(BuildContext context) {
    if (variant == PersiaLogoVariant.mark) {
      return SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _RibbonPMarkPainter(onLightSurface: true),
        ),
      );
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.28),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFFFFFFF),
            Color(0xFFEDF5FF),
            Color(0xFFD6E9FF),
          ],
        ),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.92),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: PersiaColors.primaryBlue.withValues(alpha: 0.24),
            blurRadius: size * 0.34,
            offset: Offset(0, size * 0.14),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.all(size * 0.14),
        child: CustomPaint(
          painter: _RibbonPMarkPainter(onLightSurface: true),
        ),
      ),
    );
  }
}

class _RibbonPMarkPainter extends CustomPainter {
  final bool onLightSurface;
  _RibbonPMarkPainter({required this.onLightSurface});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final rect = Offset.zero & size;

    // Slanted vertical sapphire stem
    final stemPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color(0xFF0E47C5),
          PersiaColors.primaryBlue,
          PersiaColors.skyAccent,
        ],
      ).createShader(rect)
      ..style = PaintingStyle.fill;

    final stemPath = Path()
      ..moveTo(w * 0.26, h * 0.14)
      ..lineTo(w * 0.45, h * 0.14)
      ..lineTo(w * 0.36, h * 0.86)
      ..lineTo(w * 0.17, h * 0.86)
      ..close();
    canvas.drawPath(stemPath, stemPaint);

    // Sweeping ribbon loop of P
    final loopPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          PersiaColors.vibrantBlue,
          PersiaColors.skyAccent,
          Color(0xFF60C3FF),
        ],
      ).createShader(rect)
      ..style = PaintingStyle.fill;

    final loopPath = Path()
      ..moveTo(w * 0.36, h * 0.14)
      ..lineTo(w * 0.62, h * 0.14)
      ..cubicTo(w * 0.86, h * 0.14, w * 0.88, h * 0.57, w * 0.59, h * 0.57)
      ..lineTo(w * 0.38, h * 0.57)
      ..lineTo(w * 0.40, h * 0.41)
      ..lineTo(w * 0.56, h * 0.41)
      ..cubicTo(w * 0.67, h * 0.41, w * 0.68, h * 0.29, w * 0.57, h * 0.29)
      ..lineTo(w * 0.34, h * 0.29)
      ..close();
    canvas.drawPath(loopPath, loopPaint);

    // Specular sky highlight along top arc
    final highlightPaint = Paint()
      ..color = (onLightSurface ? Colors.white : const Color(0xFF93D5FF))
          .withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.045
      ..strokeCap = StrokeCap.round;

    final arcPath = Path()
      ..moveTo(w * 0.42, h * 0.20)
      ..lineTo(w * 0.60, h * 0.20)
      ..cubicTo(w * 0.72, h * 0.20, w * 0.76, h * 0.29, w * 0.74, h * 0.37);
    canvas.drawPath(arcPath, highlightPaint);
  }

  @override
  bool shouldRepaint(covariant _RibbonPMarkPainter oldDelegate) =>
      oldDelegate.onLightSurface != onLightSurface;
}
