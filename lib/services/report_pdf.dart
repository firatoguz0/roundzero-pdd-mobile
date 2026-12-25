import 'dart:math';
import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../models/daily_entry.dart';
import '../models/dashboard.dart' show daysUntil;
import '../models/fight_camp.dart';
import '../models/pain_report.dart';
import '../models/report.dart';
import '../models/sparring.dart';
import '../models/training_session.dart';
import '../models/weight_log.dart';
import '../repositories/health_repository.dart' show painReportLimit;

const _red = PdfColor.fromInt(0xFFE5383B);
const _data = PdfColor.fromInt(0xFF3B82F6);
const _ink = PdfColor.fromInt(0xFF1A1A1A);
const _muted = PdfColor.fromInt(0xFF5E5E5E);
const _line = PdfColor.fromInt(0xFFD9D9D9);
const _box = PdfColor.fromInt(0xFFF3F3F3);

/// Kamp raporunun PDF'i (FR-38, docs/modules/reporting.md): ilk sayfada özet,
/// değerlendirme ve grafikler, sonraki sayfalarda kayıt tabloları. Yalnız
/// [data]'yı çizer; veri okumaz, dosyayı bir yere yazmaz.
Future<Uint8List> buildReportPdf(
  CampReportData data, {
  required ByteData regular,
  required ByteData bold,
}) {
  final document = pw.Document(
    title: 'Kamp raporu - ${data.fighterName}',
    creator: 'RoundZero',
  );
  final tables = _tables(data);
  document.addPage(
    pw.MultiPage(
      pageTheme: pw.PageTheme(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(36),
        theme:
            pw.ThemeData.withFont(
              base: pw.Font.ttf(regular),
              bold: pw.Font.ttf(bold),
            ).copyWith(
              defaultTextStyle: const pw.TextStyle(fontSize: 10, color: _ink),
            ),
      ),
      maxPages: 100,
      footer: _footer,
      build: (context) => [
        _header(data),
        pw.SizedBox(height: 14),
        _stats(data),
        ..._sentences(data),
        ..._charts(data),
        if (tables.isNotEmpty) pw.NewPage(),
        ...tables,
      ],
    ),
  );
  return document.save();
}

pw.TextStyle get _small => const pw.TextStyle(fontSize: 8.5, color: _muted);
pw.TextStyle _bold(double size) =>
    pw.TextStyle(fontSize: size, fontWeight: pw.FontWeight.bold);

pw.Widget _footer(pw.Context context) => pw.Padding(
  padding: const pw.EdgeInsets.only(top: 10),
  child: pw.Row(
    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
    children: [
      pw.Text(
        'Bu dosya kişisel veri ve sağlık verisi içerebilir.',
        style: _small,
      ),
      pw.Text('${context.pageNumber} / ${context.pagesCount}', style: _small),
    ],
  ),
);

pw.Widget _header(CampReportData data) {
  final camp = data.camp;
  final days = daysUntil(camp.fightDate, data.createdAt);
  final result = resultLabels[camp.result];
  final method = methodLabels[camp.method];
  return pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.stretch,
    children: [
      pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(data.fighterName, style: _bold(20)),
                pw.Text(
                  'Kamp raporu · ${formatDate(camp.startDate)} – '
                  '${formatDate(camp.endDate)}',
                  style: _small,
                ),
              ],
            ),
          ),
          pw.SizedBox(width: 16),
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Text('RoundZero', style: _bold(11)),
              if (data.teamName != null) pw.Text(data.teamName!, style: _small),
              pw.Text(formatDate(data.createdAt), style: _small),
            ],
          ),
        ],
      ),
      pw.Container(
        height: 3,
        color: _red,
        margin: const pw.EdgeInsets.symmetric(vertical: 8),
      ),
      pw.Text(
        [
          camp.eventName,
          if (camp.opponentName != null) 'rakip ${camp.opponentName}',
          'maç ${formatDate(camp.fightDate)}',
          if (camp.isOpen && days > 0) '$days gün kaldı',
          if (result != null)
            'sonuç: $result${method == null ? '' : ' ($method)'}',
        ].join(' · '),
      ),
    ],
  );
}

