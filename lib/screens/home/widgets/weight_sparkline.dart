import 'package:flutter/material.dart';

import '../../../widgets/status_tag.dart';

/// Kilo uyarısı satırındaki küçük çizgi: son 7 günün sabah tartıları, son
/// tartı noktayla. Eksen yoktur; değer satırda yazılıdır.
class WeightSparkline extends StatelessWidget {
  const WeightSparkline({super.key, required this.kg});

  /// Eskiden yeniye.
  final List<double> kg;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      size: const Size(78, 30),
      painter: _LinePainter(kg, StatusTone.warning.color),
    ),
  );
}

class _LinePainter extends CustomPainter {
  const _LinePainter(this.kg, this.color);

  final List<double> kg;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (kg.isEmpty) return;
    const dot = 4.0;
    final low = kg.reduce((a, b) => a < b ? a : b);
    final high = kg.reduce((a, b) => a > b ? a : b);
    final area = (Offset.zero & size).deflate(dot);
    final points = [
      for (final (i, value) in kg.indexed)
        Offset(
          kg.length == 1
              ? area.right
              : area.left + area.width * i / (kg.length - 1),
          high == low
              ? area.center.dy
              : area.top + area.height * (high - value) / (high - low),
        ),
    ];
    canvas.drawPath(
      Path()..addPolygon(points, false),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawCircle(points.last, dot, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_LinePainter old) => true;
}
