import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roundzero/core/constants/team_role.dart';
import 'package:roundzero/core/errors/app_failure.dart';
import 'package:roundzero/core/router/app_router.dart';
import 'package:roundzero/models/analysis.dart';
import 'package:roundzero/models/fight_camp.dart';
import 'package:roundzero/repositories/analysis_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

import 'helpers/fakes.dart';

FightCamp _camp(String status) => FightCamp(
  id: 'c1',
  fighterId: 'u3',
  fightId: 'f1',
  version: 1,
  status: status,
  startDate: DateTime(2026, 12, 1),
  endDate: DateTime(2030, 1, 20),
  eventName: 'Kafes 12',
  fightDate: DateTime(2030, 1, 20),
  opponentId: 'o1',
  opponentName: 'Kerem Aydın',
  startKg: 76,
  targetKg: 70,
  targets: const [],
);

const _existing = OpponentAnalysis(
  fightId: 'f1',
  id: 'a1',
  summary: 'Güreşçi',
  rounds: {1: RoundAnalysis(roundNo: 1, id: 'r1', plan: 'Mesafe koru')},
);

Future<TestApp> _open(
  WidgetTester tester, {
  TeamRole role = TeamRole.headCoach,
  String status = 'active',
  OpponentAnalysis? analysis,
}) async {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final app = TestApp(userId: 'u1', memberships: [membership(role)]);
  app.camps.camps = [_camp(status)];
  app.analyses.analysis = analysis;
  await app.pump(tester);
  app.container.read(routerProvider).go('/camps/c1');
  await tester.pumpAndSettle();
  await tester.tap(find.widgetWithText(Tab, 'Analiz'));
  await tester.pumpAndSettle();
  return app;
}

Finder _field(String label) => find.widgetWithText(TextFormField, label);

Future<void> _tap(WidgetTester tester, String text) async {
  await tester.tap(find.text(text).last);
  await tester.pumpAndSettle();
}

