import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/app_notification.dart';
import '../repositories/notification_repository.dart';
import 'auth_provider.dart';
import 'repository_providers.dart';
import 'team_provider.dart';

/// Zildeki sayaç (Realtime).
final unreadCountProvider = StreamProvider.autoDispose<int>((ref) {
  final userId = ref.watch(authUserIdProvider);
  if (userId == null) return Stream.value(0);
  // Üyelik değişirse (takıma katılma, çıkarılma, uygulamanın öne gelmesi)
  // akış yeniden kurulur; eski takımın bildirimleri sayaçta kalmaz.
  ref.watch(membershipsProvider);
  return ref.watch(notificationRepositoryProvider).watchUnreadCount(userId);
});

/// S09'da o ana kadar yüklenmiş bildirimler.
typedef NotificationFeed = ({List<AppNotification> items, bool hasMore});

/// S09: liste, sayfa sayfa yüklenir. Ekran her açılışta yeniden çeker.
class Notifications extends AsyncNotifier<NotificationFeed> {
  @override
  Future<NotificationFeed> build() async {
    ref.watch(authUserIdProvider);
    final page = await ref.watch(notificationRepositoryProvider).fetchPage(0);
    return (items: page, hasMore: page.length == notificationPageSize);
  }

  Future<void> loadMore() async {
    final feed = state.value;
    if (feed == null || !feed.hasMore) return;
    final page = await ref
        .read(notificationRepositoryProvider)
        .fetchPage(feed.items.length);
    // Yükleme sürerken ekrandan çıkılmış veya satır okundu yapılmış olabilir.
    if (!ref.mounted) return;
    final current = state.value ?? feed;
    // Arada yeni bildirim geldiyse sıra kayar; aynı satır iki kez eklenmez.
    final known = {for (final n in current.items) n.id};
    state = AsyncData((
      items: [
        ...current.items,
        for (final n in page)
          if (!known.contains(n.id)) n,
      ],
      hasMore: page.length == notificationPageSize,
    ));
  }

  Future<void> markRead(String id) async {
    await ref.read(notificationRepositoryProvider).markRead(id);
    _markLocally((n) => n.id == id);
  }

  Future<void> markAllRead() async {
    await ref.read(notificationRepositoryProvider).markAllRead();
    _markLocally((_) => true);
  }

  /// Listeyi yeniden çekmeden satırları okundu gösterir; sayacı da tazeler
  /// (Realtime bağlantısı kopuksa bile doğru kalsın).
  void _markLocally(bool Function(AppNotification n) matches) {
    // Ekrandan çıkıldıysa güncellenecek liste yok; sayacı Realtime günceller.
    if (!ref.mounted) return;
    final feed = state.value;
    if (feed != null) {
      final now = DateTime.now();
      state = AsyncData((
        items: [
          for (final n in feed.items)
            n.isUnread && matches(n) ? n.markedRead(now) : n,
        ],
        hasMore: feed.hasMore,
      ));
    }
    ref.invalidate(unreadCountProvider);
  }
}

final notificationsProvider =
    AsyncNotifierProvider.autoDispose<Notifications, NotificationFeed>(
      Notifications.new,
    );
