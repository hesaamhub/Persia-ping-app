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
          painter: _RibbonPMarkPainter(),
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
          painter: _RibbonPMarkPainter(),
        ),
      ),
    );
  }
}

class _RibbonPMarkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final rect = Offset.zero & size;

    // Keep the Android mark path in lockstep with PersiaLogoMark in the web preview.
    final ribbonPath = Path()
      ..moveTo(w * 0.13, h * 0.77)
      ..quadraticBezierTo(w * 0.11, h * 0.77, w * 0.125, h * 0.71)
      ..lineTo(w * 0.215, h * 0.36)
      ..quadraticBezierTo(w * 0.23, h * 0.30, w * 0.295, h * 0.30)
      ..lineTo(w * 0.365, h * 0.30)
      ..quadraticBezierTo(w * 0.435, h * 0.30, w * 0.455, h * 0.375)
      ..lineTo(w * 0.478, h * 0.465)
      ..quadraticBezierTo(w * 0.492, h * 0.515, w * 0.545, h * 0.515)
      ..lineTo(w * 0.675, h * 0.515)
      ..cubicTo(w * 0.735, h * 0.515, w * 0.765, h * 0.475, w * 0.765, h * 0.425)
      ..cubicTo(w * 0.765, h * 0.375, w * 0.735, h * 0.34, w * 0.675, h * 0.34)
      ..lineTo(w * 0.545, h * 0.34)
      ..quadraticBezierTo(w * 0.505, h * 0.34, w * 0.49, h * 0.30)
      ..lineTo(w * 0.46, h * 0.22)
      ..quadraticBezierTo(w * 0.45, h * 0.195, w * 0.485, h * 0.195)
      ..lineTo(w * 0.69, h * 0.195)
      ..cubicTo(w * 0.84, h * 0.195, w * 0.905, h * 0.29, w * 0.905, h * 0.425)
      ..cubicTo(w * 0.905, h * 0.565, w * 0.825, h * 0.66, w * 0.675, h * 0.66)
      ..lineTo(w * 0.515, h * 0.66)
      ..quadraticBezierTo(w * 0.42, h * 0.66, w * 0.395, h * 0.565)
      ..lineTo(w * 0.375, h * 0.485)
      ..quadraticBezierTo(w * 0.365, h * 0.445, w * 0.342, h * 0.445)
      ..quadraticBezierTo(w * 0.322, h * 0.445, w * 0.312, h * 0.485)
      ..lineTo(w * 0.255, h * 0.72)
      ..quadraticBezierTo(w * 0.242, h * 0.77, w * 0.19, h * 0.77)
      ..close();

    final markPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color(0xFF0D52DF),
          Color(0xFF1F83FF),
          Color(0xFF55B9FF),
        ],
      ).createShader(rect)
      ..style = PaintingStyle.fill;
    canvas.drawPath(ribbonPath, markPaint);
  }

  @override
  bool shouldRepaint(covariant _RibbonPMarkPainter oldDelegate) => false;
}
