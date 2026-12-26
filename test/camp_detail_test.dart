import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roundzero/core/constants/team_role.dart';
import 'package:roundzero/models/pain_report.dart';
import 'package:roundzero/core/errors/app_failure.dart';
import 'package:roundzero/core/router/app_router.dart';
import 'package:roundzero/models/fight_camp.dart';
import 'package:roundzero/models/sparring.dart';
import 'package:roundzero/models/training_session.dart';

import 'helpers/fakes.dart';

FightCamp _camp({
  String status = 'active',
  String? result,
  DateTime? startDate,
  DateTime? endDate,
  double? weighInKg,
  DateTime? fightDate,
}) => FightCamp(
  id: 'c1',
  fighterId: 'u3',
  fightId: 'f1',
  version: 4,
  status: status,
  startDate: startDate ?? DateTime(2026, 12, 1),
  endDate: endDate ?? DateTime(2030, 1, 20),
  weighInKg: weighInKg,
  eventName: 'Kafes 12',
  fightDate: fightDate ?? DateTime(2030, 1, 20),
  opponentId: 'o1',
  opponentName: 'Kerem Aydın',
  startKg: 76,
  targetKg: 70,
  result: result,
  targets: [WeightTarget(DateTime(2026, 12, 8), 74.5)],
);

TrainingSession _training(String title, DateTime at) => TrainingSession(
  id: title,
  version: 1,
  fighterId: 'u3',
  type: 'striking',
  title: title,
  scheduledAt: at,
  durationMin: 60,
  status: 'planned',
);

SparringSession _sparring(String partner, DateTime date) => SparringSession(
  id: partner,
  version: 1,
  fighterId: 'u3',
  date: date,
  partnerName: partner,
  intensity: 'light',
);

