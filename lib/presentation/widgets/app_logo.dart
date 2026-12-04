import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

/// Logo SodiScan: kristal garam (natrium) di dalam sudut bingkai pemindai (scan).
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 38});

  final double size;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          gradient: AppColors.logoGradient,
          borderRadius: BorderRadius.circular(size * 0.3),
          boxShadow: const [
            BoxShadow(color: Color(0x990D1F3F), blurRadius: 14, offset: Offset(0, 6), spreadRadius: -6),
          ],
        ),
        alignment: Alignment.center,
        child: CustomPaint(size: Size.square(size * 0.66), painter: _LogoPainter()),
      ),
    );
  }
}

class _LogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // Semua koordinat dalam kotak 24 x 24 lalu diskalakan.
    canvas.scale(size.width / 24, size.height / 24);

    final stroke = Paint()
      ..color = Colors.white.withValues(alpha: 0.92)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.9
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    const r = Radius.circular(2.5);

    canvas.drawPath(
      Path()
        ..moveTo(3, 8)
        ..lineTo(3, 5.5)
        ..arcToPoint(const Offset(5.5, 3), radius: r)
        ..lineTo(8, 3),
      stroke,
    );
    canvas.drawPath(
      Path()
        ..moveTo(16, 3)
        ..lineTo(18.5, 3)
        ..arcToPoint(const Offset(21, 5.5), radius: r)
        ..lineTo(21, 8),
      stroke,
    );
    canvas.drawPath(
      Path()
        ..moveTo(21, 16)
        ..lineTo(21, 18.5)
        ..arcToPoint(const Offset(18.5, 21), radius: r)
        ..lineTo(16, 21),
      stroke,
    );
    canvas.drawPath(
      Path()
        ..moveTo(8, 21)
        ..lineTo(5.5, 21)
        ..arcToPoint(const Offset(3, 18.5), radius: r)
        ..lineTo(3, 16),
      stroke,
    );

    Path face(List<Offset> points) => Path()..addPolygon(points, true);
    canvas.drawPath(
      face(const [Offset(12, 7.2), Offset(16.2, 9.6), Offset(12, 12), Offset(7.8, 9.6)]),
      Paint()..color = const Color(0xFFB8F2D3),
    );
    canvas.drawPath(
      face(const [Offset(7.8, 9.6), Offset(12, 12), Offset(12, 16.8), Offset(7.8, 14.4)]),
      Paint()..color = const Color(0xFF5FD99A),
    );
    canvas.drawPath(
      face(const [Offset(16.2, 9.6), Offset(12, 12), Offset(12, 16.8), Offset(16.2, 14.4)]),
      Paint()..color = const Color(0xFF1FA463),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
