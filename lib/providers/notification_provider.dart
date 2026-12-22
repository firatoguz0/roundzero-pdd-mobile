import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/router/notification_route.dart';
import '../core/router/route_access.dart';
import '../models/app_notification.dart';
import '../models/membership.dart';
import '../repositories/notification_repository.dart';
import 'analysis_provider.dart';
import 'auth_provider.dart';
import 'camp_provider.dart';
import 'health_provider.dart';
import 'repository_providers.dart';
import 'session_provider.dart';
import 'sparring_provider.dart' show fighterRestrictionsProvider;
import 'team_provider.dart';
import 'training_provider.dart';
import 'weight_provider.dart';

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

/// Bildirime dokununca yapılacaklar: kaydı bul, takımını aktif yap, açılacak
/// adresi ver. Gezinmeyi ekran yapar.
class NotificationOpener {
  NotificationOpener(this._ref);

  final Ref _ref;

  /// Kayıt silinmiş veya artık görülemiyorsa `null`; o zaman takım değişmez.
  Future<String?> prepare(AppNotification n) async {
    final membership = (_ref.read(membershipsProvider).value ?? const [])
        .where((m) => m.teamId == n.teamId)
        .firstOrNull;
    if (membership == null) return null;

    final targetId = await _ref
        .read(notificationRepositoryProvider)
        .findTargetId(n);
    if (targetId == null) return null;
    final route = notificationRoute(n.type, targetId);
    if (route == null || !canAccess(membership.role, route)) return null;

    if (_ref.read(activeTeamProvider).value?.teamId != membership.teamId) {
      await _switchTeam(membership);
    }
    _refresh(n.type);
    return route;
  }

  Future<void> _switchTeam(Membership target) async {
    // Yeni rolün izinleri önceden yüklenir. Yoksa oturum bir an "yükleniyor"a
    // düşer, router S01'e gider ve açılacak ekran kaybolur.
    final permissions = permissionsByRoleProvider(target.role);
    final keepAlive = _ref.listen(permissions, (_, _) {}, onError: (_, _) {});
    try {
      await _ref.read(permissions.future);
      await _ref.read(selectActiveTeamProvider)(target.teamId);
      // Oturum yeni izinlere bağlanmadan dinlemeyi bırakma.
      _ref.read(sessionProvider);
    } finally {
      keepAlive.close();
    }
  }

  /// Açık kalmış sekmeler eski listeyi göstermesin.
  void _refresh(String type) {
    switch (type) {
      case 'team':
        _ref.invalidate(teamMembersProvider);
      case 'camp':
        _ref.invalidate(campListProvider);
        _ref.invalidate(activeCampProvider);
        _ref.invalidate(teamActiveCampsProvider);
        _ref.invalidate(campProvider);
      case 'training':
        _ref.invalidate(trainingWeekProvider);
        _ref.invalidate(trainingSessionProvider);
      case 'weight':
        _ref.invalidate(weightLogsProvider);
        _ref.invalidate(teamMorningsProvider);
        _ref.invalidate(campProvider);
      case 'pain':
        _ref.invalidate(painReportsProvider);
        _ref.invalidate(campPainReportsProvider);
      case 'injury':
        _ref.invalidate(injuriesProvider);
        _ref.invalidate(injuryProvider);
        _ref.invalidate(injuryUpdatesProvider);
      case 'restriction':
        _ref.invalidate(restrictionsProvider);
        _ref.invalidate(fighterRestrictionsProvider);
      case 'analysis':
        _ref.invalidate(analysisProvider);
        _ref.invalidate(campByFightProvider);
    }
  }
}

final notificationOpenerProvider = Provider<NotificationOpener>(
  NotificationOpener.new,
);
