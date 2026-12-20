import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_failure.dart';

/// Ana sayfa kartı. Her kartın kendi yükleme durumu vardır: iskelet, "kayıt
/// yok" metni veya hata + "Tekrar dene" (docs/modules/dashboard.md, bölüm 4).
class DashboardCard<T> extends StatelessWidget {
  const DashboardCard({
    super.key,
    required this.value,
    required this.data,
    required this.onRetry,
    this.title,
    this.isEmpty,
    this.emptyMessage = 'Kayıt yok.',
    this.onTap,
  });

  final String? title;
  final AsyncValue<T> value;
  final Widget Function(T data) data;
  final VoidCallback onRetry;
  final bool Function(T data)? isEmpty;
  final String emptyMessage;

  /// Verilirse kartın tamamı dokunulabilir (ilgili ekranı açar).
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    final body = value.when(
      loading: () => Semantics(
        label: 'Yükleniyor',
        child: Container(
          height: 40,
          decoration: BoxDecoration(
            color: colors.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(8),
          ),
        ),
      ),
      error: (error, _) => Row(
        children: [
          Expanded(child: Text(AppFailure.from(error).message)),
          TextButton(onPressed: onRetry, child: const Text('Tekrar dene')),
        ],
      ),
      data: (result) => (isEmpty?.call(result) ?? false)
          ? Text(
              emptyMessage,
              style: text.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
            )
          : data(result),
    );

    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        // Hata ve yükleme sırasında kartın kendisi değil yalnız düğme çalışır.
        onTap: value.hasValue ? onTap : null,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (title != null) ...[
                Text(title!, style: text.titleSmall),
                const SizedBox(height: 8),
              ],
              body,
            ],
          ),
        ),
      ),
    );
  }
}
