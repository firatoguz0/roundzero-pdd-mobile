# 03 — Teknik Mimari

```mermaid
flowchart LR
  UI[Screens / Widgets] --> P[Providers - Riverpod]
  P --> R[Repositories]
  R --> S[Supabase Service]
  S -->|HTTPS + JWT| A[Supabase Auth]
  S -->|HTTPS + JWT| DB[(PostgreSQL + RLS)]
  S -->|WebSocket| RT[Realtime]
  DB --> RT
```

## Paketler
| Paket | Amaç |
|---|---|
| `supabase_flutter` ^2.18.5 | Auth, veri, realtime |
| `flutter_riverpod` ^3.5.0 | Durum yönetimi |
| `go_router` ^18.2.0 | Navigasyon ve rota koruması |
| `flutter_secure_storage` ^11.2.0 | Oturumun güvenli saklanması |
| `fl_chart` ^1.3.2 | Kilo ve rapor grafikleri |
| `intl` ^0.20.3 | Tarih/sayı biçimleri (tr_TR) |
| `share_plus` ^13.3.1 | Davet kodunu telefonun paylaşım menüsüyle gönderme; iPhone'da kamp raporu PDF'i de bu menüden kaydedilir |
| `pdf` ^3.14.0 | Kamp raporu PDF'ini telefonda oluşturma (FR-38); yazı tipi `assets/fonts/` içinde Roboto. Android'de kaydetme paketsiz: `MainActivity.kt` (kullanıcı yeri seçer, depolama izni yok) |

Sürümler 13.12.2026 kurulumunda eklendi (Flutter 3.47.6). Android alt sınırı: API 26.

## Klasör yapısı
```
lib/
├── main.dart
├── core/          # config, theme, router, errors, constants
├── models/        # tablo karşılığı sınıflar (fromJson/toJson)
├── services/      # supabase istemcisi, auth servisi
├── repositories/  # tablo/modül bazlı veri erişimi
├── providers/     # Riverpod provider'ları
├── screens/       # modül bazlı alt klasörler
└── widgets/       # ortak bileşenler (AsyncView, EmptyState, ...)
supabase/
├── migrations/    # 0001_schema.sql, 0002_rls.sql, ...
├── functions/     # delete-account (Edge Function)
└── seed.sql
```

## Mobil davranış
- Oturum açılışında sırayla: oturum → profil → üyelik listesi → aktif takım → izinler. Üyelik yoksa S05'e gidilir.
- `activeTeamProvider`: son seçilen takım cihazda saklanır; geçersizse ilk aktif üyelik seçilir. Takıma ait tüm provider'lar buna bağlıdır.
- Uygulama ön plana gelince üyelik ve izinler yenilenir (rol değişmiş veya üye çıkarılmış olabilir). Ana sayfa kartlarının kaynakları da yenilenir (`refreshDashboard`): gün değişmiş veya yeni bayrak konmuş olabilir.
- Takım değişince veya çıkışta tüm provider önbelleği temizlenir. Kullanıcıya bağlı provider'lar (profil, üyelik, aktif takım, izin) kullanıcı kimliğine göre ayrı örnektir (`family`) ve oturum kapanınca silinir (`autoDispose`); yeni takıma bağlı provider'lar da bu kalıbı izler.
- Yenileme (uygulama öne gelince) başarısız olursa son bilinen veriyle çalışmaya devam edilir; ilk yükleme başarısızsa S01 "Tekrar dene" gösterir, S05'e düşülmez.
- Gönderim sırasında buton kilitlenir (çift kayıt olmaz); hata olursa form verisi korunur.
- Tarihler cihazın yerel gününe göre gönderilir; `current_date` varsayılanına (UTC) güvenilmez.

## Katman kuralları
- **Screen:** yalnızca çizim ve kullanıcı olayı.
- **Provider:** durum, `AsyncValue` ile loading/error/data.
- **Repository:** sorgular ve model dönüşümü; hataları `AppFailure`'a çevirir.
- **Service:** Supabase istemcisi.

## Hata yönetimi
| Kaynak | Uygulama davranışı |
|---|---|
| Ağ yok / zaman aşımı | "Bağlantı yok" + Tekrar dene |
| `42501` (RLS reddi) | "Bu işlem için yetkin yok" |
| `23505` (benzersizlik) | Alana özel mesaj |
| `PT409` (eski sürüm) | "Kayıt değişti" + yenile; formdaki metin korunur |
| `23514` (check) | Doğrulama mesajı |
| `23503` (bağlı kayıt) | "Bağlı kaydı olduğu için silinemez" |
| `P0002` (davet kodu) | "Kod geçersiz veya süresi dolmuş" |
| Oturum süresi doldu | Login ekranına yönlendir |

Not: RLS, yetkisiz `select/update/delete` işlemlerinde hata vermeyip **0 satır** döndürebilir. Repository güncelleme/silmede etkilenen satırı kontrol eder.

## Yapılandırma
`env.json` (git'e eklenmez):
```json
{ "SUPABASE_URL": "...", "SUPABASE_ANON_KEY": "..." }
```
```bash
flutter run --dart-define-from-file=env.json
```
