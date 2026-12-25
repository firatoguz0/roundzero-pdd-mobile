import 'package:flutter/material.dart';

import '../../../models/dashboard.dart';
import '../../../widgets/status_tag.dart';

/// Haritanın yanındaki listede en çok bölge ve bölge başına en çok kişi.
const bodyRegionLimit = 4;
const bodyMarkLimit = 3;

/// Bölgenin çizimdeki yeri (118 × 216'lık alanda). Kayıtta sağ/sol bilgisi
/// yoktur, her bölgenin tek işareti vardır. Burada olmayan bölge ("Diğer")
/// yalnız listede yazar.
const _positions = <String, Offset>{
  'Baş/Yüz': Offset(59, 14),
  'Boyun': Offset(59, 38),
  'Omuz': Offset(82, 54),
  'Dirsek': Offset(22, 88),
  'El/Bilek': Offset(102, 116),
  'Kaburga/Gövde': Offset(50, 70),
  'Bel/Sırt': Offset(59, 97),
  'Kalça/Kasık': Offset(70, 121),
  'Diz': Offset(45, 158),
  'Ayak/Bilek': Offset(43, 200),
};

/// Haritada yeri olan bölgeler (test, veritabanındaki adlarla karşılaştırır).
Iterable<String> get mappedBodyRegions => _positions.keys;

/// Ağrı ve sakatlık haritası: solda işaretli vücut, sağda bölge listesi. Kayıt
/// yoksa vücut yeşildir ve "Temiz" yazar.
class BodyMapView extends StatelessWidget {
  const BodyMapView({super.key, required this.regions});

  final List<BodyRegion> regions;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final muted = text.bodySmall?.copyWith(color: colors.onSurfaceVariant);
    final hidden = regions.length - bodyRegionLimit;

    return Row(
      children: [
        // Bilginin tamamı yandaki listede yazılıdır.
        ExcludeSemantics(
          child: CustomPaint(
            size: const Size(118, 216),
            painter: _BodyPainter(
              regions,
              body: regions.isEmpty
                  ? Color.alphaBlend(
                      StatusTone.success.color.withValues(alpha: 0.4),
                      Theme.of(context).cardTheme.color ?? colors.surface,
                    )
                  : colors.brightness == Brightness.dark
                  ? const Color(0xFF343B49)
                  : const Color(0xFFCBD1DC),
              textStyle: text.labelMedium ?? const TextStyle(),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (regions.isEmpty) ...[
                const StatusTag(
                  tone: StatusTone.success,
                  icon: Icons.check,
                  label: 'Temiz',
                ),
                const SizedBox(height: 6),
                Text('Yeni ağrı veya aktif sakatlık yok.', style: muted),
              ],
              for (final region in regions.take(bodyRegionLimit)) ...[
                StatusTag(
                  tone: region.hasNewPain
                      ? StatusTone.danger
                      : StatusTone.warning,
                  icon: region.hasNewPain ? Icons.bolt : Icons.healing,
                  label: '${region.name} · ${region.marks.length}',
                ),
                const SizedBox(height: 3),
                for (final mark in region.marks.take(bodyMarkLimit))
                  Text(
                    '${mark.fighterName}, ${mark.detail}',
                    style: muted,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                if (region.marks.length > bodyMarkLimit)
                  Text(
                    '+${region.marks.length - bodyMarkLimit} kayıt',
                    style: muted,
                  ),
                const SizedBox(height: 10),
              ],
              if (hidden > 0) Text('+$hidden bölge daha', style: muted),
            ],
          ),
        ),
      ],
    );
  }
}

class _BodyPainter extends CustomPainter {
  const _BodyPainter(
    this.regions, {
    required this.body,
    required this.textStyle,
  });

  final List<BodyRegion> regions;
  final Color body;
  final TextStyle textStyle;

  @override
  void paint(Canvas canvas, Size size) {
    final fill = Paint()..color = body;
    Paint limb(double width) => Paint()
      ..color = body
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    void line(List<Offset> points, double width) =>
        canvas.drawPath(Path()..addPolygon(points, false), limb(width));

    // Kollar, bacaklar, baş, boyun, gövde.
    line(const [Offset(36, 54), Offset(22, 88), Offset(16, 118)], 13);
    line(const [Offset(82, 54), Offset(96, 88), Offset(102, 118)], 13);
    line(const [Offset(49, 112), Offset(45, 158), Offset(43, 200)], 17);
    line(const [Offset(69, 112), Offset(73, 158), Offset(75, 200)], 17);
    canvas.drawCircle(const Offset(59, 19), 14, fill);
    canvas.drawRect(const Rect.fromLTWH(53, 30, 12, 14), fill);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(34, 42, 50, 76),
        const Radius.circular(15),
      ),
      fill,
    );

    for (final region in regions) {
      final at = _positions[region.name];
      if (at == null) continue;
      final tone = region.hasNewPain ? StatusTone.danger : StatusTone.warning;
      canvas.drawCircle(at, 11, Paint()..color = tone.color);
      final label = TextPainter(
        text: TextSpan(
          text: '${region.marks.length}',
          style: textStyle.copyWith(
            color: region.hasNewPain ? Colors.white : const Color(0xFF2B1D00),
            fontWeight: FontWeight.w600,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      label.paint(canvas, at - Offset(label.width / 2, label.height / 2));
      label.dispose();
    }
  }

  @override
  bool shouldRepaint(_BodyPainter old) => true;
}
