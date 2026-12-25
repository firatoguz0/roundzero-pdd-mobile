import '../constants/team_role.dart';

/// docs/05 içindeki ekran listesi ve rol erişim tablosu.
///
/// `pattern`: rota kalıbı (`:id` bir parça yerine geçer).
/// `example`: ekrana gidilebilecek örnek adres (testlerde kullanılır).
/// `roles`: ekrana girebilen roller (docs/05'te ✎ veya 👁 olanlar); `null` = herkes.
///
/// Dikkat: kalıplar yukarıdan aşağı denenir. `/camps/edit`, `/camps/:id`
/// kalıbından önce gelmelidir.
class ScreenInfo {
  const ScreenInfo(
    this.id,
    this.title,
    this.pattern,
    this.example, {
    this.roles,
  });

  final String id;
  final String title;
  final String pattern;
  final String example;
  final Set<TeamRole>? roles;
}

const _head = TeamRole.headCoach;
const _assistant = TeamRole.assistantCoach;
const _physio = TeamRole.physio;
const _fighter = TeamRole.fighter;

const screens = <ScreenInfo>[
  ScreenInfo('S02', 'Giriş', '/login', '/login'),
  ScreenInfo('S03', 'Kayıt', '/register', '/register'),
  ScreenInfo('S04', 'Şifre sıfırlama', '/forgot', '/forgot'),
  ScreenInfo('S05', 'Takım kur / Koda katıl', '/onboarding', '/onboarding'),
  ScreenInfo('S06', 'Ana sayfa', '/home', '/home'),
  ScreenInfo('S07', 'Profil', '/profile', '/profile'),
  ScreenInfo('S08', 'Ayarlar', '/settings', '/settings'),
  ScreenInfo(
    'S08',
    'Şifre değiştir',
    '/settings/password',
    '/settings/password',
  ),
  ScreenInfo('S09', 'Bildirimler', '/notifications', '/notifications'),
  ScreenInfo('S10', 'Takım ve üyeler', '/team', '/team'),
  ScreenInfo(
    'S11',
    'Üye detayı',
    '/team/members/:id',
    '/team/members/ornek',
    roles: {_head},
  ),
  ScreenInfo(
    'S12',
    'Davet kodları',
    '/team/invites',
    '/team/invites',
    roles: {_head},
  ),
  ScreenInfo(
    'S14',
    'Dövüşçüler',
    '/fighters',
    '/fighters',
    roles: {_head, _assistant, _physio},
  ),
  ScreenInfo(
    'S15',
    'Dövüşçü detayı',
    '/fighters/:id',
    '/fighters/ornek',
    roles: {_head, _assistant, _physio},
  ),
  ScreenInfo('S16', 'Dövüş kampları', '/camps', '/camps'),
  ScreenInfo('S18', 'Kamp formu', '/camps/edit', '/camps/edit', roles: {_head}),
  ScreenInfo(
    'S19',
    'Kilo takibi (kamp)',
    '/camps/:id/weight',
    '/camps/ornek/weight',
    roles: {_head, _physio, _fighter},
  ),
  ScreenInfo('S17', 'Kamp detayı', '/camps/:id', '/camps/ornek'),
  ScreenInfo(
    'S19',
    'Kilo takibi',
    '/weight',
    '/weight',
    roles: {_head, _physio, _fighter},
  ),
  ScreenInfo(
    'S20',
    'Günlük giriş',
    '/daily',
    '/daily',
    roles: {_head, _fighter},
  ),
  ScreenInfo(
    'S21',
    'Ağrı bildirimi',
    '/pain/new',
    '/pain/new',
    roles: {_fighter},
  ),
  ScreenInfo('S22', 'Antrenman takvimi', '/training', '/training'),
  // 'new', ':id' kalıbından önce gelmelidir.
  ScreenInfo(
    'S23',
    'Yeni antrenman',
    '/training/new',
    '/training/new',
    roles: {_head, _assistant},
  ),
  ScreenInfo('S23', 'Antrenman detayı', '/training/:id', '/training/ornek'),
  ScreenInfo(
    'S24',
    'Sparring listesi',
    '/sparring',
    '/sparring',
    roles: {_head, _assistant, _fighter},
  ),
  // 'new', ':id' kalıbından önce gelmelidir.
  ScreenInfo(
    'S25',
    'Yeni sparring',
    '/sparring/new',
    '/sparring/new',
    roles: {_head, _assistant},
  ),
  ScreenInfo(
    'S25',
    'Sparring rauntları',
    '/sparring/:id',
    '/sparring/ornek',
    roles: {_head, _assistant, _fighter},
  ),
  ScreenInfo(
    'S26',
    'Sağlık',
    '/health',
    '/health',
    roles: {_head, _physio, _fighter},
  ),
  // 'new', ':id' kalıbından önce gelmelidir.
  ScreenInfo(
    'S27',
    'Yeni sakatlık',
    '/health/injuries/new',
    '/health/injuries/new',
    roles: {_physio},
  ),
  ScreenInfo(
    'S27',
    'Sakatlık detayı',
    '/health/injuries/:id',
    '/health/injuries/ornek',
    roles: {_head, _physio, _fighter},
  ),
  ScreenInfo(
    'S28',
    'Kısıtlama bayrakları',
    '/health/restrictions',
    '/health/restrictions',
  ),
  ScreenInfo(
    'S28',
    'Yeni bayrak',
    '/health/restrictions/new',
    '/health/restrictions/new',
    roles: {_head, _physio},
  ),
  ScreenInfo(
    'S29',
    'Rakipler',
    '/opponents',
    '/opponents',
    roles: {_head, _assistant},
  ),
  // 'new', ':id' kalıbından önce gelmelidir.
  ScreenInfo(
    'S30',
    'Yeni rakip',
    '/opponents/new',
    '/opponents/new',
    roles: {_head, _assistant},
  ),
  ScreenInfo(
    'S30',
    'Rakip detayı',
    '/opponents/:id',
    '/opponents/ornek',
    roles: {_head, _assistant, _fighter},
  ),
  ScreenInfo(
    'S31',
    'Raunt analizi',
    '/fights/:id/analysis',
    '/fights/ornek/analysis',
    roles: {_head, _assistant, _fighter},
  ),
  ScreenInfo('S32', 'Raporlar', '/reports', '/reports'),
];
