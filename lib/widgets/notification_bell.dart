import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../providers/notification_provider.dart';
import '../repositories/notification_repository.dart';

/// Üst çubuktaki zil: okunmamış bildirim sayısını gösterir, S09'u açar.
class NotificationBell extends ConsumerWidget {
  const NotificationBell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Sayaç yüklenemezse zil yine çalışır; liste hatayı kendisi gösterir.
    final unread = ref.watch(unreadCountProvider).value ?? 0;

    return IconButton(
      tooltip: 'Bildirimler',
      onPressed: () => context.push('/notifications'),
      icon: Badge(
        isLabelVisible: unread > 0,
        label: Text(unread >= unreadScanLimit ? '99+' : '$unread'),
        child: const Icon(Icons.notifications_outlined),
      ),
    );
  }
}