pw.Widget _stats(CampReportData data) {
  final mornings = data.weightsOf('morning');
  final compliance = data.training.compliance;
  final total = data.training.completed + data.training.missed;
  final items = [
    if (data.weights != null)
      (
        'Son sabah kilosu',
        mornings.isEmpty ? '–' : reportKg(mornings.last.kg),
        'hedef ${reportKg(data.camp.targetKg)}',
      ),
    (
      'Antrenman uyumu',
      compliance == null ? '–' : '%$compliance',
      total == 0 ? 'kayıt yok' : '${data.training.completed} / $total',
    ),
    if (data.sparrings != null)
      (
        'Sparring',
        '${data.sparring?.roundCount ?? 0} raunt',
        data.sparring == null
            ? 'kayıt yok'
            : 'vuruş farkı ${signed(data.sparring!.strikeDiff)}',
      ),
    if (data.checkins != null)
      (
        'Ortalama uyku',
        data.avgSleep == null ? '–' : '${formatDecimal(data.avgSleep)} saat',
        data.avgFatigue == null
            ? 'kayıt yok'
            : 'yorgunluk ${formatDecimal(data.avgFatigue)}/5',
      ),
  ];
  return pw.Row(
    children: [
      for (final (i, (label, value, detail)) in items.indexed) ...[
        if (i > 0) pw.SizedBox(width: 8),
        pw.Expanded(
          child: pw.Container(
            padding: const pw.EdgeInsets.all(8),
            decoration: const pw.BoxDecoration(
              color: _box,
              borderRadius: pw.BorderRadius.all(pw.Radius.circular(6)),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(label, style: _small),
                pw.Text(value, style: _bold(15)),
                pw.Text(detail, style: _small),
              ],
            ),
          ),
        ),
      ],
    ],
  );
}

pw.Widget _title(String text) => pw.Padding(
  padding: const pw.EdgeInsets.only(top: 16, bottom: 6),
  child: pw.Text(text, style: _bold(13)),
);

List<pw.Widget> _sentences(CampReportData data) {
  final sentences = reportSentences(data);
  return [
    _title('Değerlendirme'),
    if (sentences.isEmpty) pw.Text('Kamp döneminde kayıt yok.'),
    for (final s in sentences)
      pw.Padding(
        padding: const pw.EdgeInsets.only(bottom: 3),
        child: pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Container(
              width: 4,
              height: 4,
              margin: const pw.EdgeInsets.only(top: 4, right: 7),
              decoration: const pw.BoxDecoration(
                color: _red,
                shape: pw.BoxShape.circle,
              ),
            ),
            pw.Expanded(child: pw.Text(s)),
          ],
        ),
      ),
  ];
}

List<pw.Widget> _charts(CampReportData data) {
  final mornings = data.weightsOf('morning');
  final weeks = data.training.weeks;
  return [
    if (mornings.isNotEmpty) ...[
      _title('Kilo (kg)'),
      pw.SizedBox(height: 150, child: _weightChart(data.camp, mornings)),
      pw.SizedBox(height: 4),
      pw.Text(
        data.camp.targets.isEmpty
            ? 'Çizgi: sabah tartıları.'
            : 'Kırmızı çizgi: sabah tartıları. Noktalı gri çizgi: hedef.',
        style: _small,
      ),
    ],
    if (weeks.any((w) => w.load > 0)) ...[
      _title('Haftalık antrenman yükü'),
      pw.SizedBox(height: 130, child: _loadChart(weeks)),
      pw.SizedBox(height: 4),
      pw.Text(
        'Süre (dk) × zorluk (RPE), haftanın ilk gününe göre.',
        style: _small,
      ),
    ],
  ];
}

/// Eksen değerleri: [low]'dan başlayıp [high]'ı içine alacak kadar, en çok 5
/// aralık.
List<int> axisTicks(int low, int high) {
  final span = max(1, high - low);
  const steps = [1, 2, 5];
  for (var power = 1; ; power *= 10) {
    for (final s in steps) {
      final step = s * power;
      if (span <= step * 5) {
        return [for (var i = 0; i <= (span / step).ceil(); i++) low + i * step];
      }
    }
  }
}

