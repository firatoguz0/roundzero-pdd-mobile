import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'dashboard_card.dart';

/// Ana sayfa listelerinde gösterilen en çok satır; gerisi "Tümü ›" ile açılır.
const homeListLimit = 5;

/// Yenileme sırasında hata olsa da yenileme göstergesi kapansın; hatayı kartlar
/// kendisi gösterir.
Future<void> settleAll(Iterable<Future<Object?>> futures) => Future.wait([
  for (final f in futures) f.then<void>((_) {}, onError: (_) {}),
]);

/// Boş liste kartı gizlenir; yüklenirken ve hatada kart görünür.
bool showsCard(AsyncValue<List<Object?>> value) =>
    value.hasError || !value.hasValue || value.requireValue.isNotEmpty;

/// Liste içeren ana sayfa kartı: başlıkta sayı, en çok [limit] satır ve
/// fazlası için "Tümü ›" ([onAll] verilmişse; verilmezse hepsi gösterilir).
class DashboardListCard<T> extends StatelessWidget {
  const DashboardListCard({
    super.key,
    required this.title,
    required this.value,
    required this.onRetry,
    required this.rowBuilder,
    required this.emptyMessage,
    this.onAll,
    this.showCount = true,
    this.alwaysShowAll = false,
    this.limit = homeListLimit,
  });

  final String title;
  final AsyncValue<List<T>> value;
  final VoidCallback onRetry;
  final Widget Function(BuildContext context, T item) rowBuilder;
  final String emptyMessage;
  final VoidCallback? onAll;
  final bool showCount;

  /// Satır sayısı sınırı aşılmasa da "Tümü ›" gösterilir (liste kesik gelir).
  final bool alwaysShowAll;
  final int limit;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final count = value.value?.length ?? 0;

    return DashboardCard<List<T>>(
      title: showCount && count > 0 ? '$title ($count)' : title,
      value: value,
      onRetry: onRetry,
      isEmpty: (list) => list.isEmpty,
      emptyMessage: emptyMessage,
      data: (list) {
        final shown = onAll == null ? list : list.take(limit).toList();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final item in shown) rowBuilder(context, item),
            if (onAll != null && (alwaysShowAll || list.length > limit))
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: onAll,
                  child: Text(
                    alwaysShowAll ? 'Tümü ›' : 'Tümü (${list.length}) ›',
                    style: text.labelLarge,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Listedeki bir satır: ad (veya başlık), altında ayrıntı; dokununca [onTap].
class DashboardRow extends StatelessWidget {
  const DashboardRow({
    super.key,
    required this.title,
    required this.onTap,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: text.titleSmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle!,
                      style: text.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, size: 20),
          ],
        ),
      ),
    );
  }
}
