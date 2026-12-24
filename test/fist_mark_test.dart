import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roundzero/core/constants/team_role.dart';
import 'package:roundzero/core/errors/app_failure.dart';
import 'package:roundzero/core/router/app_router.dart';
import 'package:roundzero/models/training_session.dart';
import 'package:roundzero/widgets/fist_mark.dart';

import 'helpers/fakes.dart';

TrainingSession _session(String id, String status, {int day = -1}) {
  final now = DateTime.now();
  return TrainingSession(
    id: id,
    version: 1,
    fighterId: 'u2',
    type: 'striking',
    title: 'Pad $id',
    scheduledAt: DateTime(now.year, now.month, now.day + day, 10),
    durationMin: 60,
    status: status,
    rpe: status == 'completed' ? 5 : null,
  );
}

Future<TestApp> _open(
  WidgetTester tester, {
  required TeamRole role,
  required String path,
  List<TrainingSession> sessions = const [],
  Size size = const Size(400, 1400),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final app = TestApp(userId: 'u2', memberships: [membership(role)]);
  app.trainings.sessions = sessions;
  await app.pump(tester);
  app.container.read(routerProvider).go(path);
  await tester.pumpAndSettle();
  return app;
}

/// S23'te durumu (ve gerekirse RPE'yi) seçip kaydeder.
Future<void> _report(WidgetTester tester, String status, {int? rpe}) async {
  await tester.tap(
    find.descendant(
      of: find.byType(SegmentedButton<String>),
      matching: find.text(status),
    ),
  );
  await tester.pumpAndSettle();
  if (rpe != null) {
    await tester.tap(find.widgetWithText(ChoiceChip, '$rpe'));
    await tester.pumpAndSettle();
  }
  await tester.tap(find.text('Kaydet'));
  await tester.pumpAndSettle();
}

void main() {
  group('haftanın ilerlemesi', () {
    test('sayının eki okunuşuna uyar', () {
      expect(
        [for (var i = 0; i <= 10; i++) "$i'${ofSuffix(i)}"],
        [
          "0'ı", "1'i", "2'si", "3'ü", "4'ü", "5'i", //
          "6'sı", "7'si", "8'i", "9'u", "10'u",
        ],
      );
      expect(ofSuffix(20), 'si');
      expect(ofSuffix(13), 'ü');
    });

    test('iptal edilen sayılmaz; eski haftada "O hafta" yazar', () {
      final day = DateTime(2026, 12, 25, 10); // cuma
      final progress = WeekProgress.of([
        _session('1', 'completed'),
        _session('2', 'completed'),
        _session('3', 'missed'),
        _session('4', 'planned'),
        _session('5', 'cancelled'),
      ], day);
      expect(
        progress.sentence(DateTime(2026, 12, 27)),
        "Bu hafta 4 antrenmanın 2'si tamam.",
      );
      expect(
        progress.sentence(DateTime(2026, 12, 28)),
        "O hafta 4 antrenmanın 2'si tamam.",
      );
    });
  });

  group('"Eline sağlık!" kartı', () {
    final week = [
      _session('s1', 'planned'),
      _session('s2', 'completed'),
      _session('s3', 'completed'),
      _session('s4', 'planned'),
      _session('s5', 'cancelled'),
    ];

    testWidgets('ilk "Tamamlandı"da yeni sayıyla açılır, "Tamam" kapatır', (
      tester,
    ) async {
      final app = await _open(
        tester,
        role: TeamRole.fighter,
        path: '/training/s1',
        sessions: week,
      );
      await tester.tap(find.text('Tamamlandı'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ChoiceChip, '7'));
      await tester.tap(find.text('Kaydet'));
      await tester.pumpAndSettle();

      expect(app.trainings.reports.single.status, 'completed');
      expect(find.text('Eline sağlık!'), findsOneWidget);
      expect(find.byType(FistMark), findsOneWidget);
      expect(find.textContaining("4 antrenmanın 3'ü tamam."), findsOneWidget);
      expect(find.text('Kaydedildi'), findsNothing);

      await tester.tap(find.text('Tamam'));
      await tester.pumpAndSettle();
      expect(find.text('Eline sağlık!'), findsNothing);
    });

    testWidgets('hafta okunamazsa kart sayısız açılır', (tester) async {
      final app = await _open(
        tester,
        role: TeamRole.fighter,
        path: '/training/s1',
        sessions: week,
      );
      app.trainings.weekFailure = const AppFailure('Bağlantı yok.');
      await _report(tester, 'Tamamlandı', rpe: 7);

      expect(find.text('Eline sağlık!'), findsOneWidget);
      expect(find.textContaining('antrenmanın'), findsNothing);
    });

    testWidgets('"Kaçırıldı"da kart yok', (tester) async {
      await _open(
        tester,
        role: TeamRole.fighter,
        path: '/training/s1',
        sessions: week,
      );
      await _report(tester, 'Kaçırıldı');
      expect(find.text('Eline sağlık!'), findsNothing);
      expect(find.text('Kaydedildi'), findsOneWidget);
    });

    testWidgets('tamamlanmış kaydı düzeltirken kart yok', (tester) async {
      await _open(
        tester,
        role: TeamRole.fighter,
        path: '/training/s2',
        sessions: week,
      );
      await tester.tap(find.widgetWithText(ChoiceChip, '8'));
      await tester.tap(find.text('Kaydet'));
      await tester.pumpAndSettle();
      expect(find.text('Eline sağlık!'), findsNothing);
      expect(find.text('Kaydedildi'), findsOneWidget);
    });
  });

  group('boş ekranlar', () {
    testWidgets('antrenman: yumruk; yönlendirme yalnız planlayana', (
      tester,
    ) async {
      await _open(tester, role: TeamRole.headCoach, path: '/training');
      expect(find.byType(FistMark), findsOneWidget);
      expect(find.text('Haftanın ilk antrenmanını planla.'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());

      await _open(tester, role: TeamRole.fighter, path: '/training');
      expect(find.byType(FistMark), findsOneWidget);
      expect(find.text('Haftanın ilk antrenmanını planla.'), findsNothing);
    });

    testWidgets('sparring: yumruk; arama sonucu boşsa yumruk yok', (
      tester,
    ) async {
      await _open(tester, role: TeamRole.assistantCoach, path: '/sparring');
      expect(find.byType(FistMark), findsOneWidget);
      expect(find.text('İlk kaydı ekleyerek başla.'), findsOneWidget);

      await tester.enterText(find.byType(TextField).first, 'yok');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(find.text('Aramaya uyan kayıt yok.'), findsOneWidget);
      expect(find.byType(FistMark), findsNothing);
    });

    testWidgets('küçük ekranda taşmaz', (tester) async {
      await _open(
        tester,
        role: TeamRole.assistantCoach,
        path: '/sparring',
        size: const Size(360, 460),
      );
      // Taşma olsaydı test hata verirdi.
      expect(find.byType(FistMark), findsOneWidget);
    });
  });
}
