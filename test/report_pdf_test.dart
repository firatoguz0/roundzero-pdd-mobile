import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:roundzero/models/daily_entry.dart';
import 'package:roundzero/models/fight_camp.dart';
import 'package:roundzero/models/pain_report.dart';
import 'package:roundzero/models/report.dart';
import 'package:roundzero/models/sparring.dart';
import 'package:roundzero/models/training_session.dart';
import 'package:roundzero/models/weight_log.dart';
import 'package:roundzero/services/report_pdf.dart';

FightCamp _camp({
  String status = 'active',
  String event = 'Kafes 12',
  List<WeightTarget>? targets,
}) => FightCamp(
  id: 'c1',
  fighterId: 'u1',
  status: status,
  startDate: DateTime(2026, 12, 1),
  endDate: DateTime(2026, 12, 26),
  eventName: event,
  fightDate: DateTime(2026, 12, 27),
  opponentName: 'K. Aydın',
  startKg: 82.5,
  targetKg: 77.1,
  targets:
      targets ??
      [
        WeightTarget(DateTime(2026, 12, 8), 81),
        WeightTarget(DateTime(2026, 12, 15), 79.5),
        WeightTarget(DateTime(2026, 12, 26), 77.1),
      ],
);

WeightLog _log(int day, double kg, [String period = 'morning']) => WeightLog(
  id: '$period-$day',
  date: DateTime(2026, 12, day),
  period: period,
  kg: kg,
);

TrainingWeek _week(int day, int completed, int missed, int load) =>
    TrainingWeek(
      weekStart: DateTime(2026, 12, day),
      completed: completed,
      missed: missed,
      load: load,
    );

Injury _injury(String status) => Injury(
  id: status,
  fighterId: 'u1',
  categoryName: 'Diz',
  severity: 2,
  status: status,
  occurredOn: DateTime(2026, 12, 10),
);

const _noTraining = TrainingSummary([]);

CampReportData _empty({
  FightCamp? camp,
  TrainingSummary training = _noTraining,
  SparringSummary? sparring,
  List<WeightLog>? weights,
  List<DatedCheckin>? checkins,
  List<Injury>? injuries,
  String name = 'Emre Kaya',
}) => CampReportData(
  camp: camp ?? _camp(),
  fighterName: name,
  createdAt: DateTime(2026, 12, 22),
  training: training,
  trainings: const [],
  sparring: sparring,
  weights: weights,
  checkins: checkins,
  injuries: injuries,
);

/// Her bölümü dolu rapor; [trainings] uzun tabloyu dener.
CampReportData _full({int trainings = 16, String event = 'Kafes 12'}) =>
    CampReportData(
      camp: _camp(event: event),
      fighterName: 'Şükrü Iğdır Çağlayan',
      teamName: 'Kafes Gym',
      createdAt: DateTime(2026, 12, 22),
      training: TrainingSummary([
        _week(1, 4, 1, 2100),
        _week(8, 5, 0, 2800),
        _week(15, 4, 1, 2450),
        _week(22, 1, 0, 350),
      ]),
      trainings: [
        for (var i = 0; i < trainings; i++)
          TrainingSession(
            id: '$i',
            version: 1,
            fighterId: 'u1',
            type: i.isEven ? 'bjj' : 'conditioning',
            title: i == 1
                ? 'Çok uzun başlıklı bir güç ve kondisyon çalışması'
                : 'Yer çalışması',
            scheduledAt: DateTime(2026, 12, 22 - i % 21, 18),
            durationMin: 90,
            status: i == 2 ? 'missed' : 'completed',
            rpe: i == 2 ? null : 7,
          ),
      ],
      sparring: const SparringSummary(
        roundCount: 9,
        strikeDiff: 18,
        avgRating: 6.8,
      ),
      sparrings: [
        SparringSession(
          id: 's1',
          version: 1,
          fighterId: 'u1',
          date: DateTime(2026, 12, 19),
          partnerName: 'Can Ak',
          intensity: 'medium',
          rounds: const [
            SparringRound(
              id: 'r1',
              version: 1,
              roundNo: 1,
              strikesLanded: 24,
              strikesAbsorbed: 17,
            ),
          ],
        ),
      ],
      weights: [
        _log(1, 82.5),
        _log(5, 82),
        _log(9, 81.4),
        _log(13, 80.6),
        _log(17, 79.8),
        _log(22, 79),
        _log(17, 80.4, 'evening'),
      ],
      checkins: [
        for (var d = 1; d <= 22; d++)
          DatedCheckin(
            DateTime(2026, 12, d),
            DailyCheckin(
              fatigue: 1 + d % 5,
              sleepH: 6 + d % 4 / 2,
              waterL: d.isEven ? 3 : null,
            ),
          ),
      ],
      pains: [
        PainReport(
          id: 'p1',
          fighterId: 'u1',
          categoryName: 'Omuz',
          painLevel: 4,
          isNew: false,
          createdAt: DateTime(2026, 12, 12, 9, 30),
        ),
      ],
      injuries: [_injury('recovering')],
    );

ByteData _font(String name) =>
    ByteData.sublistView(File('assets/fonts/$name.ttf').readAsBytesSync());

Future<Uint8List> _pdf(CampReportData data) => buildReportPdf(
  data,
  regular: _font('Roboto-Regular'),
  bold: _font('Roboto-Bold'),
);

