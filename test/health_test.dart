import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;
import 'package:roundzero/screens/home_screen.dart';
import 'package:roundzero/core/constants/team_role.dart';
import 'package:roundzero/core/errors/app_failure.dart';
import 'package:roundzero/core/router/app_router.dart';
import 'package:roundzero/models/fighter.dart';
import 'package:roundzero/models/fighter_profile.dart';
import 'package:roundzero/models/pain_report.dart';
import 'package:roundzero/models/sparring.dart';
import 'package:roundzero/repositories/health_repository.dart';

import 'helpers/fakes.dart';

PainReport _report(String id, {bool isNew = true, String fighter = 'u2'}) =>
    PainReport(
      id: id,
      fighterId: fighter,
      categoryName: 'Diz',
      painLevel: 7,
      note: 'Sol diz',
      isNew: isNew,
      createdAt: DateTime(2026, 12, 18, 9, 30),
    );

Injury _injury(String id, {String status = injuryActive}) => Injury(
  id: id,
  fighterId: 'u2',
  categoryName: 'Diz',
  severity: 3,
  status: status,
  occurredOn: DateTime(2026, 12, 10),
  diagnosisNote: 'Bağ zorlanması',
);

Future<TestApp> _open(
  WidgetTester tester,
  TeamRole role,
  String path, {
  List<PainReport> reports = const [],
  List<Injury> injuries = const [],
  List<InjuryUpdate> updates = const [],
  List<Restriction> restrictions = const [],
  AppFailure? failure,
  String userId = 'u2',
}) async {
  tester.view.physicalSize = const Size(400, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final app = TestApp(userId: userId, memberships: [membership(role)]);
  app.health.reports = reports;
  app.health.injuries = [...injuries];
  app.health.updates = [...updates];
  app.health.restrictions = [...restrictions];
  app.health.actionFailure = failure;
  app.fighters.fighters = [
    const Fighter(
      fullName: 'Ali Yılmaz',
      profile: FighterProfile(userId: 'u2'),
    ),
  ];
  await app.pump(tester);
  app.container.read(routerProvider).go(path);
  await tester.pumpAndSettle();
  return app;
}

Future<void> _tap(WidgetTester tester, String text) async {
  await tester.tap(find.text(text));
  await tester.pumpAndSettle();
}

void main() {
  test('ağrıyı yalnız Baş Antrenör ve Fizyo inceler', () {
    expect(canReviewPain(TeamRole.headCoach), isTrue);
    expect(canReviewPain(TeamRole.physio), isTrue);
    expect(canReviewPain(TeamRole.assistantCoach), isFalse);
    expect(canReviewPain(TeamRole.fighter), isFalse);
  });

  group('S21 ağrı bildirimi', () {
    testWidgets('bölge, şiddet, gönder: üç dokunuşta gider', (tester) async {
      final app = await _open(tester, TeamRole.fighter, '/pain/new');
      await _tap(tester, 'Diz');
      await _tap(tester, '7');
      await _tap(tester, 'Gönder');
      final sent = app.health.reported.single;
      expect(sent.categoryId, 1);
      expect(sent.level, 7);
      expect(sent.fighterId, 'u2');
      expect(sent.note, isNull);
    });

    testWidgets('bölge veya şiddet seçilmeden gönderilmez', (tester) async {
      final app = await _open(tester, TeamRole.fighter, '/pain/new');
      await _tap(tester, 'Gönder');
      expect(find.text('Ağrının bölgesini seç.'), findsOneWidget);
      await _tap(tester, 'Omuz');
      await _tap(tester, 'Gönder');
      expect(find.text('Ağrı şiddetini seç.'), findsOneWidget);
      expect(app.health.reported, isEmpty);
    });

    testWidgets('hata olursa seçimler kalır', (tester) async {
      final app = await _open(
        tester,
        TeamRole.fighter,
        '/pain/new',
        failure: const AppFailure('Bağlantı yok.'),
      );
      await _tap(tester, 'Diz');
      await _tap(tester, '4');
      await _tap(tester, 'Gönder');
      expect(find.text('Bağlantı yok.'), findsOneWidget);
      expect(app.health.reported, isEmpty);
      expect(find.text('Gönder'), findsOneWidget);
    });

    testWidgets('dövüşçü olmayan forma giremez, ana sayfaya döner', (
      tester,
    ) async {
      await _open(tester, TeamRole.physio, '/pain/new');
      expect(find.text('Gönder'), findsNothing);
      expect(find.byType(HomeScreen), findsOneWidget);
    });
  });

  group('S26 sağlık', () {
    testWidgets('Fizyo dövüşçü adıyla görür ve "İncelendi" der', (
      tester,
    ) async {
      final app = await _open(
        tester,
        TeamRole.physio,
        '/health',
        reports: [_report('p1')],
        userId: 'u3',
      );
      expect(find.text('Ali Yılmaz · Diz'), findsOneWidget);
      expect(find.textContaining('Ağrı 7/10'), findsOneWidget);
      await _tap(tester, 'İncelendi');
      expect(app.health.reviewed, ['p1']);
      expect(find.text('İncelendi'), findsNothing);
    });

    testWidgets('Baş Antrenör ağrıyı görür; ana sayfada Sağlık düğmesi var', (
      tester,
    ) async {
      await _open(
        tester,
        TeamRole.headCoach,
        '/home',
        reports: [_report('p1')],
        userId: 'u1',
      );
      await _tap(tester, 'Sağlık');
      expect(find.text('Ali Yılmaz · Diz'), findsOneWidget);
      expect(find.text('İncelendi'), findsOneWidget);
    });

    testWidgets('dövüşçü kendi bildirimini görür, inceleyemez', (tester) async {
      await _open(
        tester,
        TeamRole.fighter,
        '/health',
        reports: [_report('p1')],
      );
      expect(find.text('Ağrı bildirimlerim'), findsOneWidget);
      expect(find.text('Diz'), findsOneWidget);
      expect(find.text('Yeni'), findsOneWidget);
      expect(find.text('İncelendi'), findsNothing);
      expect(find.text('Ağrı bildir'), findsOneWidget);
    });

    testWidgets('boş durum ve inceleme hatası', (tester) async {
      await _open(tester, TeamRole.physio, '/health', userId: 'u3');
      expect(find.text('Ağrı bildirimi yok.'), findsOneWidget);
      expect(find.text('Aktif sakatlık yok'), findsOneWidget);
    });

    testWidgets('inceleme hatasında mesaj gösterilir, kayıt yeni kalır', (
      tester,
    ) async {
      final app = await _open(
        tester,
        TeamRole.physio,
        '/health',
        reports: [_report('p1')],
        failure: const AppFailure('Bu işlem için yetkin yok.'),
        userId: 'u3',
      );
      await _tap(tester, 'İncelendi');
      expect(find.text('Bu işlem için yetkin yok.'), findsOneWidget);
      expect(app.health.reviewed, isEmpty);
    });

    testWidgets('dövüşçü ana sayfadan ağrı bildirir', (tester) async {
      final app = await _open(tester, TeamRole.fighter, '/home');
      await _tap(tester, 'Ağrı bildir');
      await _tap(tester, 'Omuz');
      await _tap(tester, '2');
      await _tap(tester, 'Gönder');
      expect(app.health.reported.single.categoryId, 2);
    });
  });

  group('S26 sakatlıklar', () {
    testWidgets('aktifler üstte, iyileşenler ayrı başlıkta', (tester) async {
      await _open(
        tester,
        TeamRole.headCoach,
        '/health',
        injuries: [_injury('i1'), _injury('i2', status: injuryHealed)],
        userId: 'u1',
      );
      expect(find.text('Sakatlıklar'), findsOneWidget);
      expect(find.text('İyileşenler'), findsOneWidget);
      expect(find.text('Ali Yılmaz · Diz'), findsNWidgets(2));
      expect(find.text('Aktif sakatlık yok'), findsNothing);
      // Baş Antrenör yazamaz: ekleme düğmesi yok.
      expect(find.text('Sakatlık ekle'), findsNothing);
    });

    testWidgets('yalnız iyileşen varsa "Aktif sakatlık yok" yazar', (
      tester,
    ) async {
      await _open(
        tester,
        TeamRole.physio,
        '/health',
        injuries: [_injury('i2', status: injuryHealed)],
        userId: 'u3',
      );
      expect(find.text('Aktif sakatlık yok'), findsOneWidget);
      expect(find.text('Sakatlık ekle'), findsOneWidget);
    });

    testWidgets('dövüşçü kendi sakatlığını görür, ekleyemez', (tester) async {
      await _open(tester, TeamRole.fighter, '/health', injuries: [_injury('i1')]);
      expect(find.text('Diz'), findsOneWidget);
      expect(find.text('Sakatlık ekle'), findsNothing);
    });
  });

  group('yeni sakatlık', () {
    testWidgets('Fizyo kaydeder, detay ekranı açılır', (tester) async {
      final app = await _open(
        tester,
        TeamRole.physio,
        '/health/injuries/new',
        userId: 'u3',
      );
      await _tap(tester, 'Kaydet');
      expect(find.text('Dövüşçü seç.'), findsOneWidget);
      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ali Yılmaz').last);
      await tester.pumpAndSettle();
      await _tap(tester, 'Kaydet');
      expect(find.text('Sakatlığın bölgesini seç.'), findsOneWidget);
      await _tap(tester, 'Diz');
      await _tap(tester, 'Kaydet');
      expect(find.text('Şiddeti seç.'), findsOneWidget);
      await _tap(tester, '4');
      await _tap(tester, 'Kaydet');
      final saved = app.health.createdInjuries.single;
      expect((saved.fighterId, saved.categoryId, saved.severity), ('u2', 1, 4));
      expect(find.text('Sakatlık detayı'), findsOneWidget);
    });

    testWidgets('Baş Antrenör forma giremez', (tester) async {
      await _open(tester, TeamRole.headCoach, '/health/injuries/new', userId: 'u1');
      expect(find.byType(HomeScreen), findsOneWidget);
    });
  });

  group('S27 sakatlık detayı', () {
    testWidgets('boşken "Henüz güncelleme yok", Fizyo "İyileşti" ekler', (
      tester,
    ) async {
      final app = await _open(
        tester,
        TeamRole.physio,
        '/health/injuries/i1',
        injuries: [_injury('i1')],
        userId: 'u3',
      );
      expect(find.text('Henüz güncelleme yok'), findsOneWidget);
      expect(find.textContaining('Bağ zorlanması', skipOffstage: false), findsOneWidget);
      await tester.ensureVisible(find.text('Ekle'));
      await _tap(tester, 'Ekle');
      expect(find.text('Güncelleme notu yaz.'), findsOneWidget);
      await tester.tap(find.text('İyileşti'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Ağrısız, tam hareket');
      await tester.ensureVisible(find.text('Ekle'));
      await _tap(tester, 'Ekle');
      expect(app.health.addedUpdates.single, (
        injuryId: 'i1',
        status: injuryHealed,
        note: 'Ağrısız, tam hareket',
      ));
      expect(find.textContaining('Ağrısız, tam hareket'), findsOneWidget);
    });

    testWidgets('Baş Antrenör güncellemeleri okur, yazamaz', (tester) async {
      await _open(
        tester,
        TeamRole.headCoach,
        '/health/injuries/i1',
        injuries: [_injury('i1', status: injuryRecovering)],
        updates: [
          InjuryUpdate(
            id: 'x',
            status: injuryRecovering,
            note: 'Fizyoterapi başladı',
            createdAt: DateTime(2026, 12, 15, 9),
          ),
        ],
        userId: 'u1',
      );
      expect(find.textContaining('Fizyoterapi başladı', skipOffstage: false), findsOneWidget);
      expect(find.text('Güncelleme ekle'), findsNothing);
      expect(find.text('Ekle'), findsNothing);
    });

    testWidgets('güncelleme hatasında not korunur', (tester) async {
      final app = await _open(
        tester,
        TeamRole.physio,
        '/health/injuries/i1',
        injuries: [_injury('i1')],
        failure: const AppFailure('Bağlantı yok.'),
        userId: 'u3',
      );
      await tester.enterText(find.byType(TextField), 'Not');
      await tester.ensureVisible(find.text('Ekle'));
      await _tap(tester, 'Ekle');
      expect(find.text('Bağlantı yok.'), findsOneWidget);
      expect(find.text('Not'), findsWidgets);
      expect(app.health.addedUpdates, isEmpty);
    });

    testWidgets('olmayan sakatlık için boş durum', (tester) async {
      await _open(tester, TeamRole.physio, '/health/injuries/yok', userId: 'u3');
      expect(find.text('Sakatlık bulunamadı.'), findsOneWidget);
    });
  });

  group('S28 kısıtlama bayrakları', () {
    final today = DateUtils.dateOnly(DateTime.now());
    Restriction flag(
      String id, {
      String level = noSparring,
      DateTime? startsOn,
      DateTime? endsOn,
      String? note = 'Kontak yok',
    }) => Restriction(
      id: id,
      fighterId: 'u2',
      level: level,
      startsOn: startsOn ?? today.subtract(const Duration(days: 3)),
      endsOn: endsOn,
      publicNote: note,
    );

    test('yalnız Fizyo ve Baş Antrenör bayrak koyar', () {
      expect(canWriteRestriction(TeamRole.headCoach), isTrue);
      expect(canWriteRestriction(TeamRole.physio), isTrue);
      expect(canWriteRestriction(TeamRole.assistantCoach), isFalse);
      expect(canWriteRestriction(TeamRole.fighter), isFalse);
    });

    test('çakışan bayrak hatası anlaşılır mesaja çevrilir', () {
      expect(
        HealthRepository.failure(
          const PostgrestException(message: 'x', code: '23P01'),
        ).message,
        'Bu tarihlerde bu bayrak zaten var.',
      );
    });

    test('bitiş günü bayrağa dahildir', () {
      expect(flag('r', endsOn: today).endedBy(today), isFalse);
      expect(
        flag('r', endsOn: today.subtract(const Duration(days: 1))).endedBy(today),
        isTrue,
      );
      expect(flag('r').endedBy(today), isFalse);
    });

    testWidgets('boşken "Aktif bayrak yok", Fizyo ekleyebilir', (tester) async {
      await _open(tester, TeamRole.physio, '/health/restrictions', userId: 'u3');
      expect(find.text('Aktif bayrak yok'), findsOneWidget);
      expect(find.text('Bayrak ekle'), findsOneWidget);
    });

    testWidgets('Fizyo dövüşçü ve seviye seçip kaydeder', (tester) async {
      final app = await _open(
        tester,
        TeamRole.physio,
        '/health/restrictions/new',
        userId: 'u3',
      );
      await _tap(tester, 'Kaydet');
      expect(find.text('Dövüşçü seç.'), findsOneWidget);
      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ali Yılmaz').last);
      await tester.pumpAndSettle();
      await _tap(tester, 'Kaydet');
      expect(find.text('Seviyeyi seç.'), findsOneWidget);
      await _tap(tester, 'Sparring Yasak');
      expect(find.text('Tıbbi detay yazma: bu notu tüm ekip görür.'), findsOneWidget);
      await tester.enterText(find.byType(TextField).last, 'Kontak yok');
      await _tap(tester, 'Kaydet');
      final saved = app.health.createdRestrictions.single;
      expect(
        (saved.fighterId, saved.level, saved.startsOn, saved.endsOn, saved.note),
        ('u2', noSparring, today, null, 'Kontak yok'),
      );
      // Kayıttan sonra listeye dönülür ve yeni bayrak görünür.
      expect(find.text('Ali Yılmaz · Sparring Yasak'), findsOneWidget);
    });

    testWidgets('Baş Antrenör bayrağı bitirir; bugün son gün olur', (
      tester,
    ) async {
      final app = await _open(
        tester,
        TeamRole.headCoach,
        '/health/restrictions',
        restrictions: [flag('r1')],
        userId: 'u1',
      );
      await _tap(tester, 'Bitir');
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      final ended = app.health.endedRestrictions.single;
      expect((ended.id, ended.endsOn), ('r1', today));
      expect(find.text('Bitişi değiştir'), findsOneWidget);
    });

    testWidgets('biten bayrak ayrı listelenir', (tester) async {
      await _open(
        tester,
        TeamRole.physio,
        '/health/restrictions',
        restrictions: [
          flag('r1', endsOn: today.subtract(const Duration(days: 1))),
        ],
        userId: 'u3',
      );
      expect(find.text('Aktif bayrak yok'), findsOneWidget);
      expect(find.text('Biten bayraklar'), findsOneWidget);
      expect(find.text('Bitir'), findsNothing);
      expect(find.text('Bitişi değiştir'), findsNothing);
    });

    for (final role in [TeamRole.assistantCoach, TeamRole.fighter]) {
      testWidgets('${role.label} yalnız görür', (tester) async {
        await _open(
          tester,
          role,
          '/health/restrictions',
          restrictions: [flag('r1')],
        );
        expect(find.textContaining('Sparring Yasak'), findsOneWidget);
        expect(find.text('Bayrak ekle'), findsNothing);
        expect(find.text('Bitir'), findsNothing);
      });
    }

    testWidgets('Branş Antrenörü ana sayfadan açar, teşhis görmez', (
      tester,
    ) async {
      await _open(
        tester,
        TeamRole.assistantCoach,
        '/home',
        restrictions: [flag('r1')],
        injuries: [_injury('i1')],
      );
      await _tap(tester, 'Kısıtlama bayrakları');
      expect(find.textContaining('Kontak yok'), findsOneWidget);
      expect(find.textContaining('Bağ zorlanması'), findsNothing);
      // Geri dönüş Sağlık ekranına değil ana sayfaya olur.
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);
    });

    testWidgets('dövüşçü ana sayfasında aktif bayrağı görür', (tester) async {
      await _open(
        tester,
        TeamRole.fighter,
        '/home',
        restrictions: [flag('r1', level: lightContact), flag('r2')],
      );
      // En ağır bayrak gösterilir.
      expect(find.text('Sparring yapman yasak'), findsOneWidget);
      await _tap(tester, 'Sparring yapman yasak');
      // Listede kendi iki bayrağını da görür, adsız.
      expect(find.text('Sparring Yasak'), findsOneWidget);
      expect(find.text('Hafif Temas'), findsOneWidget);
      expect(find.text('Bayrak ekle'), findsNothing);
    });

    testWidgets('bitmiş veya başlamamış bayrak ana sayfada görünmez', (
      tester,
    ) async {
      await _open(
        tester,
        TeamRole.fighter,
        '/home',
        restrictions: [
          flag('r1', endsOn: today.subtract(const Duration(days: 1))),
          flag('r2', startsOn: today.add(const Duration(days: 2))),
        ],
      );
      expect(find.text('Sparring yapman yasak'), findsNothing);
    });

    testWidgets('sakatlık detayından "Bayrak koy" dövüşçüyü seçili getirir', (
      tester,
    ) async {
      final app = await _open(
        tester,
        TeamRole.headCoach,
        '/health/injuries/i1',
        injuries: [_injury('i1')],
        userId: 'u1',
      );
      await _tap(tester, 'Bayrak koy');
      await _tap(tester, 'Hafif Temas');
      await _tap(tester, 'Kaydet');
      expect(app.health.createdRestrictions.single.fighterId, 'u2');
      expect(find.text('Sakatlık detayı'), findsOneWidget);
    });

    testWidgets('kayıt hatasında form korunur', (tester) async {
      final app = await _open(
        tester,
        TeamRole.physio,
        '/health/restrictions/new?fighter=u2',
        failure: const AppFailure('Bağlantı yok.'),
        userId: 'u3',
      );
      await _tap(tester, 'Hafif Temas');
      await _tap(tester, 'Kaydet');
      expect(find.text('Bağlantı yok.'), findsOneWidget);
      expect(app.health.createdRestrictions, isEmpty);
    });
  });
}
