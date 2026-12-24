import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/errors/app_failure.dart';
import 'empty_state.dart';
import 'error_state.dart';

/// Her listenin dört durumunu tek yerden çizer:
/// yükleniyor, hata, boş, veri.
class AsyncView<T> extends StatelessWidget {
  const AsyncView({
    super.key,
    required this.value,
    required this.data,
    this.isEmpty,
    this.emptyMessage = 'Henüz kayıt yok.',
    this.empty,
    this.onRetry,
    this.onAdd,
  });

  final AsyncValue<T> value;
  final Widget Function(T data) data;
  final bool Function(T data)? isEmpty;
  final String emptyMessage;

  /// Verilirse [emptyMessage] yerine bu gösterilir.
  final Widget? empty;
  final VoidCallback? onRetry;
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    return value.when(
      loading: () => const _Skeleton(),
      error: (error, _) =>
          ErrorState(message: AppFailure.from(error).message, onRetry: onRetry),
      data: (result) => (isEmpty?.call(result) ?? false)
          ? empty ?? EmptyState(message: emptyMessage, onAdd: onAdd)
          : data(result),
    );
  }
}

/// Yükleniyor durumunda gösterilen iskelet kartlar.
class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Yükleniyor',
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: const [
          Card(child: SizedBox(height: 72)),
          Card(child: SizedBox(height: 72)),
          Card(child: SizedBox(height: 72)),
        ],
      ),
    );
  }
}
