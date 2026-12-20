import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/analysis.dart';
import 'auth_provider.dart';
import 'repository_providers.dart';

/// S31: maçın analizi (maç kimliğine göre).
final analysisProvider = FutureProvider.autoDispose
    .family<OpponentAnalysis?, String>((ref, fightId) {
      ref.watch(authUserIdProvider);
      return ref.watch(analysisRepositoryProvider).fetch(fightId);
    });

class AnalysisActions {
  AnalysisActions(this._ref);

  final Ref _ref;

  Future<OpponentAnalysis?> fetch(String fightId) =>
      _ref.read(analysisRepositoryProvider).fetch(fightId);

  /// [draft] ekrandaki metinler, [saved] veritabanında bilinen son hal.
  /// Yalnız değişen bölümler gönderilir; yayınlama en sondadır. Her başarılı
  /// istekten sonra [onSaved] çağrılır: yarıda hata olursa tekrar denemede
  /// kaydedilmiş bölümler eski sürümle gönderilmez.
  Future<void> save({
    required OpponentAnalysis saved,
    required OpponentAnalysis draft,
    required bool publish,
    required void Function(OpponentAnalysis) onSaved,
  }) async {
    final repository = _ref.read(analysisRepositoryProvider);
    var current = saved;
    void keep(OpponentAnalysis next) {
      current = next;
      onSaved(next);
    }

    if (current.id.isEmpty ||
        draft.summary != current.summary ||
        draft.gamePlan != current.gamePlan) {
      keep(
        await repository.save(
          current.copyWith(
            summary: draft.summary,
            gamePlan: () => draft.gamePlan,
          ),
        ),
      );
    }
    for (final round in draft.rounds.values) {
      final old = current.round(round.roundNo);
      if (old.sameText(round)) continue;
      keep(
        current.withRound(
          await repository.saveRound(current.id, round.on(old)),
        ),
      );
    }
    if (publish && !current.isPublished) {
      keep(await repository.publish(current));
    }
  }
}

final analysisActionsProvider = Provider<AnalysisActions>(AnalysisActions.new);