Future<TestApp> _open(
  WidgetTester tester,
  String path, {
  TeamRole role = TeamRole.headCoach,
  FightCamp? camp,
  List<TrainingSession> trainings = const [],
  List<SparringSession> sparrings = const [],
  List<Restriction> restrictions = const [],
  List<Injury> injuries = const [],
  List<PainReport> reports = const [],
}) async {
  tester.view.physicalSize = const Size(400, 2000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final app = TestApp(userId: 'u1', memberships: [membership(role)]);
  app.camps.camps = [camp ?? _camp()];
  app.trainings.sessions = trainings;
  app.sparrings.sessions = sparrings;
  app.health.restrictions = [...restrictions];
  app.health.injuries = [...injuries];
  app.health.reports = [...reports];
  await app.pump(tester);
  app.container.read(routerProvider).go(path);
  await tester.pumpAndSettle();
  return app;
}

void main() {
  group('S17 kamp detayı', () {
    testWidgets('maç bilgisi, gün sayacı, hedefler ve Baş Antrenör düğmeleri', (
      tester,
    ) async {
      await _open(tester, '/camps/c1');
      expect(find.textContaining('Maça '), findsOneWidget);
      expect(find.text('Kerem Aydın'), findsOneWidget);
      expect(find.text('74.5 kg'), findsOneWidget);
      // Maç günü gelmedi (BR-18).
      expect(find.text('Sonuç gir'), findsNothing);
      expect(find.text('Düzenle'), findsOneWidget);
      expect(find.text('Kampı iptal et'), findsOneWidget);
    });

    testWidgets('sekmeler role göre; diğer rollerde işlem yok', (tester) async {
      await _open(tester, '/camps/c1', role: TeamRole.physio);
      expect(find.widgetWithText(Tab, 'Kilo'), findsOneWidget);
      expect(find.widgetWithText(Tab, 'Sparring'), findsNothing);
      expect(find.widgetWithText(Tab, 'Analiz'), findsNothing);
      expect(find.text('Sonuç gir'), findsNothing);
      expect(find.text('Düzenle'), findsNothing);
    });

    testWidgets('kapanmış kampta sonuç görünür, işlem yok', (tester) async {
      await _open(
        tester,
        '/camps/c1',
        camp: _camp(status: 'completed', result: 'win'),
      );
      expect(find.text('Bitti'), findsOneWidget);
      expect(find.text('Galibiyet'), findsOneWidget);
      // Sonuç üstte, rakipten önce yazar.
      expect(
        tester.getTopLeft(find.text('Galibiyet')).dy,
        lessThan(tester.getTopLeft(find.text('Rakip')).dy),
      );
      expect(find.text('Sonuç gir'), findsNothing);
    });

    testWidgets('listede bitenin yanında sonuç yazar', (tester) async {
      await _open(
        tester,
        '/camps',
        camp: _camp(status: 'completed', result: 'win'),
      );
      expect(find.textContaining('Bitti · Galibiyet'), findsOneWidget);
    });

    testWidgets('listede aktif kampta sonuç yazmaz', (tester) async {
      await _open(tester, '/camps');
      expect(find.textContaining('Kafes 12'), findsOneWidget);
      expect(find.textContaining('Galibiyet'), findsNothing);
    });

    testWidgets('maç yarınsa sonuç girilemez', (tester) async {
      final now = DateTime.now();
      await _open(
        tester,
        '/camps/c1',
        camp: _camp(fightDate: DateTime(now.year, now.month, now.day + 1)),
      );
      expect(find.text('Kampı iptal et'), findsOneWidget);
      expect(find.text('Sonuç gir'), findsNothing);
    });

    testWidgets('sonuç seçilmeden kaydedilmez; seçilince gönderilir', (
      tester,
    ) async {
      final app = await _open(
        tester,
        '/camps/c1',
        camp: _camp(fightDate: DateUtils.dateOnly(DateTime.now())),
      );
      await tester.tap(find.text('Sonuç gir'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Kaydet'));
      await tester.pumpAndSettle();
      expect(app.camps.completed, isEmpty);

      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mağlubiyet').last);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Kaydet'));
      await tester.pumpAndSettle();
      expect(app.camps.completed.single, (
        fightId: 'f1',
        result: 'loss',
        method: null,
      ));
    });

    testWidgets('iptal onay ister', (tester) async {
      final app = await _open(tester, '/camps/c1');
      await tester.tap(find.text('Kampı iptal et'));
      await tester.pumpAndSettle();
      expect(app.camps.cancelled, isEmpty);
      await tester.tap(find.widgetWithText(FilledButton, 'İptal et'));
      await tester.pumpAndSettle();
      expect(app.camps.cancelled, ['c1']);
    });
  });

  group('resmi tartı', () {
    final past = DateTime(2026, 12, 2);

    testWidgets('tartı gününden önce girilemez', (tester) async {
      await _open(tester, '/camps/c1');
      expect(find.text('Resmi tartı gir'), findsNothing);
    });

    testWidgets('Baş Antrenör virgüllü kiloyu kaydeder', (tester) async {
      final app = await _open(tester, '/camps/c1', camp: _camp(endDate: past));
      await tester.tap(find.text('Resmi tartı gir'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), '70,8');
      await tester.tap(find.widgetWithText(FilledButton, 'Kaydet'));
      await tester.pumpAndSettle();
      expect(app.camps.weighIns.single, (campId: 'c1', kg: 70.8));
    });

    testWidgets('hedef üstü "kaçırıldı", hedef "geçti"', (tester) async {
      await _open(
        tester,
        '/camps/c1',
        camp: _camp(endDate: past, weighInKg: 70.8),
      );
      expect(find.text('Kilo kaçırıldı: +0.8 kg'), findsOneWidget);
    });

    testWidgets('hedefe eşit tartı geçer; fizyo düzeltemez', (tester) async {
      await _open(
        tester,
        '/camps/c1',
        role: TeamRole.physio,
        camp: _camp(endDate: past, weighInKg: 70),
      );
      expect(find.text('Tartıdan geçti'), findsOneWidget);
      expect(find.text('Resmi tartıyı düzelt'), findsNothing);
    });

    testWidgets('branş antrenörü tartı sonucunu görmez', (tester) async {
      await _open(
        tester,
        '/camps/c1',
        role: TeamRole.assistantCoach,
        camp: _camp(endDate: past, weighInKg: 70.8),
      );
      expect(find.textContaining('Kilo kaçırıldı'), findsNothing);
    });
  });

  group('kamp düzenleme', () {
    testWidgets('okunan sürümle kaydeder; çakışmada yazılan kalır', (
      tester,
    ) async {
      final app = await _open(tester, '/camps/c1');
      await tester.tap(find.text('Düzenle'));
      await tester.pumpAndSettle();
      app.camps.actionFailure = const AppFailure('Kayıt değişti, yenile.');
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Not'),
        'Sabah koşusu',
      );
      await tester.tap(find.text('Kaydet'));
      await tester.pumpAndSettle();
      expect(find.text('Sabah koşusu'), findsOneWidget);
      expect(find.text('Yenile (yazdıkların silinir)'), findsOneWidget);

      app.camps.actionFailure = null;
      await tester.tap(find.text('Kaydet'));
      await tester.pumpAndSettle();
      final changes = app.camps.updated.single;
      expect(changes.version, 4);
      expect(changes.notes, 'Sabah koşusu');
      expect(changes.targets.single.kg, 74.5);
      expect(find.widgetWithText(AppBar, 'Kamp detayı'), findsOneWidget);
    });

    testWidgets('"Hedefleri yeniden öner" listeyi yeniler', (tester) async {
      await _open(tester, '/camps/edit?camp=c1');
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Hedef kilo (kg)'),
        '68',
      );
      await tester.tap(find.text('Hedefleri yeniden öner'));
      await tester.pumpAndSettle();
      expect(find.text('20.01.2030 (kg)'), findsOneWidget);
    });
  });

  test('veritabanı satırından hedefler tarih sırasıyla okunur', () {
    final camp = FightCamp.fromJson({
      'id': 'c1',
      'fighter_id': 'u3',
      'fight_id': 'f1',
      'version': 2,
      'status': 'active',
      'start_date': '2026-12-01',
      'end_date': '2027-01-20',
      'start_weight_kg': 76,
      'target_weight_kg': 70.3,
      'notes': null,
      'weight_targets': [
        {'target_date': '2026-12-15', 'target_kg': 73},
        {'target_date': '2026-12-08', 'target_kg': 74.5},
      ],
      'fights': {
        'event_name': 'Kafes 12',
        'fight_date': '2027-01-20',
        'opponent_id': 'o1',
        'weight_class_id': 1,
        'scheduled_rounds': 5,
        'result': null,
        'method': null,
        'opponents': {'full_name': 'Kerem Aydın'},
      },
    });
    expect(camp.targets.map((t) => t.kg), [74.5, 73]);
    expect(camp.rounds, 5);
    expect(camp.targetKg, 70.3);
  });

  group('Sağlık sekmesi', () {
    final today = DateUtils.dateOnly(DateTime.now());
    DateTime ago(int days) => today.subtract(Duration(days: days));

    Restriction flag(
      String note,
      DateTime start, {
      DateTime? end,
      String fighter = 'u3',
    }) => Restriction(
      id: note,
      fighterId: fighter,
      level: noSparring,
      startsOn: start,
      endsOn: end,
      publicNote: note,
    );

    Injury injury(String region, DateTime day, {String? status}) => Injury(
      id: region,
      fighterId: 'u3',
      categoryName: region,
      severity: 2,
      status: status ?? injuryActive,
      occurredOn: day,
    );

    PainReport pain(String note, DateTime at, {String fighter = 'u3'}) =>
        PainReport(
          id: note,
          fighterId: fighter,
          categoryName: 'Diz',
          painLevel: 5,
          note: note,
          isNew: true,
          createdAt: at,
        );

    final flags = [
      flag('Kamp bayrağı', ago(10), end: ago(8)),
      flag('Eski bayrak', ago(60), end: ago(40)),
      flag('Sonraki bayrak', today),
      flag('Başkasının bayrağı', ago(10), fighter: 'u9'),
    ];
    final injuries = [
      injury('Omuz', ago(10)),
      injury('Bilek', ago(40)),
      injury('Dirsek', ago(50), status: injuryHealed),
    ];
    final reports = [
      pain('Kamp ağrısı', ago(5).add(const Duration(hours: 9))),
      pain('Kamp öncesi ağrı', ago(30)),
      pain('Başkasının ağrısı', ago(5), fighter: 'u9'),
    ];

    Future<void> open(WidgetTester tester, FightCamp camp) async {
      await _open(
        tester,
        '/camps/c1',
        camp: camp,
        restrictions: flags,
        injuries: injuries,
        reports: reports,
      );
      await tester.ensureVisible(find.widgetWithText(Tab, 'Sağlık'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(Tab, 'Sağlık'));
      await tester.pumpAndSettle();
    }

    testWidgets('biten kamp yalnız kendi tarihlerini gösterir', (tester) async {
      await open(
        tester,
        _camp(
          status: 'completed',
          result: 'win',
          startDate: ago(20),
          endDate: ago(3),
        ),
      );
      expect(find.textContaining('Kamp bayrağı'), findsOneWidget);
      expect(find.textContaining('Eski bayrak'), findsNothing);
      expect(find.textContaining('Sonraki bayrak'), findsNothing);
      expect(find.textContaining('Başkasının'), findsNothing);
      expect(find.text('Omuz'), findsOneWidget);
      expect(find.text('Bilek'), findsNothing);
      expect(find.textContaining('Kamp ağrısı'), findsOneWidget);
      expect(find.textContaining('Kamp öncesi ağrı'), findsNothing);
      // Yalnız görüntüleme.
      expect(find.text('İncelendi'), findsNothing);
      expect(find.text('Bitir'), findsNothing);
      expect(find.text('Bitişi değiştir'), findsNothing);
    });

    testWidgets('açık kampta önceden kalan iyileşmemiş sakatlık da görünür', (
      tester,
    ) async {
      await open(
        tester,
        _camp(startDate: ago(20), endDate: today.add(const Duration(days: 20))),
      );
      expect(find.text('Omuz'), findsOneWidget);
      expect(find.text('Bilek'), findsOneWidget);
      expect(find.text('Dirsek'), findsNothing);
      await tester.tap(find.text('Omuz'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(AppBar, 'Sakatlık detayı'), findsOneWidget);
    });

    testWidgets('kayıt yokken boş metinler', (tester) async {
      await _open(tester, '/camps/c1');
      await tester.ensureVisible(find.widgetWithText(Tab, 'Sağlık'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(Tab, 'Sağlık'));
      await tester.pumpAndSettle();
      expect(find.text('Bu kampta bayrak yok'), findsOneWidget);
      expect(find.text('Bu kampta sakatlık yok'), findsOneWidget);
      expect(find.text('Bu kampta ağrı bildirimi yok'), findsOneWidget);
    });
  });

  group('kamp içeriği tarih aralığından gelir (BR-04)', () {
    final today = DateUtils.dateOnly(DateTime.now());
    // Biten kamp: 20 gün önce başladı, 3 gün önce bitti.
    final pastCamp = _camp(
      status: 'completed',
      result: 'win',
      startDate: today.subtract(const Duration(days: 20)),
      endDate: today.subtract(const Duration(days: 3)),
    );

    Future<void> tab(WidgetTester tester, String name) async {
      // Sekme çubuğu kaydırılabilir; dar ekranda sekme görünür yapılır.
      await tester.ensureVisible(find.widgetWithText(Tab, name));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(Tab, name));
      await tester.pumpAndSettle();
    }

    testWidgets('Antrenman sekmesi kamp dışındaki günü göstermez', (
      tester,
    ) async {
      await _open(
        tester,
        '/camps/c1',
        camp: _camp(
          startDate: today,
          endDate: today.add(const Duration(days: 30)),
        ),
        trainings: [
          _training('Kamp içi', today.add(const Duration(hours: 10))),
          _training('Kamp öncesi', today.subtract(const Duration(days: 1))),
        ],
      );
      await tab(tester, 'Antrenman');
      expect(find.text('Kamp içi'), findsOneWidget);
      expect(find.text('Kamp öncesi'), findsNothing);
      expect(find.text('Plan ekle'), findsOneWidget);
      // Kamp bu hafta başladı: önceki haftaya geçilemez.
      final prev = tester.widget<IconButton>(
        find.widgetWithIcon(IconButton, Icons.chevron_left),
      );
      expect(prev.onPressed, isNull);
    });

    testWidgets('biten kamp son haftasından açılır, ekleme yok', (
      tester,
    ) async {
      await _open(
        tester,
        '/camps/c1',
        camp: pastCamp,
        trainings: [
          _training(
            'Kampın son günleri',
            today.subtract(const Duration(days: 4)),
          ),
          _training('Kamptan sonra', today),
        ],
      );
      await tab(tester, 'Antrenman');
      expect(find.text('Plan ekle'), findsNothing);
      expect(find.text('Kamptan sonra'), findsNothing);
      final next = tester.widget<IconButton>(
        find.widgetWithIcon(IconButton, Icons.chevron_right),
      );
      expect(next.onPressed, isNull);
    });

    testWidgets('Sparring sekmesi kampın tarihleriyle süzülür', (tester) async {
      final app = await _open(
        tester,
        '/camps/c1',
        camp: pastCamp,
        sparrings: [
          _sparring(
            'Kamp içi partner',
            today.subtract(const Duration(days: 10)),
          ),
          _sparring('Yeni kamp partneri', today),
        ],
      );
      await tab(tester, 'Sparring');
      expect(find.text('Kamp içi partner'), findsOneWidget);
      expect(find.text('Yeni kamp partneri'), findsNothing);
      expect(find.text('Sparring ekle'), findsNothing);
      final filter = app.sparrings.filters.last;
      expect(filter.from, pastCamp.startDate);
      expect(filter.to, pastCamp.endDate);
    });
  });
}
