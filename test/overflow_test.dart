import 'dart:io';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roundzero/core/constants/team_role.dart';
import 'package:roundzero/core/router/app_router.dart';
import 'package:roundzero/core/router/route_access.dart';
import 'package:roundzero/core/router/screens.dart';
import 'package:roundzero/models/analysis.dart';
import 'package:roundzero/models/app_notification.dart';
import 'package:roundzero/models/daily_entry.dart';
import 'package:roundzero/models/fight_camp.dart';
import 'package:roundzero/models/fighter.dart';
import 'package:roundzero/models/fighter_profile.dart';
import 'package:roundzero/models/opponent.dart';
import 'package:roundzero/models/pain_report.dart';
import 'package:roundzero/models/report.dart';
import 'package:roundzero/models/sparring.dart';
import 'package:roundzero/models/team_invite.dart';
import 'package:roundzero/models/team_member.dart';
import 'package:roundzero/models/training_session.dart';
import 'package:roundzero/models/weight_log.dart';
import 'package:roundzero/screens/home/widgets/week_strip_view.dart';

import 'helpers/fakes.dart';

/// NFR-02: 360 ve 430 dp genişlikte taşma yok. Ekran listesi `screens`ten
/// geldiği için yeni eklenen ekran kendiliğinden denetlenir.
const _sizes = [Size(360, 640), Size(430, 932)];

/// Durum çubuğu ve üç düğmeli gezinme çubuğu (güvenli alan).
const _systemBars = FakeViewPadding(top: 24, bottom: 48);
const _keyboard = FakeViewPadding(bottom: 300);

const _longName = 'Muhammed Abdülkerim Hacıosmanoğlu';
const _longTeam = 'Karadeniz Ereğli Karma Dövüş Sanatları Kulübü';
final _longNote = 'Uzun bir not: gardı düşük, sol kroşeye açık. ' * 6;

final _now = DateTime.now();
DateTime _day(int offset, [int hour = 0]) =>
    DateTime(_now.year, _now.month, _now.day + offset, hour);

/// `screens` içindeki örnek adreslerin deneme verisindeki karşılığı.
const _realPaths = {
  '/team/members/ornek': '/team/members/m2',
  '/fighters/ornek': '/fighters/u2',
  '/camps/ornek/weight': '/camps/c1/weight',
  '/camps/ornek': '/camps/c1',
  '/training/ornek': '/training/t1',
  '/sparring/ornek': '/sparring/p1',
  '/health/injuries/ornek': '/health/injuries/i1',
  '/opponents/ornek': '/opponents/o1',
  '/fights/ornek/analysis': '/fights/f1/analysis',
};

/// Aynı ekranın başka hâlleri.
const _extraPaths = [
  '/camps/c2',
  '/camps/edit?camp=c1',
  '/training/t2',
  '/training/t3',
  '/sparring/p2',
  '/reports?fighter=u2',
];

const _authPaths = ['/login', '/register', '/forgot'];