pw.Widget _weightChart(FightCamp camp, List<WeightLog> mornings) {
  double x(DateTime d) => daysUntil(d, camp.startDate).toDouble();
  final days = max(1, daysUntil(camp.endDate, camp.startDate));
  final target = [
    if (camp.targets.isNotEmpty) ...[
      pw.PointChartValue(0, camp.startKg),
      for (final t in camp.targets)
        if (x(t.date) > 0 && x(t.date) <= days)
          pw.PointChartValue(x(t.date), t.kg),
    ],
  ];
  final actual = [
    for (final l in mornings) pw.PointChartValue(x(l.date), l.kg),
  ];
  final all = [
    for (final v in [...actual, ...target]) v.y,
  ];
  final ticks = axisTicks(all.reduce(min).floor(), all.reduce(max).ceil());
  final middle = days ~/ 2;

  return pw.Chart(
    grid: pw.CartesianGrid(
      xAxis: pw.FixedAxis<int>(
        [0, if (middle > 0) middle, days],
        format: (v) => DateFormat('dd.MM').format(
          DateTime(
            camp.startDate.year,
            camp.startDate.month,
            camp.startDate.day + v.toInt(),
          ),
        ),
        textStyle: _small,
        color: _line,
      ),
      yAxis: pw.FixedAxis<int>(
        ticks,
        divisions: true,
        divisionsColor: _line,
        textStyle: _small,
        color: _line,
      ),
    ),
    datasets: [
      if (target.isNotEmpty)
        pw.LineDataSet(
          data: target,
          color: _muted,
          pointColor: _muted,
          pointSize: 2.5,
          lineWidth: 1,
        ),
      pw.LineDataSet(
        data: actual,
        color: _data,
        pointColor: _data,
        pointSize: 2,
        // Tek tartıda çizgi olmaz, nokta görünür.
        drawPoints: actual.length == 1,
      ),
    ],
  );
}

pw.Widget _loadChart(List<TrainingWeek> weeks) {
  final ticks = axisTicks(0, weeks.map((w) => w.load).reduce(max));
  return pw.Chart(
    grid: pw.CartesianGrid(
      xAxis: pw.FixedAxis.fromStrings(
        [for (final w in weeks) DateFormat('dd.MM').format(w.weekStart)],
        marginStart: 24,
        marginEnd: 24,
        textStyle: _small,
        color: _line,
      ),
      yAxis: pw.FixedAxis<int>(
        ticks,
        divisions: true,
        divisionsColor: _line,
        textStyle: _small,
        color: _line,
      ),
    ),
    datasets: [
      pw.BarDataSet(
        color: _data,
        width: 18,
        data: [
          for (final (i, w) in weeks.indexed)
            pw.PointChartValue(i.toDouble(), w.load.toDouble()),
        ],
      ),
    ],
  );
}

