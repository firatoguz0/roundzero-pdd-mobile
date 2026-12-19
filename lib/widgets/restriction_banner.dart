import 'package:flutter/material.dart';

import '../models/fight_camp.dart' show formatDate;
import '../models/sparring.dart';

/// Aktif bayrağın uyarı kartı: sparring formunda ve dövüşçü ana sayfasında.
/// Yalnız herkese açık bilgiyi gösterir (tıbbi detay yok).
class RestrictionBanner extends StatelessWidget {
  const RestrictionBanner(
    this.restriction, {
    super.key,
    required this.title,
    this.onTap,
  });

  final Restriction restriction;
  final String title;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = TextStyle(color: colors.onErrorContainer);
    final ends = restriction.endsOn;
    final details = [
      ?restriction.publicNote,
      if (ends != null) 'Son gün: ${formatDate(ends)}',
    ];
    return Card(
      color: colors.errorContainer,
      child: ListTile(
        leading: Icon(
          restriction.level == noSparring ? Icons.block : Icons.warning_amber,
          color: colors.onErrorContainer,
        ),
        title: Text(title, style: text),
        subtitle: details.isEmpty
            ? null
            : Text(details.join('\n'), style: text),
        onTap: onTap,
      ),
    );
  }
}
