/// docs/05 içindeki ekran listesi. `example`, ekrana gidilebilecek örnek adres.
class ScreenInfo {
  const ScreenInfo(this.id, this.title, this.example);

  final String id;
  final String title;
  final String example;
}

const screens = <ScreenInfo>[
  ScreenInfo('S02', 'Giriş', '/login'),
  ScreenInfo('S03', 'Kayıt', '/register'),
  ScreenInfo('S04', 'Şifre sıfırlama', '/forgot'),
  ScreenInfo('S05', 'Takım kur / Koda katıl', '/onboarding'),
  ScreenInfo('S06', 'Ana sayfa', '/home'),
  ScreenInfo('S07', 'Profil', '/profile'),
  ScreenInfo('S08', 'Ayarlar', '/settings'),
  ScreenInfo('S09', 'Bildirimler', '/notifications'),
  ScreenInfo('S10', 'Takım ve üyeler', '/team'),
  ScreenInfo('S11', 'Üye detayı', '/team/members/ornek'),
  ScreenInfo('S12', 'Davet kodları', '/team/invites'),
  ScreenInfo('S14', 'Dövüşçüler', '/fighters'),
  ScreenInfo('S15', 'Dövüşçü detayı', '/fighters/ornek'),
  ScreenInfo('S16', 'Dövüş kampları', '/camps'),
  ScreenInfo('S17', 'Kamp detayı', '/camps/ornek'),
  ScreenInfo('S18', 'Kamp formu', '/camps/edit'),
  ScreenInfo('S19', 'Kilo takibi', '/weight'),
  ScreenInfo('S20', 'Günlük giriş', '/daily'),
  ScreenInfo('S21', 'Ağrı bildirimi', '/pain/new'),
  ScreenInfo('S22', 'Antrenman takvimi', '/training'),
  ScreenInfo('S23', 'Antrenman detayı', '/training/ornek'),
  ScreenInfo('S24', 'Sparring listesi', '/sparring'),
  ScreenInfo('S25', 'Sparring rauntları', '/sparring/ornek'),
  ScreenInfo('S26', 'Sağlık', '/health'),
  ScreenInfo('S27', 'Sakatlık detayı', '/health/injuries/ornek'),
  ScreenInfo('S28', 'Kısıtlama bayrakları', '/health/restrictions'),
  ScreenInfo('S29', 'Rakipler', '/opponents'),
  ScreenInfo('S30', 'Rakip detayı', '/opponents/ornek'),
  ScreenInfo('S31', 'Raunt analizi', '/fights/ornek/analysis'),
  ScreenInfo('S32', 'Raporlar', '/reports'),
];
