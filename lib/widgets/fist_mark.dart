import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';

/// "Yumruk" (docs/logo/yumruk.svg): antrenman ve sparring'in boş ekranlarında
/// ve "Eline sağlık!" kartında kullanılır. Kodla çizilir, dosya veya paket yok.
class FistMark extends StatelessWidget {
  const FistMark({super.key, required this.height});

  final double height;

  @override
  Widget build(BuildContext context) {
    // Süs: anlamı yanındaki yazı taşır.
    return ExcludeSemantics(
      child: CustomPaint(
        size: Size(height * _bounds.width / _bounds.height, height),
        painter: const _FistPainter(),
      ),
    );
  }
}

/// Yumruğun 100×100'lük çizimde kapladığı alan (çizgi kalınlığı dahil).
const _bounds = Rect.fromLTRB(15.5, 16, 85.5, 93);

class _FistPainter extends CustomPainter {
  const _FistPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..scale(size.width / _bounds.width, size.height / _bounds.height)
      ..translate(-_bounds.left, -_bounds.top);

    final red = Paint()..color = AppColors.accent;
    // Elin üstü.
    canvas.drawPath(
      Path()
        ..moveTo(17, 40)
        ..quadraticBezierTo(17, 17, 38, 16)
        ..lineTo(64, 16)
        ..quadraticBezierTo(84, 17, 84, 40)
        ..lineTo(84, 52)
        ..lineTo(17, 52)
        ..close(),
      red,
    );
    // Bilek ve bandaj çizgisi.
    canvas.drawPath(
      Path()
        ..moveTo(29, 66)
        ..lineTo(74, 66)
        ..lineTo(72, 90)
        ..quadraticBezierTo(50, 95, 31, 90)
        ..close(),
      red,
    );
    canvas.drawPath(
      Path()
        ..moveTo(30, 80)
        ..quadraticBezierTo(51, 85, 73, 80),
      _outline(3),
    );
    // Dört parmak, sonra üstlerine başparmak.
    for (final (x, y, h) in const [
      (17.0, 36.0, 29.0),
      (34.0, 33.0, 34.0),
      (51.0, 33.0, 34.0),
      (68.0, 36.0, 29.0),
    ]) {
      _finger(canvas, Rect.fromLTWH(x, y, 16, h), 7, 2.4);
    }
    canvas
      ..save()
      ..translate(43, 64)
      ..rotate(-6 * math.pi / 180)
      ..translate(-43, -64);
    _finger(canvas, const Rect.fromLTWH(22, 56, 42, 17), 8.5, 3);
    canvas.restore();
  }

  void _finger(Canvas canvas, Rect rect, double radius, double stroke) {
    final shape = RRect.fromRectAndRadius(rect, Radius.circular(radius));
    canvas
      ..drawRRect(shape, Paint()..color = Colors.white)
      ..drawRRect(shape, _outline(stroke));
  }

  Paint _outline(double width) => Paint()
    ..color = AppColors.background
    ..style = PaintingStyle.stroke
    ..strokeWidth = width;

  @override
  bool shouldRepaint(_FistPainter old) => false;
}
