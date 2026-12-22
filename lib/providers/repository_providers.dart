import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../models/report.dart';
import '../repositories/analysis_repository.dart';
import '../repositories/auth_repository.dart';
import '../repositories/camp_repository.dart';
import '../repositories/checkin_repository.dart';
import '../repositories/fighter_repository.dart';
import '../repositories/health_repository.dart';
import '../repositories/invite_repository.dart';
import '../repositories/notification_repository.dart';
import '../repositories/opponent_repository.dart';
import '../repositories/profile_repository.dart';
import '../repositories/report_repository.dart';
import '../repositories/sparring_repository.dart';
import '../repositories/team_repository.dart';
import '../repositories/training_repository.dart';
import '../repositories/weight_repository.dart';
import '../services/active_team_store.dart';
import '../services/pdf_saver.dart';
import '../services/report_pdf.dart';
import '../services/supabase_service.dart';
import '../services/theme_store.dart';

// Testlerde bu provider'lar sahte (fake) sınıflarla değiştirilir.

final supabaseServiceProvider = Provider<SupabaseService>(
  (ref) => const SupabaseService(),
);

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(ref.watch(supabaseServiceProvider)),
);

final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => ProfileRepository(ref.watch(supabaseServiceProvider)),
);

final teamRepositoryProvider = Provider<TeamRepository>(
  (ref) => TeamRepository(ref.watch(supabaseServiceProvider)),
);

final opponentRepositoryProvider = Provider<OpponentRepository>(
  (ref) => OpponentRepository(ref.watch(supabaseServiceProvider)),
);

final analysisRepositoryProvider = Provider<AnalysisRepository>(
  (ref) => AnalysisRepository(ref.watch(supabaseServiceProvider)),
);

final fighterRepositoryProvider = Provider<FighterRepository>(
  (ref) => FighterRepository(ref.watch(supabaseServiceProvider)),
);

final campRepositoryProvider = Provider<CampRepository>(
  (ref) => CampRepository(ref.watch(supabaseServiceProvider)),
);

final weightRepositoryProvider = Provider<WeightRepository>(
  (ref) => WeightRepository(ref.watch(supabaseServiceProvider)),
);

final checkinRepositoryProvider = Provider<CheckinRepository>(
  (ref) => CheckinRepository(ref.watch(supabaseServiceProvider)),
);

final trainingRepositoryProvider = Provider<TrainingRepository>(
  (ref) => TrainingRepository(ref.watch(supabaseServiceProvider)),
);

final sparringRepositoryProvider = Provider<SparringRepository>(
  (ref) => SparringRepository(ref.watch(supabaseServiceProvider)),
);

final healthRepositoryProvider = Provider<HealthRepository>(
  (ref) => HealthRepository(ref.watch(supabaseServiceProvider)),
);

final reportRepositoryProvider = Provider<ReportRepository>(
  (ref) => ReportRepository(ref.watch(supabaseServiceProvider)),
);

final notificationRepositoryProvider = Provider<NotificationRepository>(
  (ref) => NotificationRepository(ref.watch(supabaseServiceProvider)),
);

final activeTeamStoreProvider = Provider<ActiveTeamStore>(
  (ref) => const ActiveTeamStore(),
);

final inviteRepositoryProvider = Provider<InviteRepository>(
  (ref) => InviteRepository(ref.watch(supabaseServiceProvider)),
);

/// Telefonun paylaşım menüsünü açar (testlerde sahtesiyle değiştirilir).
final shareTextProvider = Provider<Future<void> Function(String text)>(
  (ref) =>
      (text) => SharePlus.instance.share(ShareParams(text: text)),
);

/// PDF dosyasını telefona kaydeder (testlerde sahtesi kullanılır).
final savePdfProvider =
    Provider<Future<bool> Function(Uint8List bytes, String name)>(
      (ref) => savePdf,
    );

/// Kamp raporunu PDF'e çevirir; yazı tipi uygulamanın içindedir.
final reportPdfProvider =
    Provider<Future<Uint8List> Function(CampReportData data)>(
      (ref) =>
          (data) async => buildReportPdf(
            data,
            regular: await rootBundle.load('assets/fonts/Roboto-Regular.ttf'),
            bold: await rootBundle.load('assets/fonts/Roboto-Bold.ttf'),
          ),
    );

final themeStoreProvider = Provider<ThemeStore>((ref) => const ThemeStore());