void main() {
  group('S31 raunt analizi', () {
    testWidgets('özet zorunlu; yeni analiz yalnız yazılan rauntla kaydedilir', (
      tester,
    ) async {
      final app = await _open(tester, role: TeamRole.assistantCoach);
      expect(find.textContaining('Henüz analiz yok'), findsOneWidget);
      await _tap(tester, 'Kaydet');
      expect(find.text('Özet zorunlu.'), findsOneWidget);
      expect(app.analyses.calls, isEmpty);

      await tester.enterText(_field('Özet'), 'Güreşçi');
      await _tap(tester, 'Raunt 2');
      await tester.enterText(_field('Eğilimleri'), 'Alta giriyor');
      await _tap(tester, 'Kaydet');
      expect(app.analyses.calls, ['save', 'round 2']);
      expect(app.analyses.analysis!.isPublished, isFalse);
      expect(find.text('Taslak'), findsOneWidget);
    });

    testWidgets('yalnız değişen bölüm gönderilir', (tester) async {
      final app = await _open(tester, analysis: _existing);
      await tester.enterText(_field('Bu raundun planı'), 'Baskı yap');
      await _tap(tester, 'Kaydet');
      expect(app.analyses.calls, ['round 1']);
      await _tap(tester, 'Kaydet');
      expect(app.analyses.calls, ['round 1']);
    });

    testWidgets('yayınla onay ister ve en son yayınlar', (tester) async {
      final app = await _open(tester, analysis: _existing);
      await tester.enterText(_field('Maç planı'), 'Ayakta kal');
      await _tap(tester, 'Yayınla');
      await _tap(tester, 'Vazgeç');
      expect(app.analyses.calls, isEmpty);

      await _tap(tester, 'Yayınla');
      await tester.tap(find.widgetWithText(FilledButton, 'Yayınla'));
      await tester.pumpAndSettle();
      expect(app.analyses.calls, ['save', 'publish']);
      expect(app.analyses.analysis!.isPublished, isTrue);
      expect(find.text('Yayınlandı'), findsWidgets);
      expect(find.widgetWithText(OutlinedButton, 'Yayınla'), findsNothing);
    });

    testWidgets('başkası kaydettiyse ezilmez, yazı kalır, Yenile getirir', (
      tester,
    ) async {
      final app = await _open(tester, analysis: _existing);
      // Diğer antrenör aynı raundu kaydetti.
      app.analyses.analysis = _existing.withRound(
        const RoundAnalysis(roundNo: 1, id: 'r1', version: 2, plan: 'Onunki'),
      );
      await tester.enterText(_field('Bu raundun planı'), 'Benimki');
      await _tap(tester, 'Kaydet');
      expect(find.text(AnalysisRepository.stale), findsOneWidget);
      expect(find.text('Benimki'), findsOneWidget);
      expect(app.analyses.analysis!.round(1).plan, 'Onunki');

      await _tap(tester, 'Yenile');
      await tester.tap(find.widgetWithText(FilledButton, 'Yenile'));
      await tester.pumpAndSettle();
      expect(find.text('Onunki'), findsOneWidget);
      expect(find.text(AnalysisRepository.stale), findsNothing);
    });

    testWidgets('yarıda kalan kayıt tekrar denenince çakışma sanılmaz', (
      tester,
    ) async {
      final app = await _open(tester, analysis: _existing);
      app.analyses.roundFailure = const AppFailure('Bağlantı yok.');
      await tester.enterText(_field('Özet'), 'Yeni özet');
      await tester.enterText(_field('Bu raundun planı'), 'Baskı yap');
      await _tap(tester, 'Kaydet');
      expect(find.text('Bağlantı yok.'), findsOneWidget);

      await _tap(tester, 'Kaydet');
      expect(app.analyses.calls, ['save', 'round 1', 'round 1']);
      expect(app.analyses.analysis!.round(1).plan, 'Baskı yap');
      expect(find.text(AnalysisRepository.stale), findsNothing);
    });

    testWidgets('kamp sekmesi değişince yazılan metin silinmez', (
      tester,
    ) async {
      await _open(tester);
      await tester.enterText(_field('Özet'), 'Yarım kalan yazı');
      await tester.tap(find.widgetWithText(Tab, 'Genel'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(Tab, 'Analiz'));
      await tester.pumpAndSettle();
      expect(find.text('Yarım kalan yazı'), findsOneWidget);
    });

    testWidgets('kapanmış kampta düzenleyebilene sebebi yazılır', (
      tester,
    ) async {
      await _open(tester, status: 'completed', analysis: _existing);
      expect(find.text('Kamp bitti, analiz değiştirilemez.'), findsOneWidget);
    });

    testWidgets('iptal edilen kampta analiz yoksa da sebep yazar', (
      tester,
    ) async {
      await _open(tester, status: 'cancelled');
      expect(find.textContaining('Henüz analiz yok'), findsOneWidget);
      expect(find.textContaining('Kamp iptal edildi'), findsOneWidget);
    });

    testWidgets('kapanmış kampta dövüşçüye not çıkmaz', (tester) async {
      await _open(
        tester,
        role: TeamRole.fighter,
        status: 'completed',
        analysis: _existing,
      );
      expect(find.text('Güreşçi'), findsOneWidget);
      expect(find.textContaining('değiştirilemez'), findsNothing);
    });

    testWidgets('kapanmış kampta salt okunur', (tester) async {
      await _open(tester, status: 'completed', analysis: _existing);
      expect(find.text('Mesafe koru'), findsOneWidget);
      expect(find.byType(TextFormField), findsNothing);
      expect(find.text('Kaydet'), findsNothing);
      expect(find.text('Yayınla'), findsNothing);
    });

    testWidgets('dövüşçü yayınlanmış planı yalnız okur', (tester) async {
      await _open(
        tester,
        role: TeamRole.fighter,
        analysis: _existing.copyWith(isPublished: true),
      );
      expect(find.text('Güreşçi'), findsOneWidget);
      expect(find.text('Mesafe koru'), findsOneWidget);
      expect(find.text('Yayınlandı'), findsOneWidget);
      expect(find.byType(TextFormField), findsNothing);
      expect(find.text('Kaydet'), findsNothing);
      expect(find.text('Yayınla'), findsNothing);
    });

    testWidgets('dövüşçüye taslak gelmez: "Henüz analiz yok"', (tester) async {
      // Taslakta veritabanı dövüşçüye satır döndürmez (rls_test SEC-33).
      await _open(tester, role: TeamRole.fighter);
      expect(find.text('Henüz analiz yok.'), findsOneWidget);
      expect(find.byType(TextFormField), findsNothing);
    });
  });

  test('veritabanı hataları Türkçe mesaja çevrilir', () {
    String map(String code, {String? duplicate}) => AnalysisRepository.failure(
      PostgrestException(message: '', code: code),
      duplicate: duplicate,
    ).message;
    expect(map('PT409'), AnalysisRepository.stale);
    expect(
      map('23505', duplicate: 'Bu maçın analizi var.'),
      'Bu maçın analizi var.',
    );
    expect(map('23514'), 'Değer aralık dışında.');
    expect(map('42501'), 'Bu işlem için yetkin yok.');
  });

  test('satır rauntlarıyla okunur', () {
    final a = OpponentAnalysis.fromJson({
      'id': 'a1',
      'version': 3,
      'fight_id': 'f1',
      'summary': 'Özet',
      'game_plan': null,
      'is_published': true,
      'round_analyses': [
        {'id': 'r2', 'version': 1, 'round_no': 2, 'plan': 'P'},
      ],
    });
    expect(a.round(2).plan, 'P');
    expect(a.round(1).isEmpty, isTrue);
    expect(a.isPublished, isTrue);
  });
}
