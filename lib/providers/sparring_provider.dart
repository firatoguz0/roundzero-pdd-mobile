import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/errors/app_failure.dart';
import '../models/sparring.dart';
import '../models/training_session.dart' show withinCamp;
import '../repositories/sparring_repository.dart';
import 'auth_provider.dart';
import 'camp_provider.dart' show FighterKey;
import 'repository_providers.dart';

class SparringPage {
  const SparringPage(
    this.items, {
    required this.hasMore,
    this.loadingMore = false,
    this.moreError,
  });

  final List<SparringSession> items;
  final bool hasMore;
  final bool loadingMore;
  final String? moreError;
}

class SparringList extends AsyncNotifier<SparringPage> {
  SparringList(this.filter);

  final SparringFilter filter;

  @override
  Future<SparringPage> build() async {
    ref.watch(authUserIdProvider);
    final items = await _fetch(0);
    return SparringPage(items, hasMore: items.length == sparringPageSize);
  }

  Future<List<SparringSession>> _fetch(int offset) =>
      ref.read(sparringRepositoryProvider).fetchPage(filter, offset: offset);

  /// Sonraki 20 kaydı listenin sonuna ekler.
  Future<void> loadMore() async {
    final current = state.value;
    if (current == null || !current.hasMore || current.loadingMore) return;
    state = AsyncData(
      SparringPage(current.items, hasMore: true, loadingMore: true),
    );
    try {
      final next = await _fetch(current.items.length);
      if (!ref.mounted) return;
      state = AsyncData(
        SparringPage([
          ...current.items,
          ...next,
        ], hasMore: next.length == sparringPageSize),
      );
    } catch (error) {
      if (!ref.mounted) return;
      state = AsyncData(
        SparringPage(
          current.items,
          hasMore: true,
          moreError: AppFailure.from(error).message,
        ),
      );
    }
  }
}

final sparringListProvider = AsyncNotifierProvider.autoDispose
    .family<SparringList, SparringPage, SparringFilter>(SparringList.new);

typedef SparringKey = ({String teamId, String id});

/// S25: tek kayıt, rauntlarıyla.
final sparringSessionProvider = FutureProvider.autoDispose
    .family<SparringSession?, SparringKey>((ref, key) {
      ref.watch(authUserIdProvider);
      return ref.watch(sparringRepositoryProvider).fetchById(key.teamId, key.id);
    });

/// Formun uyarısı için dövüşçünün bayrakları.
final fighterRestrictionsProvider = FutureProvider.autoDispose
    .family<List<Restriction>, FighterKey>((ref, key) {
      ref.watch(authUserIdProvider);
      return ref
          .watch(sparringRepositoryProvider)
          .fetchRestrictions(key.teamId, key.fighterId);
    });

class SparringActions {
  SparringActions(this._ref);

  final Ref _ref;

  SparringRepository get _repository => _ref.read(sparringRepositoryProvider);

  /// Yeni kayıt; aktif kamp varsa ve gün kamp içindeyse ona bağlanır.
  Future<String> create(SparringPlan plan) async {
    final camp = await _ref
        .read(campRepositoryProvider)
        .fetchActive(plan.teamId, plan.fighterId);
    final campId =
        camp != null && withinCamp(plan.date, camp.startDate, camp.endDate)
        ? camp.id
        : null;
    final id = await _repository.create(plan, campId: campId);
    _invalidate();
    return id;
  }

  Future<void> update(SparringSession session, SparringPlan plan) async {
    await _repository.update(session, plan);
    _invalidate();
  }

  Future<void> delete(String id) async {
    await _repository.delete(id);
    // Açık detay yeniden okunmaz; ekran zaten listeye döner.
    _ref.invalidate(sparringListProvider);
  }

  Future<void> addRound(String sparringId, int roundNo) async {
    await _repository.addRound(sparringId, roundNo);
    _invalidate();
  }

  Future<void> updateRound(SparringRound round) async {
    await _repository.updateRound(round);
    _invalidate();
  }

  Future<void> deleteRound(String id) async {
    await _repository.deleteRound(id);
    _invalidate();
  }

  void _invalidate() {
    _ref.invalidate(sparringListProvider);
    _ref.invalidate(sparringSessionProvider);
  }
}

final sparringActionsProvider = Provider<SparringActions>(SparringActions.new);
