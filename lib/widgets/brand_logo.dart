import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';

/// "Yandan sıfır" (docs/logo/yandan-sifir.svg): sekizgen kafes yandan
/// bakınca "0" olur. Dosya veya paket yok, kodla çizilir; her boyutta nettir.
class ZeroMark extends StatelessWidget {
  const ZeroMark({super.key, required this.height});

  final double height;

  @override
  Widget build(BuildContext context) {
    // Süs: ekran okuyucu yandaki "RoundZero" yazısını okur.
    return ExcludeSemantics(
      child: CustomPaint(
        size: Size(height * _bounds.width / _bounds.height, height),
        painter: _ZeroPainter(Theme.of(context).scaffoldBackgroundColor),
      ),
    );
  }
}

/// Logonun 100×100'lük çizimde kapladığı alan.
const _bounds = Rect.fromLTRB(19.9, 14, 83.1, 86);

/// Arkadaki sekizgen (yan yüz), ön halka, iç duvar ve delik. Üst üste çizilir.
const _side = [
  Offset(19.9, 35.1), Offset(33.4, 14), Offset(69.6, 14), Offset(83.1, 35.1),
  Offset(83.1, 64.9), Offset(69.6, 86), Offset(33.4, 86), Offset(19.9, 64.9), //
];
const _front = [
  Offset(19.9, 35.1), Offset(33.4, 14), Offset(52.6, 14), Offset(66.1, 35.1),
  Offset(66.1, 64.9), Offset(52.6, 86), Offset(33.4, 86), Offset(19.9, 64.9), //
];
const _inner = [
  Offset(31.5, 40.8), Offset(38.2, 27.8), Offset(47.8, 27.8),
  Offset(54.5, 40.8), Offset(54.5, 59.2), Offset(47.8, 72.2),
  Offset(38.2, 72.2), Offset(31.5, 59.2), //
];
const _hole = [
  Offset(48.5, 40.8), Offset(51.5, 35), Offset(54.5, 40.8),
  Offset(54.5, 59.2), Offset(51.5, 65), Offset(48.5, 59.2), //
];

class _ZeroPainter extends CustomPainter {
  const _ZeroPainter(this.background);

  /// Delikten görünen renk: ekranın zemini.
  final Color background;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..scale(size.width / _bounds.width, size.height / _bounds.height)
      ..translate(-_bounds.left, -_bounds.top);
    for (final (points, color) in [
      (_side, AppColors.logoSide),
      (_front, AppColors.accent),
      (_inner, AppColors.logoInner),
      (_hole, background),
    ]) {
      canvas.drawPath(Path()..addPolygon(points, true), Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(_ZeroPainter old) => old.background != background;
}

/// "Round" yazı renginde (koyu temada beyaz, açık temada koyu), "Zero" kırmızı.
class BrandName extends StatelessWidget {
  const BrandName({super.key, required this.fontSize});

  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Text.rich(
      TextSpan(
        text: 'Round',
        children: const [
          TextSpan(
            text: 'Zero',
            style: TextStyle(color: AppColors.accent),
          ),
        ],
      ),
      style: TextStyle(
        fontSize: fontSize,
        fontWeight: FontWeight.w700,
        color: dark ? Colors.white : AppColors.background,
      ),
    );
  }
}

/// Giriş (S02): ortada büyük logo, altında ad.
class BrandHeader extends StatelessWidget {
  const BrandHeader({super.key});

  @override
  Widget build(BuildContext context) => const Column(
    children: [
      ZeroMark(height: 104),
      SizedBox(height: 16),
      BrandName(fontSize: 36),
      SizedBox(height: 8),
    ],
  );
}

/// Kayıt (S03): form uzun olduğu için küçük logo, ad yanında.
class BrandHeaderSmall extends StatelessWidget {
  const BrandHeaderSmall({super.key});

  @override
  Widget build(BuildContext context) => const Row(
    children: [
      ZeroMark(height: 36),
      SizedBox(width: 10),
      Flexible(child: BrandName(fontSize: 22)),
    ],
  );
}
