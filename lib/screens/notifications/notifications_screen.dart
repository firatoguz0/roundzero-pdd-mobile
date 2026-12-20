import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/errors/app_failure.dart';
import '../../core/router/notification_route.dart';
import '../../models/app_notification.dart';
import '../../providers/notification_provider.dart';
import '../../providers/team_provider.dart';
import '../../widgets/async_view.dart';

/// S09 — Bildirimler: yeniden eskiye liste, okunmamışlar vurgulu. Satıra
/// dokununca okundu sayılır ve ilgili ekran açılır.
class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  /// Kayıt aranırken ikinci dokunuş ekranı iki kez açmasın.
  bool _opening = false;

  Future<void> _open(AppNotification n) async {
    if (_opening) return;
    _opening = true;
    final router = GoRouter.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      if (n.isUnread) {
        await ref.read(notificationsProvider.notifier).markRead(n.id);
      }
      if (!mounted) return;
      final route = await ref.read(notificationOpenerProvider).prepare(n);
      // Beklerken geri tuşuna basıldıysa kullanıcıyı başka yere götürme.
      if (!mounted) return;
      if (route == null) {
        messenger.showSnackBar(
          const SnackBar(content: Text('Bu kayıt artık görüntülenemiyor')),
        );
      } else if (opensOnTop(route)) {
        router.push(route);
      } else {
        router.go(route);
      }
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text(AppFailure.from(error).message)),
      );
    } finally {
      _opening = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final feed = ref.watch(notificationsProvider);
    // Her bildirim satırında takımın adı yazar.
    final teamNames = {
      for (final m in ref.watch(membershipsProvider).value ?? const [])
        m.teamId: m.teamName,
    };
    final hasUnread = feed.value?.items.any((n) => n.isUnread) ?? false;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Bildirimler'),
        actions: [
          if (hasUnread)
            TextButton(
              onPressed: () => _run(
                context,
                () => ref.read(notificationsProvider.notifier).markAllRead(),
              ),
              child: const Text('Tümünü okundu yap'),
            ),
        ],
      ),
      body: AsyncView<NotificationFeed>(
        value: feed,
        isEmpty: (f) => f.items.isEmpty,
        emptyMessage: 'Bildirim yok',
        onRetry: () {
          ref.invalidate(notificationsProvider);
          ref.invalidate(unreadCountProvider);
        },
        data: (f) => RefreshIndicator(
          onRefresh: () => ref.refresh(notificationsProvider.future),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              for (final n in f.items)
                _NotificationTile(
                  notification: n,
                  teamName: teamNames[n.teamId],
                  onTap: () => _open(n),
                ),
              if (f.hasMore)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: OutlinedButton(
                    onPressed: () => _run(
                      context,
                      () => ref.read(notificationsProvider.notifier).loadMore(),
                    ),
                    child: const Text('Daha fazla göster'),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// İşlem başarısız olursa nedenini altta gösterir.
  Future<void> _run(
    BuildContext context,
    Future<void> Function() action,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await action();
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text(AppFailure.from(error).message)),
      );
    }
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({
    required this.notification,
    required this.teamName,
    required this.onTap,
  });

  final AppNotification notification;
  final String? teamName;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final unread = notification.isUnread;
    final details = [
      ?teamName,
      DateFormat('dd.MM.yyyy HH:mm').format(notification.createdAt),
    ].join(' · ');

    return ListTile(
      tileColor: unread ? colors.surfaceContainerHighest : null,
      // Renk tek başına yeterli değil; okunmamışta nokta ve kalın yazı da var.
      leading: Icon(
        unread ? Icons.circle : Icons.circle_outlined,
        size: 12,
        color: unread ? colors.primary : colors.outline,
        semanticLabel: unread ? 'Okunmadı' : 'Okundu',
      ),
      title: Text(
        notification.title,
        style: TextStyle(fontWeight: unread ? FontWeight.bold : null),
      ),
      subtitle: Text(
        [
          if ((notification.body ?? '').isNotEmpty) notification.body!,
          details,
        ].join('\n'),
      ),
      onTap: onTap,
    );
  }
}
