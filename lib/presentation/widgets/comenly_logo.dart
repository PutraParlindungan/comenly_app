import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_colors.dart';

/// Vector brand mark for Comenly using the 1B-2 "Organic Curve Tail" Open Speech C
/// geometry over a Sky Coastal gradient squircle.
class ComenlyLogo extends StatelessWidget {
  const ComenlyLogo({
    super.key,
    this.size = 30,
  });

  final double size;

  @override
  Widget build(BuildContext context) {
    final radius = size * (16 / 64);

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.accentGradientStart,
            AppColors.accentGradientEnd,
          ],
        ),
        borderRadius: BorderRadius.circular(radius),
      ),
      child: CustomPaint(
        painter: const _OpenSpeechCPainter(),
      ),
    );
  }
}

class _OpenSpeechCPainter extends CustomPainter {
  const _OpenSpeechCPainter();

  @override
  void paint(Canvas canvas, Size size) {
    // Coordinates authored on a 64x64 viewBox (Variant 1B-2: Organic Curve Tail).
    final sx = size.width / 64.0;
    final sy = size.height / 64.0;

    final path = Path()
      ..moveTo(45.2 * sx, 21.2 * sy)
      ..cubicTo(42.0 * sx, 17.0 * sy, 37.2 * sx, 15.0 * sy, 31.8 * sx, 15.0 * sy)
      ..cubicTo(21.8 * sx, 15.0 * sy, 15.2 * sx, 22.0 * sy, 15.2 * sx, 31.4 * sy)
      ..cubicTo(15.2 * sx, 35.2 * sy, 16.4 * sx, 38.4 * sy, 18.2 * sx, 41.0 * sy)
      ..cubicTo(19.4 * sx, 42.8 * sy, 18.2 * sx, 45.5 * sy, 16.2 * sx, 47.8 * sy)
      ..cubicTo(19.8 * sx, 47.8 * sy, 23.2 * sx, 46.7 * sy, 25.6 * sx, 45.8 * sy)
      ..cubicTo(27.6 * sx, 46.6 * sy, 29.6 * sx, 47.0 * sy, 31.8 * sx, 47.0 * sy)
      ..cubicTo(37.2 * sx, 47.0 * sy, 42.0 * sx, 45.0 * sy, 45.2 * sx, 40.8 * sy);

    final paint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6.8 * ((sx + sy) / 2.0)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
