import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/fighter.dart';
import 'auth_provider.dart';
import 'repository_providers.dart';

/// Ekranda bir seferde gösterilen dövüşçü sayısı (S14).
const fighterPageSize = 20;

/// Bir takımın dövüşçüleri, ada göre sıralı. S14 ve S15 bunu kullanır.
final teamFightersProvider = FutureProvider.autoDispose
    .family<List<Fighter>, String>((ref, teamId) async {
      ref.watch(authUserIdProvider);
      final fighters = await ref
          .watch(fighterRepositoryProvider)
          .fetchFighters(teamId);
      return [...fighters]
        ..sort((a, b) => searchKey(a.fullName).compareTo(searchKey(b.fullName)));
    });

/// Büyük/küçük harfe bakmadan karşılaştırma. Dart `İ` ve `I` harflerini Türkçe
/// kurala göre küçültmediği için önce elle çevrilir.
String searchKey(String text) =>
    text.replaceAll('İ', 'i').replaceAll('I', 'ı').toLowerCase();
