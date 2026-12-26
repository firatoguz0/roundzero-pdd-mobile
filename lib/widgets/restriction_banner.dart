import 'package:flutter/material.dart';

import '../models/fight_camp.dart' show formatDate;
import '../models/sparring.dart';
import 'status_tag.dart';

/// Aktif bayrağın uyarı kartı: sparring formunda, dövüşçü ana sayfasında
/// ve dövüşçü detayında.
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
    final banned = restriction.level == noSparring;
    final (
      background,
      foreground,
    ) = (banned ? StatusTone.danger : StatusTone.warning).tag(
      Theme.of(context).brightness,
    );
    final text = TextStyle(color: foreground);
    final ends = restriction.endsOn;
    final details = [
      ?restriction.publicNote,
      if (ends != null) 'Son gün: ${formatDate(ends)}',
    ];
    return Card(
      color: background,
      child: ListTile(
        leading: Icon(
          banned ? Icons.block : Icons.warning_amber,
          color: foreground,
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
