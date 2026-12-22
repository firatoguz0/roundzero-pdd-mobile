import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/errors/app_failure.dart';
import '../models/fighter_profile.dart';
import '../models/opponent.dart';
import '../repositories/opponent_repository.dart';
import 'auth_provider.dart';
import 'camp_provider.dart';
import 'repository_providers.dart';

/// S29'un süzgeci. Takım kimliği içinde olduğu için her takımın listesi ayrıdır.
typedef OpponentFilter = ({
  String teamId,
  String query,
  int? weightClassId,
  String? stance,
});

class OpponentPage {
  const OpponentPage(
    this.items, {
    required this.hasMore,
    this.loadingMore = false,
    this.moreError,
  });

  final List<Opponent> items;
  final bool hasMore;
  final bool loadingMore;

  /// "Daha fazla" isteği başarısız olursa mesaj; yüklenmiş kayıtlar kalır.
  final String? moreError;
}

class OpponentList extends AsyncNotifier<OpponentPage> {
  OpponentList(this.filter);

  final OpponentFilter filter;

  @override
  Future<OpponentPage> build() async {
    ref.watch(authUserIdProvider);
    final items = await _fetch(0);
    return OpponentPage(items, hasMore: items.length == opponentPageSize);
  }

  Future<List<Opponent>> _fetch(int offset) =>
      ref.read(opponentRepositoryProvider).fetchPage(
        filter.teamId,
        query: filter.query,
        weightClassId: filter.weightClassId,
        stance: filter.stance,
        offset: offset,
      );

  /// Sonraki 20 kaydı listenin sonuna ekler.
  Future<void> loadMore() async {
    final current = state.value;
    if (current == null || !current.hasMore || current.loadingMore) return;
    state = AsyncData(
      OpponentPage(current.items, hasMore: true, loadingMore: true),
    );
    try {
      final next = await _fetch(current.items.length);
      if (!ref.mounted) return;
      state = AsyncData(
        OpponentPage(
          [...current.items, ...next],
          hasMore: next.length == opponentPageSize,
        ),
      );
    } catch (error) {
      if (!ref.mounted) return;
      state = AsyncData(
        OpponentPage(
          current.items,
          hasMore: true,
          moreError: AppFailure.from(error).message,
        ),
      );
    }
  }
}

final opponentListProvider = AsyncNotifierProvider.autoDispose
    .family<OpponentList, OpponentPage, OpponentFilter>(OpponentList.new);

typedef OpponentKey = ({String teamId, String id});

/// S30'un kaydı. Bulunamazsa `null`.
final opponentProvider = FutureProvider.autoDispose
    .family<Opponent?, OpponentKey>((ref, key) {
      ref.watch(authUserIdProvider);
      return ref
          .watch(opponentRepositoryProvider)
          .fetchById(key.teamId, key.id);
    });

/// Sıklet listesi (süzgeç ve form için).
final weightClassesProvider = FutureProvider.autoDispose<List<WeightClass>>(
  (ref) => ref.watch(profileRepositoryProvider).fetchWeightClasses(),
);

/// Kaydetme ve silme. Başarılı olunca listeler yeniden okunur.
class OpponentActions {
  OpponentActions(this._ref);

  final Ref _ref;

  Future<void> save(Opponent opponent) async {
    final repository = _ref.read(opponentRepositoryProvider);
    if (opponent.id.isEmpty) {
      await repository.create(opponent);
    } else {
      await repository.update(opponent);
    }
    _invalidate();
  }

  Future<void> delete(Opponent opponent) async {
    await _ref
        .read(opponentRepositoryProvider)
        .delete(opponent.teamId, opponent.id);
    _invalidate();
  }

  void _invalidate() {
    _ref.invalidate(opponentListProvider);
    _ref.invalidate(opponentProvider);
    // Başka sekmede açık kalan ekranlar da yenilensin: kamp formunun rakip
    // seçimi ve kamplarda yazan rakip adı.
    _ref.invalidate(opponentChoicesProvider);
    _ref.invalidate(campListProvider);
    _ref.invalidate(activeCampProvider);
    _ref.invalidate(teamActiveCampsProvider);
    _ref.invalidate(campProvider);
  }
}

final opponentActionsProvider = Provider<OpponentActions>(OpponentActions.new);
