import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roundzero/screens/home_screen.dart';
import 'package:roundzero/core/constants/team_role.dart';
import 'package:roundzero/core/errors/app_failure.dart';
import 'package:roundzero/core/router/app_router.dart';
import 'package:roundzero/models/opponent.dart';
import 'package:roundzero/repositories/opponent_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

import 'helpers/fakes.dart';

Opponent _opponent(String id, String name, {String? stance}) => Opponent(
  id: id,
  version: 3,
  teamId: 't1',
  fullName: name,
  stance: stance,
  record: '10-2-0',
);

Future<TestApp> _open(
  WidgetTester tester,
  String path, {
  TeamRole role = TeamRole.headCoach,
  List<Opponent>? opponents,
}) async {
  useTallScreen(tester);
  final app = TestApp(userId: 'u1', memberships: [membership(role)]);
  app.opponents.opponents =
      opponents ??
      [
        _opponent('o1', 'Kerem Aydın', stance: 'southpaw'),
        _opponent('o2', 'Mert Can'),
      ];
  await app.pump(tester);
  app.container.read(routerProvider).go(path);
  await tester.pumpAndSettle();
  return app;
}

Finder _field(String label) => find.widgetWithText(TextFormField, label);

void main() {
  group('S29 rakip listesi', () {
    testWidgets('Baş Antrenör ana sayfadaki düğmeden girer, geri döner', (
      tester,
    ) async {
      await _open(tester, '/home');
      await tester.tap(find.widgetWithText(OutlinedButton, 'Rakipler'));
      await tester.pumpAndSettle();
      expect(find.text('Kerem Aydın'), findsOneWidget);

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);
    });

    testWidgets('ana sayfa düğmesi diğer rollerde yok', (tester) async {
      for (final role in [
        TeamRole.assistantCoach,
        TeamRole.physio,
        TeamRole.fighter,
      ]) {
        await _open(tester, '/home', role: role);
        expect(
          find.widgetWithText(OutlinedButton, 'Rakipler'),
          findsNothing,
          reason: role.label,
        );
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('ada göre arar; sonuç yoksa bunu yazar', (tester) async {
      await _open(tester, '/opponents');
      await tester.enterText(find.byType(TextField), 'mert');
      await tester.pumpAndSettle(const Duration(milliseconds: 500));
      expect(find.text('Mert Can'), findsOneWidget);
      expect(find.text('Kerem Aydın'), findsNothing);

      await tester.enterText(find.byType(TextField), 'yok');
      await tester.pumpAndSettle(const Duration(milliseconds: 500));
      expect(find.text('Aramaya uyan rakip yok.'), findsOneWidget);
    });

    testWidgets('duruşa göre süzer', (tester) async {
      await _open(tester, '/opponents');
      await tester.tap(find.byType(DropdownButtonFormField<String?>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Solak (Southpaw)').last);
      await tester.pumpAndSettle();
      expect(find.text('Kerem Aydın'), findsOneWidget);
      expect(find.text('Mert Can'), findsNothing);
    });

    testWidgets('boşken "Rakip eklenmemiş" ve Ekle', (tester) async {
      await _open(tester, '/opponents', opponents: []);
      expect(find.text('Rakip eklenmemiş'), findsOneWidget);
      await tester.tap(find.text('Ekle'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(AppBar, 'Yeni rakip'), findsOneWidget);
    });

    testWidgets('20\'şer yükler', (tester) async {
      await _open(
        tester,
        '/opponents',
        opponents: [
          for (var i = 10; i < 35; i++) _opponent('o$i', 'Rakip $i'),
        ],
      );
      final list = find.byType(Scrollable).last;
      await tester.scrollUntilVisible(
        find.text('Daha fazla yükle'),
        300,
        scrollable: list,
      );
      expect(find.text('Rakip 30'), findsNothing);

      await tester.ensureVisible(find.text('Daha fazla yükle'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Daha fazla yükle'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Rakip 34'),
        300,
        scrollable: list,
      );
      expect(find.text('Daha fazla yükle'), findsNothing);
    });
  });

  group('S30 rakip formu', () {
    testWidgets('ad zorunlu, reach 120–250; geçerliyse kaydeder', (
      tester,
    ) async {
      final app = await _open(tester, '/opponents/new');
      await tester.enterText(_field('Reach (cm)'), '90');
      await tester.tap(find.text('Kaydet'));
      await tester.pumpAndSettle();
      expect(find.text('Rakip adı zorunlu.'), findsOneWidget);
      expect(app.opponents.saved, isEmpty);

      await tester.enterText(_field('Ad soyad'), '  Ali Veli ');
      await tester.enterText(_field('Reach (cm)'), '185');
      await tester.tap(find.text('Kaydet'));
      await tester.pumpAndSettle();
      final saved = app.opponents.saved.single;
      expect(saved.fullName, 'Ali Veli');
      expect(saved.reachCm, 185);
      expect(saved.teamId, 't1');
      expect(find.widgetWithText(AppBar, 'Rakipler'), findsOneWidget);
    });

    testWidgets('eski sürüm: mesaj çıkar, yazılan kalır, sürüm gönderilir', (
      tester,
    ) async {
      final app = await _open(tester, '/opponents/o1');
      app.opponents.actionFailure = const AppFailure('Kayıt değişti, yenile.');
      await tester.enterText(_field('Notlar'), 'Sol kroşesi güçlü');
      await tester.tap(find.text('Kaydet'));
      await tester.pumpAndSettle();
      expect(find.text('Kayıt değişti, yenile.'), findsOneWidget);
      expect(find.text('Sol kroşesi güçlü'), findsOneWidget);
      expect(find.text('Yenile (yazdıkların silinir)'), findsOneWidget);

      app.opponents.actionFailure = null;
      await tester.tap(find.text('Kaydet'));
      await tester.pumpAndSettle();
      expect(app.opponents.saved.single.version, 3);
    });

    testWidgets('silme onay ister', (tester) async {
      final app = await _open(tester, '/opponents/o1');
      await tester.tap(find.text('Sil'));
      await tester.pumpAndSettle();
      expect(app.opponents.deleted, isEmpty);
      await tester.tap(find.widgetWithText(FilledButton, 'Sil'));
      await tester.pumpAndSettle();
      expect(app.opponents.deleted, ['o1']);
      expect(find.text('Kerem Aydın'), findsNothing);
    });

    testWidgets('Branş Antrenörü düzenler ama silemez', (tester) async {
      await _open(tester, '/opponents/o1', role: TeamRole.assistantCoach);
      expect(find.text('Kaydet'), findsOneWidget);
      expect(find.text('Sil'), findsNothing);
    });

    testWidgets('dövüşçü yalnız okur', (tester) async {
      await _open(tester, '/opponents/o1', role: TeamRole.fighter);
      expect(find.text('Kerem Aydın'), findsOneWidget);
      expect(find.byType(TextFormField), findsNothing);
      expect(find.text('Kaydet'), findsNothing);
      expect(find.text('Sil'), findsNothing);
    });

    testWidgets('bulunamayan kayıt', (tester) async {
      await _open(tester, '/opponents/yok');
      expect(find.text('Rakip bulunamadı.'), findsOneWidget);
    });
  });

  test('veritabanı hata kodları modül mesajlarına çevrilir', () {
    String message(String code) => OpponentRepository.failure(
      PostgrestException(message: 'x', code: code),
    ).message;

    expect(message('23503'), 'Maçı olan rakip silinemez.');
    expect(message('23514'), 'Değer aralık dışında.');
    expect(message('PT409'), 'Kayıt değişti, yenile.');
  });

  test('aramada joker karakterler düz metin sayılır', () {
    expect(OpponentRepository.escapeLike(r'a%b_c\'), r'a\%b\_c\\');
  });
}
