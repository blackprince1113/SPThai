import 'package:flutter/material.dart';

class GoogleLogoWidget extends StatelessWidget {
  final double size;

  const GoogleLogoWidget({super.key, this.size = 24.0});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _OfficialGoogleLogoPainter()),
    );
  }
}

class _OfficialGoogleLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final double s = size.width / 24.0;

    final Paint bluePaint = Paint()
      ..color = const Color(0xFF4285F4)
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    final Path bluePath = Path()
      ..moveTo(22.56 * s, 12.25 * s)
      ..cubicTo(
        22.56 * s,
        11.47 * s,
        22.49 * s,
        10.72 * s,
        22.36 * s,
        10.00 * s,
      )
      ..lineTo(12.00 * s, 10.00 * s)
      ..lineTo(12.00 * s, 14.26 * s)
      ..lineTo(17.92 * s, 14.26 * s)
      ..cubicTo(
        17.66 * s,
        15.63 * s,
        16.88 * s,
        16.79 * s,
        15.71 * s,
        17.57 * s,
      )
      ..lineTo(15.71 * s, 20.34 * s)
      ..lineTo(19.28 * s, 20.34 * s)
      ..cubicTo(
        21.36 * s,
        18.42 * s,
        22.56 * s,
        15.60 * s,
        22.56 * s,
        12.25 * s,
      )
      ..close();
    canvas.drawPath(bluePath, bluePaint);

    final Paint greenPaint = Paint()
      ..color = const Color(0xFF34A853)
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    final Path greenPath = Path()
      ..moveTo(12.00 * s, 23.00 * s)
      ..cubicTo(
        14.97 * s,
        23.00 * s,
        17.46 * s,
        22.02 * s,
        19.28 * s,
        20.34 * s,
      )
      ..lineTo(15.71 * s, 17.57 * s)
      ..cubicTo(
        14.73 * s,
        18.23 * s,
        13.48 * s,
        18.63 * s,
        12.00 * s,
        18.63 * s,
      )
      ..cubicTo(9.14 * s, 18.63 * s, 6.71 * s, 16.70 * s, 5.84 * s, 14.10 * s)
      ..lineTo(2.18 * s, 14.10 * s)
      ..lineTo(2.18 * s, 16.94 * s)
      ..cubicTo(3.99 * s, 20.53 * s, 7.70 * s, 23.00 * s, 12.00 * s, 23.00 * s)
      ..close();
    canvas.drawPath(greenPath, greenPaint);

    final Paint yellowPaint = Paint()
      ..color = const Color(0xFFFBBC05)
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    final Path yellowPath = Path()
      ..moveTo(5.84 * s, 14.10 * s)
      ..cubicTo(5.62 * s, 13.44 * s, 5.49 * s, 12.74 * s, 5.49 * s, 12.00 * s)
      ..cubicTo(5.49 * s, 11.26 * s, 5.62 * s, 10.56 * s, 5.84 * s, 9.90 * s)
      ..lineTo(5.84 * s, 7.06 * s)
      ..lineTo(2.18 * s, 7.06 * s)
      ..cubicTo(1.43 * s, 8.55 * s, 1.00 * s, 10.22 * s, 1.00 * s, 12.00 * s)
      ..cubicTo(1.00 * s, 13.78 * s, 1.43 * s, 15.45 * s, 2.18 * s, 16.94 * s)
      ..lineTo(5.84 * s, 14.10 * s)
      ..close();
    canvas.drawPath(yellowPath, yellowPaint);

    final Paint redPaint = Paint()
      ..color = const Color(0xFFEA4335)
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    final Path redPath = Path()
      ..moveTo(12.00 * s, 5.38 * s)
      ..cubicTo(13.62 * s, 5.38 * s, 15.06 * s, 5.94 * s, 16.21 * s, 7.02 * s)
      ..lineTo(19.36 * s, 3.87 * s)
      ..cubicTo(17.45 * s, 2.09 * s, 14.97 * s, 1.00 * s, 12.00 * s, 1.00 * s)
      ..cubicTo(7.70 * s, 1.00 * s, 3.99 * s, 3.47 * s, 2.18 * s, 7.06 * s)
      ..lineTo(5.84 * s, 9.90 * s)
      ..cubicTo(6.71 * s, 7.30 * s, 9.14 * s, 5.38 * s, 12.00 * s, 5.38 * s)
      ..close();
    canvas.drawPath(redPath, redPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
