import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';

/// Durum renkleri (docs/05 "Renk dili"): kırmızı sorun, sarı dikkat, yeşil iyi.
enum StatusTone {
  danger(AppColors.accent),
  warning(AppColors.warning),
  success(AppColors.success);

  const StatusTone(this.color);

  /// Halka, vücut işareti ve çizginin rengi.
  final Color color;

  /// Etiketin zemin ve yazı rengi; iki temada da okunur kontrastta.
  (Color, Color) tag(Brightness brightness) => switch ((this, brightness)) {
    (danger, Brightness.dark) => (
      const Color(0xFF43191D),
      const Color(0xFFFF8E90),
    ),
    (warning, Brightness.dark) => (
      const Color(0xFF40300E),
      const Color(0xFFFFC654),
    ),
    (success, Brightness.dark) => (
      const Color(0xFF143524),
      const Color(0xFF6BE0A2),
    ),
    (danger, Brightness.light) => (
      const Color(0xFFFCE4E4),
      const Color(0xFF9B1C1F),
    ),
    (warning, Brightness.light) => (
      const Color(0xFFFDF0D5),
      const Color(0xFF744C00),
    ),
    (success, Brightness.light) => (
      const Color(0xFFDDF5E7),
      const Color(0xFF13613A),
    ),
  };
}

/// Simge ve yazıdan oluşan renkli etiket (renk tek başına anlam taşımaz).
class StatusTag extends StatelessWidget {
  const StatusTag({
    super.key,
    required this.tone,
    required this.icon,
    required this.label,
  });

  final StatusTone tone;
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = tone.tag(Theme.of(context).brightness);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: foreground),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              style: Theme.of(context).textTheme.labelMedium
                  ?.copyWith(color: foreground),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