void main() {
  setUpAll(() async {
    // Test yazı tipi her harfi kare çizer; gerçek genişlik için Roboto gerekir.
    final roboto = FontLoader('Roboto');
    for (final file in ['Regular', 'Bold']) {
      final bytes = File('assets/fonts/Roboto-$file.ttf').readAsBytesSync();
      roboto.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await roboto.load();
  });

  for (final size in _sizes) {
    for (final scale in [1.0, 1.3]) {
      final label =
          '${size.width.round()} dp${scale == 1 ? '' : ', büyük yazı'}';

      group(label, () {
        for (final role in TeamRole.values) {
          testWidgets('${role.label}: uzun veriyle ekranlar', (tester) async {
            _setScreen(tester, size, scale);
            final app = _app(role);
            final problems = await _visit(tester, app, _pathsFor(role));
            expect(problems, isEmpty, reason: problems.join('\n'));
          });

          testWidgets('${role.label}: kayıt yokken ekranlar', (tester) async {
            _setScreen(tester, size, scale);
            final app = _app(role, empty: true);
            final problems = await _visit(tester, app, [
              for (final s in screens)
                if (!s.pattern.contains(':') &&
                    !_authPaths.contains(s.pattern) &&
                    canAccess(role, s.pattern))
                  s.pattern,
            ]);
            expect(problems, isEmpty, reason: problems.join('\n'));
          });
        }

        testWidgets('oturumsuz ve takımsız ekranlar', (tester) async {
          _setScreen(tester, size, scale);
          final signedOut = TestApp();
          var problems = await _visit(tester, signedOut, _authPaths);
          expect(problems, isEmpty, reason: problems.join('\n'));
          await tester.pumpWidget(const SizedBox());
          problems = await _visit(tester, TestApp(userId: 'u2'), [
            '/onboarding',
            '/reports',
            '/settings',
          ]);
          expect(problems, isEmpty, reason: problems.join('\n'));
        });

        testWidgets('grafik sayıları, haftalık kutular, ipucu', (tester) async {
          _setScreen(tester, size, scale);
          await _checkReadable(tester);
        });

        testWidgets('pencereler', (tester) async {
          _setScreen(tester, size, scale);
          final problems = await _dialogs(tester);
          expect(problems, isEmpty, reason: problems.join('\n'));
        });
      });
    }

    group('${size.width.round()} dp, klavye açık', () {
      testWidgets('giriş ve takım formları', (tester) async {
        _setScreen(tester, size, 1);
        var problems = await _typeInForms(tester, TestApp(), _authPaths);
        expect(problems, isEmpty, reason: problems.join('\n'));
        await tester.pumpWidget(const SizedBox());
        problems = await _typeInForms(tester, TestApp(userId: 'u2'), [
          '/onboarding',
        ]);
        expect(problems, isEmpty, reason: problems.join('\n'));
      });

      const forms = {
        TeamRole.headCoach: [
          '/profile',
          '/settings/password',
          '/team/invites',
          '/camps/edit',
          '/camps/edit?camp=c1',
          '/training/new',
          '/sparring/new',
          '/sparring/p1',
          '/health/restrictions/new',
          '/opponents/new',
          '/opponents/o1',
          '/fights/f1/analysis',
        ],
        TeamRole.physio: ['/health/injuries/new', '/health/injuries/i1'],
        TeamRole.fighter: ['/profile', '/daily', '/pain/new', '/training/t1'],
      };
      for (final MapEntry(key: role, value: paths) in forms.entries) {
        testWidgets('${role.label} formları', (tester) async {
          _setScreen(tester, size, 1);
          final problems = await _typeInForms(tester, _app(role), paths);
          expect(problems, isEmpty, reason: problems.join('\n'));
        });
      }
    });
  }
}

void _setScreen(WidgetTester tester, Size size, double textScale) {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = size
    ..padding = _systemBars
    ..viewPadding = _systemBars;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
}

List<String> _pathsFor(TeamRole role) => [
  for (final s in screens)
    if (!_authPaths.contains(s.pattern) && canAccess(role, s.pattern))
      _realPaths[s.example] ?? s.example,
  for (final path in _extraPaths)
    if (canAccess(role, Uri.parse(path).path)) path,
];

/// Çizim hatalarını (taşma dahil) toplayarak [body]yi çalıştırır. Her satırda
/// nerede olduğu ve hatayı veren widget'ın dosyası yazar.
Future<List<String>> _collect(
  Future<void> Function(void Function(String place) at) body,
) async {
  final problems = <String>{};
  var place = '';
  final previous = FlutterError.onError;
  FlutterError.onError = (details) {
    final source = RegExp(r'lib/[\w/]+\.dart:\d+')
        .firstMatch(details.toString().replaceAll(r'\', '/'))
        ?.group(0);
    final message = details.exceptionAsString().split('\n').first;
    problems.add('$place → $message (${source ?? 'yer bilinmiyor'})');
  };
  try {
    await body((p) => place = p);
  } finally {
    FlutterError.onError = previous;
  }
  return problems.toList();
}

Future<List<String>> _visit(
  WidgetTester tester,
  TestApp app,
  List<String> paths,
) => _collect((at) async {
  await app.pump(tester);
  for (final path in paths) {
    at(path);
    app.container.read(routerProvider).go(path);
    await tester.pumpAndSettle();
    expect(
      app.container.read(routerProvider).state.uri.toString(),
      path,
      reason: 'ekran açılmadı',
    );
    await _scrollThrough(tester);
    // Kamp detayının sekmeleri.
    final tabs = find.descendant(
      of: find.byType(AppBar),
      matching: find.byType(Tab),
    );
    for (var i = 1; i < tabs.evaluate().length; i++) {
      final title = tester.widget<Tab>(tabs.at(i)).text;
      at('$path [$title]');
      await tester.ensureVisible(tabs.at(i));
      await tester.pumpAndSettle();
      await tester.tap(tabs.at(i));
      await tester.pumpAndSettle();
      await _scrollThrough(tester);
    }
  }
});

/// Listeler yalnız görünen kısmı çizer; her dikey liste sonuna kadar gezilir.
/// Her durakta [visit] çağrılır; [until] sağlanınca orada durur, sağlanmazsa
/// başa döner.
Future<void> _scrollThrough(
  WidgetTester tester, {
  Future<void> Function()? visit,
  bool Function()? until,
}) async {
  await visit?.call();
  if (until?.call() ?? false) return;
  // Kaydırınca ağaç değişir; liste baştan alınır.
  final scrollables = tester
      .stateList<ScrollableState>(find.byType(Scrollable))
      .toList();
  for (final state in scrollables) {
    if (!state.mounted || state.axisDirection != AxisDirection.down) continue;
    final position = state.position;
    // Yazı alanının kendi kaydırması sayılmaz.
    if (state.context.findAncestorWidgetOfExactType<EditableText>() != null) {
      continue;
    }
    while (state.mounted && position.pixels < position.maxScrollExtent) {
      position.jumpTo(
        (position.pixels + position.viewportDimension * 0.5).clamp(
          0,
          position.maxScrollExtent,
        ),
      );
      await tester.pumpAndSettle();
      await visit?.call();
      if (until?.call() ?? false) return;
    }
    if (state.mounted && position.maxScrollExtent > 0) position.jumpTo(0);
    await tester.pump();
  }
}

/// Her yazı alanına klavye açıkken dokunur: alan klavyenin üstünde kalmalı ve
/// "Kaydet" düğmesine kaydırarak ulaşılabilmeli.
Future<List<String>> _typeInForms(
  WidgetTester tester,
  TestApp app,
  List<String> paths,
) async {
  final hidden = <String>[];
  final problems = await _collect((at) async {
    await app.pump(tester);
    for (final path in paths) {
      at(path);
      app.container.read(routerProvider).go(path);
      await tester.pumpAndSettle();
      final visibleBottom = tester.view.physicalSize.height - _keyboard.bottom;

      final tried = <TextEditingController>{};
      Future<void> tryVisibleFields() async {
        final fields = [
          for (final field in tester.widgetList<EditableText>(
            find.byType(EditableText).hitTestable(),
          ))
            if (!field.readOnly && tried.add(field.controller)) field,
        ];
        for (final field in fields) {
          final finder = find.byWidgetPredicate(
            (w) => w is EditableText && w.controller == field.controller,
          );
          // Alan önceki denemede kaydıysa yeniden görünür yapılır.
          await tester.ensureVisible(finder);
          await tester.pumpAndSettle();
          tester.state<EditableTextState>(finder).requestKeyboard();
          tester.view.viewInsets = _keyboard;
          await tester.pumpAndSettle();
          final box = tester.getRect(finder);
          // Çok satırlı alanın en azından ilk satırı görünmeli.
          if (box.top < 0 || box.top + 20 > visibleBottom) {
            hidden.add('$path: ${tried.length}. alan klavyenin altında ($box)');
          }
          tester.view.viewInsets = FakeViewPadding.zero;
          await tester.pumpAndSettle();
        }
      }

      await _scrollThrough(tester, visit: tryVisibleFields);
      expect(tried, isNotEmpty, reason: '$path: yazı alanı yok');

      // Klavye açıkken "Kaydet"e kaydırarak ulaşılır.
      tester.view.viewInsets = _keyboard;
      await tester.pumpAndSettle();
      final submit = find.byWidgetPredicate((w) => w is FilledButton);
      await _scrollThrough(
        tester,
        until: () => submit.hitTestable().evaluate().isNotEmpty,
      );
      if (submit.hitTestable().evaluate().isEmpty) {
        hidden.add('$path: klavye açıkken kaydet düğmesine ulaşılmıyor');
      }
      tester.view.viewInsets = FakeViewPadding.zero;
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
    }
  });
  return [...problems, ...hidden];
}

/// Taşma hatası vermeyen ama okunmayı bozan durumlar.
Future<void> _checkReadable(WidgetTester tester) async {
  final app = _app(TeamRole.fighter);
  await app.pump(tester);
  Future<void> show(String path, Finder target) async {
    app.container.read(routerProvider).go(path);
    await tester.pumpAndSettle();
    await _scrollThrough(tester, until: () => target.evaluate().isNotEmpty);
    expect(target, findsWidgets, reason: path);
  }

  // Grafiğin sayıları tek satırda kalır.
  final numbers = find.descendant(
    of: find.byType(LineChart),
    matching: find.byType(RichText),
  );
  await show('/weight', numbers);
  for (final p in tester.renderObjectList<RenderParagraph>(numbers)) {
    expect(
      p.getMaxIntrinsicWidth(double.infinity),
      lessThanOrEqualTo(p.size.width + 0.5),
      reason: 'bölünen sayı: ${p.text.toPlainText()}',
    );
  }

  // Haftanın yedi kutusu aynı genişliktedir.
  final boxes = find.descendant(
    of: find.byType(WeekStripView),
    matching: find.byWidgetPredicate(
      (w) => w is Container && w.constraints?.maxHeight == 32,
    ),
  );
  await show('/home', boxes);
  final drawn = find.descendant(of: boxes, matching: find.byType(DecoratedBox));
  final widths = [for (final e in drawn.evaluate()) e.size!.width.round()];
  expect(widths, hasLength(7));
  expect(widths.toSet(), hasLength(1), reason: '$widths');

  // İpucu "…" ile kesilmez.
  final hint = find.textContaining('Tanı koymaya');
  await show('/pain/new', hint);
  expect(tester.renderObject<RenderParagraph>(hint).didExceedMaxLines, isFalse);
}

/// Düğmeyle açılan pencereler: her biri açılır, sonra dışına dönülür.
Future<List<String>> _dialogs(WidgetTester tester) => _collect((at) async {
  Future<void> open(TestApp app, String path, String button) async {
    at('$path → "$button"');
    app.container.read(routerProvider).go(path);
    await tester.pumpAndSettle();
    final target = find.textContaining(button).hitTestable();
    await _scrollThrough(tester, until: () => target.evaluate().isNotEmpty);
    await tester.tap(target.first);
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsOneWidget, reason: '$path $button');
    await _scrollThrough(tester);
    await tester.tapAt(const Offset(4, 30));
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsNothing, reason: '$path $button');
  }

  final coach = _app(TeamRole.headCoach);
  await coach.pump(tester);
  await open(coach, '/camps/c3', 'Sonuç gir');
  await open(coach, '/camps/c1', 'Kampı iptal et');
  await open(coach, '/camps/c3', 'Resmi tartı');
  await open(coach, '/camps/c1/weight', '· Akşam');
  await open(coach, '/settings', 'takımından ayrıl');
  await open(coach, '/settings', 'Hesabı sil');
  await open(coach, '/reports?fighter=u2', 'PDF indir');

  at('takım seçici');
  coach.container.read(routerProvider).go('/home');
  await tester.pumpAndSettle();
  await tester.tap(find.text(_longTeam).first);
  await tester.pumpAndSettle();
  expect(find.text('Takım ekle'), findsOneWidget);
  await _scrollThrough(tester);
  await tester.tapAt(const Offset(4, 30));
  await tester.pumpAndSettle();

  await tester.pumpWidget(const SizedBox());
  final fighter = _app(TeamRole.fighter);
  await fighter.pump(tester);
  at('"Eline sağlık!" kartı');
  fighter.container.read(routerProvider).go('/training/t1');
  await tester.pumpAndSettle();
  for (final text in ['Tamamlandı', '7', 'Kaydet']) {
    final target = find.text(text).hitTestable();
    await _scrollThrough(tester, until: () => target.evaluate().isNotEmpty);
    await tester.tap(target.last);
    await tester.pumpAndSettle();
  }
  expect(find.textContaining('Eline sağlık'), findsOneWidget);
});

/// Sahte servislerle uygulama; [empty] değilse uzun ad ve notlarla dolu.
TestApp _app(TeamRole role, {bool empty = false}) {
  final userId = role == TeamRole.fighter ? 'u2' : 'u1';
  final app = TestApp(
    userId: userId,
    memberships: [
      membership(
        role,
        name: _longTeam,
        discipline: role == TeamRole.assistantCoach ? 'striking' : null,
      ),
      if (role != TeamRole.fighter)
        membership(TeamRole.physio, team: 't2', name: 'İkinci $_longTeam'),
    ],
  );
  if (empty) return app;

  app.teams.members = [
    TeamMember(
      id: 'm1',
      userId: 'u1',
      fullName: _longName,
      role: role == TeamRole.fighter ? TeamRole.headCoach : role,
      phone: '+905551234567',
    ),
    const TeamMember(
      id: 'm2',
      userId: 'u9',
      fullName: 'Abdurrahman $_longName',
      role: TeamRole.assistantCoach,
      discipline: 'striking',
      phone: '+905551234567',
    ),
    const TeamMember(
      id: 'm3',
      userId: 'u2',
      fullName: _longName,
      role: TeamRole.fighter,
    ),
  ];
  app.invites.invites = [
    for (final r in TeamRole.values)
      TeamInvite(
        id: 'i-${r.name}',
        code: 'WWMMWWMMWW',
        role: r,
        expiresAt: _day(20),
        maxUses: 100,
        usedCount: 88,
      ),
  ];
  app.fighters.fighters = [
    for (var i = 2; i < 9; i++)
      Fighter(
        fullName: i.isEven ? _longName : 'Can Ak',
        profile: FighterProfile(
          userId: 'u$i',
          nickname: 'Karadeniz Fırtınası',
          weightClassId: 1,
          heightCm: 188,
          reachCm: 201,
          stance: 'southpaw',
          wins: 28,
          losses: 12,
          draws: 10,
        ),
      ),
  ];
  app.opponents.opponents = [
    Opponent(
      id: 'o1',
      version: 1,
      teamId: 't1',
      fullName: 'Aleksandr $_longName',
      weightClassId: 1,
      stance: 'southpaw',
      reachCm: 201,
      record: '28-12-10',
      notes: _longNote,
    ),
  ];

  FightCamp camp(
    String id,
    String fighter,
    String status, {
    required int start,
    required int end,
    double? weighIn,
  }) => FightCamp(
    id: id,
    fighterId: fighter,
    fightId: id == 'c1' ? 'f1' : 'f-$id',
    status: status,
    startDate: _day(start),
    endDate: _day(end),
    eventName: 'Uluslararası Karma Dövüş Şampiyonası 12',
    // c3'ün maçı bugün: "Sonuç gir" yalnız maç gününden itibaren çıkar.
    fightDate: _day(id == 'c3' ? end : end + 1),
    opponentId: 'o1',
    opponentName: 'Aleksandr $_longName',
    weightClassId: 1,
    rounds: 5,
    startKg: 101.85,
    targetKg: 92.95,
    result: status == 'completed' ? 'win' : null,
    method: status == 'completed' ? 'submission' : null,
    notes: _longNote,
    targets: [
      for (var d = start + 7; d < end - 3; d += 7) WeightTarget(_day(d), 97.25),
      WeightTarget(_day(end), 92.95),
    ],
    cutStart: _day(end - 3),
    cutKg: 96.45,
    weighInKg: weighIn,
    teamId: 't1',
    teamName: _longTeam,
  );
  app.camps.camps = [
    camp('c1', 'u2', 'active', start: -21, end: 13),
    camp('c2', 'u2', 'completed', start: -80, end: -30, weighIn: 94.85),
    // Tartı günü gelmiş kamp ("Resmi tartı gir").
    camp('c3', 'u4', 'active', start: -40, end: 0),
  ];

  final logs = [
    for (var i = 9; i >= 0; i--) ...[
      WeightLog(
        id: 'w$i',
        date: _day(-i),
        period: 'morning',
        kg: i == 0 ? 99.95 : 81.25 + i,
      ),
      WeightLog(id: 'e$i', date: _day(-i), period: 'evening', kg: 102.35),
    ],
    WeightLog(id: 'r', date: _day(-30), period: 'weigh_in', kg: 94.85),
  ];
  app.weights.logs = logs;
  app.weights.mornings = {
    for (final f in ['u2', 'u4'])
      f: [
        for (final l in logs)
          if (l.period == 'morning') l,
      ],
  };
  app.checkins.range = [
    for (var i = 6; i >= 0; i--)
      DatedCheckin(
        _day(-i),
        DailyCheckin(fatigue: 5, sleepH: 10.5, waterL: 12.5, note: _longNote),
      ),
  ];

  TrainingSession training(
    String id,
    DateTime at, {
    String status = 'planned',
    int? rpe,
  }) => TrainingSession(
    id: id,
    version: 1,
    fighterId: 'u2',
    type: 'conditioning',
    title: 'Aralıklı kondisyon ve patlayıcı kuvvet çalışması',
    scheduledAt: at,
    durationMin: 240,
    status: status,
    rpe: rpe,
    coachNote: _longNote,
    fighterNote: rpe == null ? null : _longNote,
  );
  app.trainings.sessions = [
    training('t1', _day(-1, 9)),
    training('t2', _day(-2, 9), status: 'completed', rpe: 10),
    training('t3', _day(1, 9)),
    training('t4', _day(0, 9)),
    training('t5', _day(0, 18), status: 'cancelled'),
    training('t6', _day(0, 20), status: 'missed'),
  ];

  SparringSession sparring(String id, int day, {int rounds = 0}) =>
      SparringSession(
        id: id,
        version: 1,
        fighterId: 'u2',
        date: _day(day),
        partnerName: 'Aleksandr $_longName',
        intensity: 'medium',
        note: _longNote,
        rounds: [
          for (var no = 1; no <= rounds; no++)
            SparringRound(
              id: '$id-$no',
              version: 1,
              roundNo: no,
              strikesLanded: 188,
              strikesAbsorbed: 199,
              takedownsLanded: 88,
              takedownsConceded: 88,
              subAttempts: 88,
              rating: 10,
              note: _longNote,
            ),
        ],
      );
  app.sparrings.sessions = [
    sparring('p2', 1),
    sparring('p1', 0, rounds: 5),
    sparring('p3', -2, rounds: 3),
  ];

  final flags = [
    for (final (i, f) in ['u2', 'u4', 'u6'].indexed)
      Restriction(
        id: 'b$i',
        fighterId: f,
        level: 'light_contact',
        startsOn: _day(-3),
        endsOn: _day(120),
        publicNote: _longNote.substring(0, 140),
      ),
    Restriction(
      id: 'b9',
      fighterId: 'u2',
      level: 'no_sparring',
      startsOn: _day(-60),
      endsOn: _day(-30),
      publicNote: _longNote.substring(0, 140),
    ),
  ];
  app.health
    ..categories = const [
      InjuryCategory(id: 1, name: 'Kaburga/Gövde'),
      InjuryCategory(id: 2, name: 'Kalça/Kasık'),
      InjuryCategory(id: 3, name: 'Ayak/Bilek'),
    ]
    ..reports = [
      for (final (i, f) in ['u2', 'u4', 'u6'].indexed)
        PainReport(
          id: 'a$i',
          fighterId: f,
          categoryName: 'Kaburga/Gövde',
          painLevel: 10,
          isNew: i < 2,
          createdAt: _day(-i, 10),
          note: _longNote,
        ),
    ]
    ..injuries = [
      for (final (i, status) in ['active', 'recovering', 'healed'].indexed)
        Injury(
          id: 'i${i + 1}',
          fighterId: 'u2',
          categoryName: 'Kaburga/Gövde',
          severity: 5,
          status: status,
          occurredOn: _day(-10 - i),
          diagnosisNote: _longNote,
        ),
    ]
    ..updates = [
      for (var i = 0; i < 3; i++)
        InjuryUpdate(
          id: 'g$i',
          status: 'recovering',
          note: _longNote,
          createdAt: _day(-5 + i, 10),
        ),
    ]
    ..restrictions = flags;
  app.sparrings.restrictions = [flags.first];

  app.analyses
    ..analysis = OpponentAnalysis(
      id: 'an1',
      fightId: 'f1',
      summary: _longNote,
      gamePlan: _longNote,
      isPublished: role == TeamRole.fighter,
      rounds: {
        for (var no = 1; no <= 5; no++)
          no: RoundAnalysis(
            id: 'ra$no',
            roundNo: no,
            tendencies: _longNote,
            strengths: _longNote,
            weaknesses: _longNote,
            plan: _longNote,
          ),
      },
    )
    ..drafts = [
      DraftAnalysis(
        fightId: 'f1',
        fighterId: 'u2',
        eventName: 'Uluslararası Karma Dövüş Şampiyonası 12',
        fightDate: _day(14),
        opponentName: 'Aleksandr $_longName',
        scheduledRounds: 5,
        writtenRounds: 3,
      ),
    ];
  app.notifications.items = [
    for (var i = 0; i < 120; i++)
      AppNotification(
        id: 'n$i',
        userId: userId,
        teamId: 't1',
        type: 'camp',
        title: 'Resmi tartı günü yaklaşıyor: $_longName',
        body: _longNote,
        createdAt: _day(-i, 10),
      ),
  ];
  app.reports.training['c1'] = TrainingSummary([
    for (var i = 0; i < 8; i++)
      TrainingWeek(
        weekStart: _day(-7 * (8 - i)),
        completed: 12,
        missed: 3,
        load: 24000,
      ),
  ]);
  app.reports.sparring['c1'] = const SparringSummary(
    roundCount: 120,
    strikeDiff: -1200,
    avgRating: 9.9,
  );
  return app;
}