/// Kaydı olan tablolar; kaydı veya izni olmayan yazılmaz.
List<pw.Widget> _tables(CampReportData data) => [
  if (data.trainings.isNotEmpty)
    ..._table(
      'Antrenmanlar',
      ['Tarih', 'Tür', 'Başlık', 'Süre', 'RPE', 'Durum'],
      [
        for (final s in data.trainings)
          [
            DateFormat('dd.MM.yyyy HH:mm').format(s.scheduledAt),
            trainingTypeLabels[s.type] ?? s.type,
            s.title,
            '${s.durationMin} dk',
            s.rpe == null ? '–' : '${s.rpe}',
            s.statusLabel(DateTime.now()),
          ],
      ],
      widths: {0: 2, 1: 1.4, 2: 3, 3: 1, 4: 0.8, 5: 1.6},
    ),
  if (data.sparrings?.isNotEmpty ?? false)
    ..._table(
      'Sparring',
      ['Tarih', 'Partner', 'Yoğunluk', 'Raunt', 'Atılan', 'Yenilen', 'Fark'],
      [
        for (final s in data.sparrings!)
          [
            formatDate(s.date),
            s.partnerName,
            intensityLabels[s.intensity] ?? s.intensity,
            '${s.rounds.length}',
            '${s.rounds.fold(0, (sum, r) => sum + r.strikesLanded)}',
            '${s.rounds.fold(0, (sum, r) => sum + r.strikesAbsorbed)}',
            signed(strikeDiff(s.rounds)),
          ],
      ],
      widths: {0: 1.5, 1: 2.6, 2: 1.4, 3: 1, 4: 1, 5: 1.1, 6: 0.9},
    ),
  ..._dailyTable(data),
  if (data.pains?.isNotEmpty ?? false)
    ..._table(
      data.pains!.length < painReportLimit
          ? 'Ağrı bildirimleri'
          : 'Ağrı bildirimleri (en yeni $painReportLimit)',
      ['Tarih', 'Bölge', 'Şiddet', 'Durum'],
      [
        for (final p in data.pains!)
          [
            formatPainTime(p.createdAt),
            p.categoryName,
            '${p.painLevel}/$maxPain',
            p.isNew ? 'Yeni' : 'İncelendi',
          ],
      ],
    ),
  if (data.injuries?.isNotEmpty ?? false)
    ..._table(
      'Sakatlıklar',
      ['Tarih', 'Bölge', 'Şiddet', 'Durum'],
      [
        for (final i in data.injuries!)
          [
            formatDate(i.occurredOn),
            i.categoryName,
            '${i.severity}/$maxSeverity',
            injuryStatusLabels[i.status] ?? i.status,
          ],
      ],
    ),
];

/// Tartı ve günlük durum tek tabloda, gün başına bir satır, yeniden eskiye.
List<pw.Widget> _dailyTable(CampReportData data) {
  final weights = <String, Map<String, double>>{};
  for (final l in data.weights ?? const <WeightLog>[]) {
    (weights[isoDate(l.date)] ??= {})[l.period] = l.kg;
  }
  final checkins = <String, DailyCheckin>{
    for (final c in data.checkins ?? const <DatedCheckin>[])
      isoDate(c.date): c.checkin,
  };
  final days = {...weights.keys, ...checkins.keys}.toList()
    ..sort((a, b) => b.compareTo(a));
  if (days.isEmpty) return const [];
  String kg(double? v) => v == null ? '–' : reportKg(v);
  return _table(
    'Kilo ve günlük durum',
    ['Tarih', 'Sabah', 'Akşam', 'Resmi tartı', 'Uyku', 'Yorgunluk', 'Su'],
    [
      for (final d in days)
        [
          formatDate(DateTime.parse(d)),
          kg(weights[d]?['morning']),
          kg(weights[d]?['evening']),
          kg(weights[d]?['weigh_in']),
          checkins[d]?.sleepH == null
              ? '–'
              : '${formatDecimal(checkins[d]!.sleepH)} saat',
          checkins[d] == null ? '–' : '${checkins[d]!.fatigue}/5',
          checkins[d]?.waterL == null
              ? '–'
              : '${formatDecimal(checkins[d]!.waterL)} L',
        ],
    ],
  );
}

List<pw.Widget> _table(
  String title,
  List<String> headers,
  List<List<String>> rows, {
  Map<int, double>? widths,
}) => [
  // Başlık sayfanın dibinde tablosuz kalmasın.
  pw.NewPage(freeSpace: 90),
  _title(title),
  pw.TableHelper.fromTextArray(
    headers: headers,
    data: rows,
    headerStyle: _bold(9),
    cellStyle: const pw.TextStyle(fontSize: 9, color: _ink),
    headerDecoration: const pw.BoxDecoration(color: _box),
    headerAlignment: pw.Alignment.centerLeft,
    cellAlignment: pw.Alignment.centerLeft,
    cellPadding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 3.5),
    border: const pw.TableBorder(
      bottom: pw.BorderSide(color: _line, width: 0.5),
      horizontalInside: pw.BorderSide(color: _line, width: 0.5),
    ),
    columnWidths: widths == null
        ? {
            for (var i = 0; i < headers.length; i++)
              i: const pw.FlexColumnWidth(),
          }
        : {for (final e in widths.entries) e.key: pw.FlexColumnWidth(e.value)},
  ),
];
