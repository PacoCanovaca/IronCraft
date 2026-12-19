import 'package:ironcraft/core/theme/app_tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Custom geometric brand mark for IronCraft: a beveled neon-green badge
/// framing a forged hexagonal iron weight plate with a central barbell pillar.
class IronCraftLogoMark extends StatelessWidget {
  const IronCraftLogoMark({super.key, this.size = 36});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('ironcraft_logo_mark'),
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF8EF44B), AppColors.brand, Color(0xFF54B81A)],
        ),
        borderRadius: BorderRadius.circular(size * 0.28),
        boxShadow: [
          BoxShadow(
            color: AppColors.brand.withValues(alpha: 0.30),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: CustomPaint(
        painter: _IronCraftMarkPainter(),
      ),
    );
  }
}

class _IronCraftMarkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;
    final cy = h / 2;

    // Forged hexagonal iron plate outline
    final hexPath = Path()
      ..moveTo(cx, h * 0.14)
      ..lineTo(w * 0.82, h * 0.32)
      ..lineTo(w * 0.82, h * 0.68)
      ..lineTo(cx, h * 0.86)
      ..lineTo(w * 0.18, h * 0.68)
      ..lineTo(w * 0.18, h * 0.32)
      ..close();

    final platePaint = Paint()
      ..color = AppColors.onBrand
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.085
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(hexPath, platePaint);

    // Central "I" barbell pillar with forged top/bottom flanges
    final fillPaint = Paint()
      ..color = AppColors.onBrand
      ..style = PaintingStyle.fill;

    // Top flange
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(cx, h * 0.34),
          width: w * 0.34,
          height: h * 0.095,
        ),
        Radius.circular(w * 0.03),
      ),
      fillPaint,
    );

    // Vertical shaft
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(cx, cy),
          width: w * 0.13,
          height: h * 0.36,
        ),
        Radius.circular(w * 0.03),
      ),
      fillPaint,
    );

    // Bottom flange
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(cx, h * 0.66),
          width: w * 0.34,
          height: h * 0.095,
        ),
        Radius.circular(w * 0.03),
      ),
      fillPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
