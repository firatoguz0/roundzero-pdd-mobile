import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/errors/app_failure.dart';
import '../models/fight_camp.dart';
import '../models/opponent.dart';
import '../repositories/camp_repository.dart';
import '../repositories/opponent_repository.dart';
import 'auth_provider.dart';
import 'repository_providers.dart';

/// S16 süzgeci. `status` `null` ise tüm durumlar.
typedef CampFilter = ({String teamId, String? status});

class CampPage {
  const CampPage(
    this.items, {
    required this.hasMore,
    this.loadingMore = false,
    this.moreError,
  });

  final List<FightCamp> items;
  final bool hasMore;
  final bool loadingMore;
  final String? moreError;
}

class CampList extends AsyncNotifier<CampPage> {
  CampList(this.filter);

  final CampFilter filter;

  @override
  Future<CampPage> build() async {
    ref.watch(authUserIdProvider);
    final items = await _fetch(0);
    return CampPage(items, hasMore: items.length == campPageSize);
  }

  Future<List<FightCamp>> _fetch(int offset) => ref
      .read(campRepositoryProvider)
      .fetchPage(filter.teamId, status: filter.status, offset: offset);

  /// Sonraki 20 kaydı listenin sonuna ekler.
  Future<void> loadMore() async {
    final current = state.value;
    if (current == null || !current.hasMore || current.loadingMore) return;
    state = AsyncData(
      CampPage(current.items, hasMore: true, loadingMore: true),
    );
    try {
      final next = await _fetch(current.items.length);
      if (!ref.mounted) return;
      state = AsyncData(
        CampPage([
          ...current.items,
          ...next,
        ], hasMore: next.length == campPageSize),
      );
    } catch (error) {
      if (!ref.mounted) return;
      state = AsyncData(
        CampPage(
          current.items,
          hasMore: true,
          moreError: AppFailure.from(error).message,
        ),
      );
    }
  }
}

final campListProvider = AsyncNotifierProvider.autoDispose
    .family<CampList, CampPage, CampFilter>(CampList.new);

typedef FighterKey = ({String teamId, String fighterId});

/// S15: dövüşçünün aktif kampı.
final activeCampProvider = FutureProvider.autoDispose
    .family<FightCamp?, FighterKey>((ref, key) {
      ref.watch(authUserIdProvider);
      return ref
          .watch(campRepositoryProvider)
          .fetchActive(key.teamId, key.fighterId);
    });

/// S18'in rakip seçimi için takımın tüm rakipleri (sayfa sayfa okunur).
final opponentChoicesProvider = FutureProvider.autoDispose
    .family<List<Opponent>, String>((ref, teamId) async {
      ref.watch(authUserIdProvider);
      final repository = ref.watch(opponentRepositoryProvider);
      final all = <Opponent>[];
      while (true) {
        final page = await repository.fetchPage(teamId, offset: all.length);
        all.addAll(page);
        if (page.length < opponentPageSize) return all;
      }
    });

class CampActions {
  CampActions(this._ref);

  final Ref _ref;

  Future<void> create(NewCamp camp) async {
    await _ref.read(campRepositoryProvider).create(camp);
    _ref.invalidate(campListProvider);
    _ref.invalidate(activeCampProvider);
  }
}

final campActionsProvider = Provider<CampActions>(CampActions.new);