int _pages(Uint8List bytes) =>
    RegExp(r'/Type\s*/Page\b').allMatches(String.fromCharCodes(bytes)).length;

void main() {
  group('Değerlendirme cümleleri', () {
    test('verisi olmayan konu yazılmaz', () {
      expect(reportSentences(_empty()), isEmpty);
    });

    test('açık kampta kilo değişimi ve hedefe kalan', () {
      expect(reportSentences(_empty(weights: [_log(1, 82), _log(22, 79)])), [
        'Başlangıç kilosu 82,5 kg, son sabah tartısı 79 kg: 3,5 kg düşüş.',
        'Tartı hedefine (77,1 kg) 1,9 kg kaldı.',
      ]);
      expect(
        reportSentences(_empty(weights: [_log(22, 77)])).last,
        'Son sabah tartısı, tartı hedefinin (77,1 kg) üstünde değil.',
      );
      expect(
        reportSentences(_empty(weights: [_log(2, 83)])).first,
        endsWith('0,5 kg artış.'),
      );
    });

    test('resmi tartı varsa hedefe kalan yerine sonucu yazılır', () {
      List<String> after(double kg) => reportSentences(
        _empty(weights: [_log(22, 79), _log(26, kg, 'weigh_in')]),
      );
      expect(after(77.1), hasLength(2));
      expect(
        after(77.1).last,
        'Resmi tartı (26.12.2026) 77,1 kg: hedef tutturuldu.',
      );
      expect(
        after(77.5).last,
        'Resmi tartı (26.12.2026) 77,5 kg: hedefin 0,4 kg üstünde.',
      );
    });

    test('tartı günü ertelendiyse hedefe kalan yine yazılır', () {
      expect(
        reportSentences(
          _empty(weights: [_log(22, 79), _log(17, 79, 'weigh_in')]),
        ).skip(1),
        [
          'Tartı hedefine (77,1 kg) 1,9 kg kaldı.',
          'Resmi tartı (17.12.2026) 79 kg: hedefin 1,9 kg üstünde.',
        ],
      );
    });

    test('biten kampta hedefe kalan yazılmaz', () {
      final list = reportSentences(
        _empty(
          camp: _camp(status: 'completed'),
          weights: [_log(22, 79)],
        ),
      );
      expect(list, hasLength(1));
    });

    test('antrenman, günlük durum, sparring ve sakatlık sayıları', () {
      final list = reportSentences(
        _empty(
          training: TrainingSummary([
            _week(1, 9, 2, 2100),
            _week(8, 5, 0, 2800),
          ]),
          sparring: const SparringSummary(roundCount: 9, strikeDiff: -3),
          checkins: [
            DatedCheckin(
              DateTime(2026, 12, 2),
              const DailyCheckin(fatigue: 2, sleepH: 6),
            ),
            DatedCheckin(DateTime(2026, 12, 3), const DailyCheckin(fatigue: 4)),
          ],
          injuries: [_injury('healed'), _injury('active')],
        ),
      );
      expect(list, [
        'Sonucu girilen 16 antrenmandan 14 tanesi tamamlandı, 2 tanesi '
            'kaçırıldı (uyum %88).',
        'Antrenman yükü en yüksek hafta 08.12.2026 haftası (yük 2800).',
        '2 günlük kayda göre ortalama uyku 6,0 saat, ortalama yorgunluk 3,0/5.',
        '9 sparring rauntunda atılan ve yenilen vuruş farkı -3: yenilen daha '
            'fazla.',
        'Kamp döneminde 2 sakatlık kaydı var, 1 tanesi iyileşmedi.',
      ]);
      expect(reportSentences(_empty(injuries: [_injury('healed')])), [
        'Kamp döneminde 1 sakatlık kaydı var, iyileşti.',
      ]);
    });
  });

  test('dosya adı Türkçe harf ve boşluk içermez', () {
    expect(
      _empty(name: 'Şükrü İğdır  Çağ').fileName,
      'kamp-raporu-sukru-igdir-cag-2026-12-22.pdf',
    );
    expect(_empty(name: '李').fileName, 'kamp-raporu-2026-12-22.pdf');
  });

  test('eksen değerleri aralığı kapsar ve seyrektir', () {
    expect(axisTicks(77, 83), [77, 79, 81, 83]);
    expect(axisTicks(0, 2800), [0, 1000, 2000, 3000]);
    expect(axisTicks(70, 70), [70, 71]);
  });

  group('PDF', () {
    test('dolu rapor en az iki sayfa', () async {
      final bytes = await _pdf(_full());
      expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
      expect(_pages(bytes), greaterThanOrEqualTo(2));
    });

    test('kaydı olmayan kamp tek sayfa', () async {
      expect(_pages(await _pdf(_empty())), 1);
    });

    test('uzun tablo sayfalara bölünür', () async {
      expect(_pages(await _pdf(_full(trainings: 200))), greaterThan(5));
    });

    test('yazı tipinde olmayan harf ve emoji raporu bozmaz', () async {
      expect(
        _pages(await _pdf(_full(event: 'Kafes 🥊 李 Бой'))),
        greaterThan(1),
      );
    });

    test('hedefsiz ve tek tartılı kamp çizilir', () async {
      final data = _empty(
        camp: _camp(targets: []),
        weights: [_log(5, 80)],
      );
      // İkinci sayfada tartı tablosu var.
      expect(_pages(await _pdf(data)), 2);
    });
  });
}
