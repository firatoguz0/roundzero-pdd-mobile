# Prompt Kayıt Defteri

Her çalıştırmadan sonra bir satır ekle. Prompt metni değişirse sürümünü artır.

| Tarih | Prompt | Sürüm | Araç/model | Sonuç | Elle düzeltilen | Güncellenen doküman | Commit |
|---|---|---|---|---|---|---|---|
| 2026-12-13 | 01 project-setup | v1 | Claude Code / Sonnet 5.5 | analyze temiz, 6 test geçti, emülatörde açıldı | Gradle RAM sınırı 8→2 GB; NDK elle kuruldu | 03 (paket sürümleri) | dfe9864 |
| 2026-12-13 | 02 database-implementation | v3 | Claude Code / Sonnet 5.5 | SQL ve testler yazıldı; yerel PostgreSQL 18'de 41 kontrol geçti; Supabase'e yüklendi, 41/41 geçti | - | 06, notification, weight-cut, reporting | dfe9864 |
| 2026-12-15 | 03 authentication | v3 | Claude Code / Sonnet 5.5, Opus 5.5 (inceleme alt ajanı: Opus) | analyze temiz, 70 test geçti, debug APK derlendi; Opus incelemesi 12 bulgu verdi, 6'sı düzeltildi | - (Supabase panelinde e-posta onayı kapatıldı, en az şifre 8 yapıldı, `roundzero://reset` eklendi) | 03, 06, 07, 08, modules/user-management | a78871e |
| 2026-12-16 | 04 user-management | v3 | Claude Code / Sonnet 5.5, Opus 5.5 | 107 test, `rls_test.sql` 64/64, emülatörde denendi; sonrasında 108 test, 74/74 | `delete-account` Supabase panelinden yüklendi | 01, 02, 04, 06, modules/role-management, modules/user-management | 809b834, 6d98db1, fb669b9, 99b9be1; sonrası a7bfbf8, 38a7424 |
| 2026-12-16 | 09A opponent-analysis | v2 | Claude Code / Sonnet 5.5 | 122 test, emülatörde denendi | - | 05, 09, modules/opponent-analysis | 63a399a |
| 2026-12-16 | 05 fight-camp | v2 | Claude Code / Sonnet 5.5 | 147 test, `rls_test.sql` 87/87, emülatörde denendi | `0011` SQL Editor'den yüklendi | 08, modules/fight-camp | b717d40, b6dee2f, 2252ab4, 121172b |
| 2026-12-17 | 06 weight-cut | v2 | Claude Code / Sonnet 5.5, Opus 5.5 | 170 test, emülatörde denendi | `0012` SQL Editor'den yüklendi | 01, 02, 04, 06, 07, 08, modules/fight-camp, modules/weight-cut | e6c8069, aceac25, 53745e9 |
| 2026-12-17 | 07 training-sparring | v2 | Claude Code / Sonnet 5.5, Opus 5.5 | 206 test, `rls_test.sql` 124/124, emülatörde denendi | `0013` SQL Editor'den yüklendi | 05, 06, 08, modules/training-sparring | f4ba010, 38bfe9e, 255fb2f |
| 2026-12-18 | 08 injury (9-0, a, b) ve kamp çakışması | v2 → v3 | Claude Code / Sonnet 5.5, Opus 5.5 | 229 test, `rls_test.sql` 135/135; bayraklar (c) kaldı | `0014`, `0015` SQL Editor'den yüklendi | 01, 02, 04, 05, 06, 07, 08, modules/injury, modules/fight-camp, modules/training-sparring | `cf60f59`, `f23b938`, `3202855`, `1b52b52` |
| 2026-12-19 | 08 injury (c) bayraklar, S17 Sağlık sekmesi, bayrak çakışması | v4 | Claude Code / Sonnet 5.5 | 246 test, analyze temiz; `rls_test.sql` 141/141 | `0016` SQL Editor'den yüklendi | 04, 05, 06, 07, 08, modules/injury, modules/fight-camp | `5c0b12a`, `4a01b7c` |
| 2026-12-20 | 09B opponent-analysis (a) antrenör tarafı | v3 | Claude Code / Sonnet 5.5 | 255 test, analyze temiz; emülatörde denendi | - | modules/opponent-analysis | `189ea96`, `22b1de5` |
| 2026-12-20 | 09B opponent-analysis (b) dövüşçü görünümü | v3 | Claude Code / Sonnet 5.5 | 257 test, analyze temiz; `rls_test.sql` yerelde ve Supabase'de 160/160, emülatörde denendi | - | 08 (SEC-33) | `189ea96`, `22b1de5` |
| 2026-12-20 | 10 notification (a) liste ve sayaç | v2 | Claude Code / Sonnet 5.5 | 268 test, analyze temiz; emülatörde denendi | - | 07, modules/notification | `c7df023` |
| 2026-12-20 | 10 notification (b) ekrana yönlendirme ve S31 sayfası | v2 | Claude Code / Sonnet 5.5 | 282 test, analyze temiz; emülatörde denendi | - | 07, modules/notification | `89c6d4e` |
| 2026-12-20 | 10 notification (c) olay testleri | v2 | Claude Code / Sonnet 5.5 | `rls_test.sql` yerelde ve Supabase'de 191/191 | - | 07, 08 (SEC-34) | `a060c30` |
| 2026-12-21 | 11 dashboard-reporting (a) dövüşçü ana sayfası | v2 | Claude Code / Sonnet 5.5, Opus 5.5 | 302 test, analyze temiz; emülatörde denendi | - | 05, modules/dashboard, modules/weight-cut | `82898dd`, `a007689` |
| 2026-12-21 | 11 dashboard-reporting (b1) Baş Antrenör ana sayfası | v2 | Claude Code / Sonnet 5.5 | 311 test, analyze temiz | - | 05, modules/dashboard | `6a7da61` |
| 2026-12-21 | 11 dashboard-reporting (b2, b3) Fizyo ve Branş Antrenörü ana sayfaları | v2 | Claude Code / Sonnet 5.5, Opus 5.5 | 336 test, analyze temiz | - | 05, modules/dashboard | `5c73ac8` |
| 2026-12-22 | 11 dashboard-reporting (c) raporlar | v2 | Claude Code / Sonnet 5.6 | 347 test, analyze temiz; `rls_test.sql` 197/197 | `0017` SQL Editor'den yüklendi | 05, 08 (SEC-35), modules/reporting | `49e8509` |
| 2026-12-22 | 11 dashboard-reporting (d) takımsız kullanıcının geçmişi | v2 | Claude Code / Sonnet 5.6 | 352 test, analyze temiz | - | 07, modules/reporting | `60c73cd` |
| 2026-12-22 | 11 dashboard-reporting (b1 yeniden) Baş Antrenör ana sayfasının yeni tasarımı | v2 | Claude Code / Opus 5.6 | 355 test, analyze temiz | - | 05, modules/dashboard | `0c10407` |
| 2026-12-22 | 11 dashboard-reporting (e) PDF raporu ve sıralama düzeltmesi | v2 | Claude Code / Opus 5.6 | 387 test, analyze temiz; emülatörde denendi | - | 02 (FR-38), 05, 07, 08 (T-28), modules/reporting | `fe674aa`, `d1d85c5` |
| 2026-12-24 | 11 dashboard-reporting (f) fizyoterapist ve kondisyoner ayrımı | v2 | Claude Code / Opus 5.6, Sonnet 5.6 | 390 test, analyze temiz; `rls_test.sql` 207/207 | `0018` SQL Editor'den yüklendi | 08 (SEC-27, SEC-29), modules/role-management, modules/training-sparring | `89b993d`, `32f134f` |
| 2026-12-25 | 07 training-sparring, antrenman tarih kuralları | v5 | Claude Code / Opus 5.6, Sonnet 5.6 | 405 test, analyze temiz; `rls_test.sql` 224/224; emülatörde denendi | `0019`–`0021` SQL Editor'den yüklendi | 02, 06, 07, 08, modules/training-sparring | `cd2bb68` |
| 2026-12-25 | Logo ve yumruk (prompt dosyası yok; `05` "Logo") | - | Claude Code / Opus 5.6 | 414 test, analyze temiz | - | 05, modules/training-sparring | `bc5b15d`, `6ee021c` |
| 2026-12-25 | Renk dili (prompt dosyası yok; `05` "Renk dili") | - | Claude Code / Opus 5.6 | 422 test, analyze temiz | - | 05, 07, 08 (T-32), modules/dashboard | `2d43810` |
| 2026-12-25 | 07 training-sparring, "Kondisyon" branşının kaldırılması | v5 | Claude Code / Opus 5.6 | 420 test, analyze temiz; `rls_test.sql` 221/221 | `0022` SQL Editor'den yüklendi | 01, 04, 05, 06, 08 (SEC-29), modules/dashboard, role-management, training-sparring | `9539404` |
| 2026-12-25 | 07 training-sparring, sparring planı yalnız Baş Antrenörde; planda bayrak uyarısı | v5 | Claude Code / Opus 5.6 | 421 test, analyze temiz; `rls_test.sql` 224/224 | `0023` SQL Editor'den yüklendi | 06, 07, 08 (SEC-29, T-33), modules/training-sparring | `922d6c5` |
| 2026-12-25 | 07 training-sparring, sparring antrenman türü değil | v5 | Claude Code / Opus 5.6 | 422 test, analyze temiz; `rls_test.sql` 226/226 | `0024` SQL Editor'den yüklendi | 06, 08 (SEC-29, T-33), modules/training-sparring | `c3b9ffe` |
| 2026-12-25 | 07 training-sparring, raunt sparring günü girilir; 03 authentication, Ayarlar'da şifre değiştirme | v5 | Claude Code / Opus 5.6 | 429 test, analyze temiz; `rls_test.sql` 234/234 | `0025` SQL Editor'den yüklendi | 02 (FR-03, BR-17), 05, 06, 07, 08 (SEC-39, T-34, T-35), 09, modules/training-sparring, user-management | `dbb1d39` |
| 2026-12-26 | Geri dönüş (prompt dosyası yok; `05` "Geri dönüş") | - | Claude Code / Opus 5.6 | 440 test, analyze temiz | - | 05, 07, 08 (T-36), 09 | `3620aac` |
| 2026-12-26 | 12 testing (1) gereksinim denetimi | v2 | Claude Code / Opus 5.6 | 440 test, analyze temiz; 36 gereksinim: 30 geçti, 1 kaldı, 5 test edilmedi | - | 07 | `e4bbf4c` |
| 2026-12-26 | 12 testing (2) taşma denetimi | v2 | Claude Code / Opus 5.6 | 492 test, analyze temiz; 360 ve 430 dp'de normal yazıda taşma yok | - | - | `21652c6` |
| 2026-12-26 | 12 testing (3) uçtan uca senaryo | v2 | Claude Code / Opus 5.6 | Senaryo gerçek sunucuda geçti; 492 test, analyze temiz; yerel rls_test 267/267 | - | 07, 08 | `ae7d6ee` |
| 2026-12-26 | 12 testing (4) bağımsız inceleme | v2 | Claude Code / Opus 5.6 | 496 test, analyze temiz; yerel rls_test 280/280; 16 bulgu, 7'si düzeltildi | - | 02, 03, 04, 06, 07, 08, modules | `c7b6ff6` |
| 2026-12-26 | 12 testing, FR-23 eksiği (S14 ve S15'te bayrak) | v2 | Claude Code / Opus 5.6 | 499 test, analyze temiz; 36 gereksinimin 36'sı geçti | - | 07 | `9655c6a` |
| 2026-12-26 | 12 testing, kullanıcı denemesi (maç sonucu ve analiz notu) | v2 | Claude Code / Opus 5.6 | 504 test, analyze temiz | - | modules/fight-camp, modules/opponent-analysis | `2b64be4` |
| 2026-12-26 | 12 testing, sonuç tarihi kuralı (BR-18) | v2 | Claude Code / Opus 5.6 | 505 test, analyze temiz; yerel rls_test 282/282 | - | 02, 06, 07, 08, modules/fight-camp | `2591756` |

## Çalıştırma notları
Her prompt'un etkisi, sonradan istenenler ve düzeltmeler.

Her adımda ilgili prompt dosyası ve "Ekle:" satırındaki dokümanlar yapay zekâya okutularak uygulanır.

### 01 project-setup
- Üretilen: Flutter iskeleti (`lib/`, `test/`), tema, rotalar, ortak ve yer tutucu ekranlar.

### 02 database-implementation
- Üretilen: `supabase/migrations/0001`–`0004`, `supabase/seed.sql`, `supabase/tests/rls_test.sql`.
- Prompt'un "hata veya açık görürsen düzelt" kuralıyla 9 sorun giderildi ([06](../06-authentication-authorization.md) "Adım 2 düzeltmeleri").
- Dokümanda tanımsız "günün kilo hedefi" tanımlandı (`modules/weight-cut.md`).
- Rapor view'ları adım 11 yerine bu adımda yazıldı (`modules/reporting.md`).
- Yükleme sırasında: PowerShell komutu SQL Editor'e yapıştırıldı; `seed.sql` atlandığı için test ilk seferde hata verdi. Teste "önce seed.sql" kontrolü eklendi.

### 03 authentication
- Üretilen: `lib/services` (Supabase, güvenli oturum deposu), `lib/repositories` (auth, profile, team), `lib/models`, `lib/providers` (auth, profile, team, session), S01–S04 ekranları, geçici S05, `computeRedirect` + rol–rota tablosu (`screens.dart`), `0005_require_consent.sql`.
- Kararlar: Supabase'de "Confirm email" kapalı (kod açık olursa "E-postanı doğrula" mesajı gösterir); S05'te "Çıkış yap" düğmesi (önce geçici, sonra kalıcı olmasına karar verildi).
- Geliştirici menüsü ve rol seçimi kaldırıldı.

**Bağımsız inceleme (Opus alt ajanı, `high`) — 12 bulgu**

| # | Önem | Bulgu | Karar |
|---|---|---|---|
| 1 | Yüksek | Rıza yalnız arayüzde zorunlu; doğrudan API ile rızasız hesap açılabiliyor | Düzeltildi: `0005` + SEC-18 (yerel PostgreSQL'de elle doğrulandı) |
| 2 | Orta | Derin bağlantıyla (`access_token`) oturum değiştirme | Düzeltildi: yalnız `roundzero://reset?code=` kabul |
| 3 | Orta | Çıkış–yeniden giriş + ağ hatasında eski veri, kullanıcıyı S05'e götürüyor | Düzeltildi: kullanıcıya göre `family` + `autoDispose`; test bozularak denendi, kırıldı |
| 4 | Düşük | Kurtarma modu yalnız bellekte; uygulama kapanınca atlanıyor | Yapılmadı: risk düşük (e-posta erişimi kanıtlandı) |
| 5 | Düşük | Kayıtta "hesap var" mesajı; sıfırlamada hız sınırı hatası yutuluyor | Yapılmadı: belge kuralı yalnız girişi kapsıyor; sıfırlama "her durumda aynı mesaj" kuralı gereği |
| 6 | Düşük | Sunucuda şifre uzunluğu 6 | Kullanıcı Supabase panelinde 8 yaptı |
| 7 | Düşük | Çevrimdışı çıkışta yanlış hata | Düzeltildi |
| 8 | Düşük | Rota tablosunda unutulan rota herkese açık kalır, test yakalamıyor | Düzeltildi: router ↔ tablo karşılaştırma testi |
| 9 | Düşük | Güvenli depo hatası uygulamayı çökertebilir | Düzeltildi: hata yutulur, başlatma hatasında açıklayıcı ekran |
| 10 | Düşük | Test eksikleri, yanıltıcı test adı | Düzeltildi |
| 11 | Düşük | Takım arkadaşları telefon ve rıza zamanını görüyor | Ertelendi: adım 4'te (profil) birlikte karar |
| 12 | Düşük | Gelecek migration'larda varsayılan izinler | Ertelendi |

- Adım 4 için notlar: koda katılınca/takım kurunca `/home`'a gidilmeli (hazır kullanıcı için `/onboarding` açık kalır); S05'teki "Çıkış yap" **kalıcı olacak** (karar 15.12.2026; önce docs/05 S05 taslağına eklenecek); `selectActiveTeamProvider` takım seçici için hazır.

## Adım 4 — user-management (16.12.2026)

Dört parça, her biri ayrı commit: 4a `809b834`, 4b `6d98db1`, 4c `fb669b9`, 4d `99b9be1`.

Prompta ek olarak kullanıcıyla alınan kararlar:

| Karar | Uygulama |
|---|---|
| Kişi yalnız bir takımda Baş Antrenör olabilir | `0007` (`05cc857`), SEC-20 |
| Telefon isteğe bağlı, takım üyeleri görür (önce gizliydi) | `0006`, `0008` (`439d956`), SEC-19, SEC-21 |
| Üyesiz kalan takım silinmez, davet kodları iptal edilir | `0009`, SEC-22 |

Sonuç: `flutter analyze` temiz, 107 test, `rls_test.sql` 64/64. `delete-account` CLI girişi açılamadığı için Supabase panelinden yüklendi. Emülatörde deneme hesabı silindi.

## Adım 5 — opponent-analysis 9A (16.12.2026)

- Üretilen: `Opponent` modeli, `OpponentRepository`, `opponent_provider`, S29 ve S30 ekranları, `test/opponents_test.dart`.
- Prompta ek karar: Baş Antrenörün alt menüsünde "Rakipler" sekmesi olmadığı için ana sayfaya düğme kondu.
- Sonuç: `flutter analyze` temiz, 122 test, emülatörde denendi. Yeni migration veya paket yok. Commit `63a399a`.

## Adım 6 — fight-camp (16.12.2026)

Üç parça: (a) dövüşçüler, (b) kamp açma ve liste, (c) kamp detayı, sonuç, iptal.

- (a) Üretilen: `Fighter` modeli, `FighterRepository`, `fighter_provider`, S14 ve S15, `test/fighters_test.dart`. analyze temiz, 129 test, emülatörde denendi. Commit `b717d40`.
- (b) Üretilen: `FightCamp` modeli, `CampRepository`, `camp_provider`, S16, S18, S15'te aktif kamp, `test/camps_test.dart`. Haftalık hedef önerisi 7 günde bir eşit adımla. analyze temiz, 138 test, emülatörde denendi. Commit `b6dee2f`.
- (c) Üretilen: `0011_camp_update_cancel.sql`, S17, kamp düzenleme ekranı, `test/camp_detail_test.dart`, SEC-24. analyze temiz, 146 test, yerelde RLS 87/87. `0011` Supabase'e yüklendi, `rls_test.sql` 87/87 (testin kamp eklemeleri yalnız test takımlarıyla sınırlandı; gerçek veri varken çakışıyordu). Emülatörde denendi. Commit `2252ab4`.
- Düzeltme (emülatörde bulundu): kamp formu açıkken eklenen rakip seçim listesine gelmiyordu; rakip kaydedilince veya silinince form ve kamp verisi de yenilenir. Test eklendi (147).

## Adım 7 — weight-cut (17.12.2026)

Parçalar: (7-0) son kesme ve resmi tartı, (a) S20 günlük giriş, (b) S19 grafik ve uyarı.

- (7-0) Kullanıcı isteğiyle eklenen kapsam: isteğe bağlı son kesme (bitişten 3 gün önce, kesme kilosunu antrenör girer), kesmede uyarı yok, resmi tartı ve "kilo kaçırıldı". Üretilen: `0012_cut_and_weigh_in.sql`, `cut_fields.dart`, S18/düzenleme/S17 değişiklikleri, SEC-25, SEC-26. Planlamada bulunan hata düzeltildi: hedefin altındaki (ağır sıklet) dövüşçüde hedef önerisi yukarı gidiyordu. Prompttan sapma: resmi tartı "Sonuç gir" penceresine değil ayrı düğmeye kondu. analyze temiz, 157 test; yerel PostgreSQL'de (Supabase ve pgTAP taklidiyle) RLS 99/99. `0012` Supabase'e yüklendi, `rls_test.sql` başarılı; emülatörde denendi. Commit `e6c8069`.
- (a) Üretilen: `daily_entry` modeli, `WeightRepository`, `CheckinRepository`, `weight_provider`, S20, ana sayfada dövüşçüye "Günlük giriş" düğmesi, `test/daily_entry_test.dart`. Prompta ek: bugünün kayıtları forma dolu gelir (yoksa akşam girişi sabahki uyku/yorgunluğu silerdi). Emülatörde denendi; boş kilo alanı için "Kilo girmelisin." mesajı eklendi. analyze temiz, 162 test. Commit `aceac25`.
- (b) Üretilen: `weight_log` modeli ve BR-07 saf fonksiyonu, S19 (`fl_chart` grafiği, özet, uyarı, liste, Baş Antrenör düzeltmesi), S17 "Kilo" sekmesi, ortak `KgDialog`, `test/weight_test.dart`. Yeni SQL veya paket yok. analyze temiz, 170 test. Emülatörde denendi; uçtaki noktaların kesilmesi ve soluk akşam noktasının görünmemesi (mavi yapıldı) kullanıcı denemesinde düzeltildi. Commit `53745e9`.

## Adım 8 — training-sparring (17.12.2026)

Parçalar: (a) antrenman S22/S23, (b) sparring S24/S25.

- Karar: Branş Antrenörü tek rol kalır, branşa göre ayrım ileride (DURUM.md bekleyen işler). Rolün planlayabildiği türler tek fonksiyonda (`plannableTypes`) toplandı ki ayrım sonra kolay eklensin.
- (a) Üretilen: `training_session` modeli ve saf hesaplar (hafta başı, uyum, haftalık yük, süre kontrolü), `TrainingRepository`, `training_provider`, S22 (`TrainingWeekView`, hafta gezinme, tür/durum simgesi, tek dövüşçüde uyum ve yük), S23 (Baş Antrenör/Fizyo plan ve iptal, dövüşçü tamamlandı/kaçırıldı + RPE + not, Branş Antrenörü okur), `/training/new`, S17 "Antrenman" sekmesi, S15 "Antrenmanlar" düğmesi, `test/training_test.dart`, `rls_test.sql` SEC-27 (13 kontrol). Prompta ek: plan aktif kampa (gün kamp içindeyse) bağlanır; antrenman silinmez, iptal edilir. Yeni migration veya paket yok. analyze temiz, 191 test. Emülatörde denendi (ilk denemede uygulama eski sürümdeydi; yeniden başlatınca çalıştı). Commit `f4ba010`.
- (b) Üretilen: `sparring` modeli ve saf hesaplar (vuruş farkı, sıradaki raunt, bayrak geçerliliği), `SparringRepository`, `sparring_provider`, S24 (partner araması, yoğunluk ve tarih süzgeci, 20'şer yükleme), S25 (raunt kartları, +/- sayaçlar, puan, not, silme), `/sparring/new`, S17 "Sparring" sekmesi, S15 "Sparring" düğmesi (B, A), `test/sparring_test.dart`, `rls_test.sql` SEC-28 (8 kontrol). Bayrak okuma adım 9'a kadar `SparringRepository` içinde. Yeni migration veya paket yok. analyze temiz, 204 test. Emülatörde denendi. Commit `38bfe9e`.
- (c) Kullanıcı isteği: Branş Antrenörü kendi branşının antrenmanını planlar. Branş alanı (`team_members.discipline`) ve S11 seçimi zaten vardı; eklenen `0013_coach_training.sql` (izin + `coach_can_plan` + `ts_coach_*` politikaları), `plannableTypes(role, discipline)`, `/training/new` erişimi, SEC-29 (5 kontrol), seed. Sadelik için branşı seçilmemiş antrenör dört teknik türü planlayabilir. analyze temiz, 206 test. `0013` Supabase'e yüklendi, `rls_test.sql` 124/124. Commit `255fb2f`.

## Adım 9 — injury (18.12.2026)
- (9-0) Kullanıcı sorusu üzerine sakatlık kaydı yalnız Fizyoya verildi; Baş Antrenör okur ve bayrak koyar (fizyosuz takımda sparring yasağı konabilsin diye). `0014_injury_physio_only.sql`, SEC-30 (6 kontrol), seed ve dokümanlar. Kullanıcı `0014`'ü yükleyip `rls_test.sql`'i çalıştırdı.
- (a) Üretilen: `PainReport`/`InjuryCategory` modeli, `HealthRepository` (`PainRepository` yerine; modül dokümanı 11'e göre), `health_provider`, S21 (bölge + şiddet + not, 3 dokunuşta gönderim), S26 (ağrı listesi, "İncelendi", dövüşçüde "Sağlığım"), ana sayfada Baş Antrenör ve dövüşçü için "Sağlık"/"Sağlığım", dövüşçü için "Ağrı bildir" düğmesi, `test/health_test.dart` (11 test). Prompta ek: ağrı notu en çok 500 karakter (belgede sınır yok, arayüz sınırı); S26 en yeni 50 bildirimi gösterir. Sakatlık ve bayrak bölümleri 9b ve 9c'de. Yeni migration veya paket yok. analyze temiz, 217 test.
- (b) Üretilen: `Injury`/`InjuryUpdate` modeli, `HealthRepository` sakatlık metotları, S26 "Sakatlıklar" bölümü (aktif / iyileşenler, "Aktif sakatlık yok"), `/health/injuries/new` (yalnız Fizyo: dövüşçü, bölge, şiddet 1–5, tarih, teşhis notu), S27 (kayıt, zaman çizelgesi "Henüz güncelleme yok", Fizyoda durum + zorunlu not). Durumu uygulama yazmaz; `sync_injury_status` tetikleyicisi eşitler. Kararlar (kullanıcı onayıyla): sakatlık düzenleme (şiddet/teşhis) ve ağrı kartından kısayol bu adımda yok. Teşhis notu ve güncelleme notu en çok 500 karakter (arayüz sınırı). 9a'daki S26 testi başlığa göre güncellendi ("Ağrı bildirimlerim"). Yeni migration veya paket yok. analyze temiz, 226 test.
- Kazara: `dart format lib test` 55 ilgisiz dosyayı biçimlendirdi; ilgisiz dosyalar `git checkout` ile geri alındı, yalnız bu adımın dosyaları kaldı.

- (c) Üretilen: `Restriction` modeline kimlik ve etiketler, `HealthRepository` bayrak metotları, S28 (aktif ve biten bayraklar, "Aktif bayrak yok", Fizyo ve Baş Antrenörde ekleme ve "Bitir"), `/health/restrictions/new`, S26 ve S27'den giriş, Branş Antrenörü ana sayfa düğmesi, dövüşçü ana sayfasında uyarı kartı (`RestrictionBanner`, sparring formuyla ortak), `health_test.dart` (13 test). Karar: S28 rotası sekme dışında; Branş Antrenörünün Sağlık sekmesine yetkisi olmadığı için geri tuşu ana sayfaya döner. Bayrak silinmez, son gün yasağa dahildir. Yeni migration veya paket yok. analyze temiz, 242 test.
- (d) S17 "Sağlık" sekmesi hiçbir adımın prompt'unda yazılı olmadığı için yer tutucu kalmıştı; 08'e eklendi. Üretilen: `CampHealthView` (yalnız görüntüleme), kamp tarihlerine göre ağrı sorgusu (`campPainReportsProvider`), bayrak ve sakatlık süzme kuralları, `camp_detail_test.dart` (3 test). Yeni migration veya paket yok. analyze temiz, 245 test.
- (e) Baş Antrenör ve Fizyo aynı bayrağı ayrı ayrı koyabiliyordu. Karar: aynı seviyede kesişen ikinci bayrak reddedilir, farklı seviyeler serbest. Üretilen: `0016_restriction_no_overlap.sql`, SEC-32 (6 kontrol), `HealthRepository.failure` mesajı, 1 test. analyze temiz, 246 test; migration'lar ve `rls_test.sql` geçici yerel PostgreSQL 18'de 141/141.

## Kamp çakışması düzeltmesi (19.12.2026)
- Kullanıcı fark etti: biten ve aktif iki kampın detayında aynı antrenman ve sparring görünüyordu. Neden: adım 8'de S17 sekmeleri yalnız dövüşçüye göre süzüldü (modül dokümanı da "o dövüşçü" diyordu); veritabanı yalnız iki aktif kampı engelliyordu, biten kampla çakışan kamp açılabiliyordu.
- Karar: kamplar zamanda çakışmaz (iptal hariç), kampın içeriği tarih aralığından gelir (`camp_id` kamp açılmadan önceki kayıtlarda boş olduğu için), biten/iptal kamp salt okunur.
- Üretilen: `0015_camp_no_overlap.sql` (tetikleyici, `23P01`; kısıt yerine tetikleyici: mevcut çakışan veride migration hata vermesin), SEC-31 (5 kontrol), `TrainingWeekView`/`SparringListView` için `within` ve `readOnly`, `CampRepository.failure` `23P01` mesajı, `camp_detail_test.dart` (3 test). analyze temiz, 229 test.
- `0015` Supabase'e yüklendi; `rls_test.sql` 135/135. İlk çalıştırmada 131/4: SEC-31, SEC-22'nin sildiği dövüşçüyü kullanıyordu; test başka dövüşçüyle düzeltildi. `rls_test.sql` dosyasına yanlışlıkla hata çıktısı kaydedilmişti, son commit + SEC-30/31 ile yeniden kuruldu.
- Prompt 05, 07, 08 v3: yeni kurallar metne ve kabul kriterlerine işlendi (04, 06, modules/injury de güncellendi).
- Sonraki iş: adım 12 raporları tarih aralığıyla hesaplanmalı (`DURUM.md`).

## Adım 10 — opponent-analysis 9B (20.12.2026)
- (a) Üretilen: `OpponentAnalysis`/`RoundAnalysis` modeli, `AnalysisRepository`, `analysis_provider`, S31 (`analysis_view.dart`; S17 "Analiz" sekmesi): özet, maç planı, raunt sekmeleri, "Kaydet", onaylı "Yayınla", çakışmada "Yenile", biten kampta salt okunur, `analysis_test.dart` (9 test). Yeni migration veya paket yok.
- Kararlar: Baş Antrenör ve Branş Antrenörü yayınlayabilir (dokümandaki gibi); yayın geri alınmaz; yalnız değişen bölüm gönderilir; kamp sekmesi değişince yazılan metin korunur.
- (b) Üretilen: dövüşçü için S31 salt okunur görünümü (yalnız yayınlanmış plan; taslakta "Henüz analiz yok"), `rls_test.sql` SEC-33 (19 kontrol), 2 widget testi. İlk yerel çalıştırmada 159/1: "başka takım" kontrolü, SEC-20'nin A takımına da eklediği B Baş Antrenörünü kullanıyordu; test B takımının dövüşçüsüyle düzeltildi.

## Adım 11 — notification (20.12.2026)
- (a) Üretilen: `AppNotification` modeli, `NotificationRepository`, `notification_provider`, S09 (`notifications_screen.dart`), `NotificationBell` (Ana Sayfa üst çubuğu), `notifications_test.dart` (11 test). Yeni migration veya paket yok.
- Kararlar: sayaç en yeni 100 bildirim üzerinden hesaplanır (100 ve üstü "99+"), çünkü Realtime akışı tek süzgeç alır; liste "Daha fazla göster" ile 20'şer yüklenir ve aşağı çekince yenilenir; üyelik değişince sayaç akışı yeniden kurulur.
- Tetikleyiciler: sekiz olayın tetikleyicisi `0003` ve `0012`'de mevcut; testleri (c) parçasında.
- (b) Üretilen: `notification_route.dart`, `NotificationOpener`, hedef kaydı bulan sorgular, S31 sayfası (`analysis_screen.dart`), 14 test. Yeni migration veya paket yok.
- Kararlar: önce kayıt aranır, bulunamazsa takım değişmez; takım değişirken yeni rolün izinleri önceden yüklenir (yoksa uygulama yükleme ekranına düşüp hedefi kaybeder); açılan bölümün listesi yeniden çekilir.
- (c) Üretilen: `rls_test.sql` SEC-34 (31 kontrol): sekiz olayın alıcı listesi ayrı bir deneme takımında tam eşleşmeyle denetlenir; okuma, okundu ve Realtime yayını kontrolleri. Eksik tetikleyici çıkmadı, yeni migration yazılmadı.

## Adım 12 — dashboard-reporting (21.12.2026)
- (a) Commit `82898dd`, kilo kartı sadeleştirmesi `a007689`. Üretilen: `models/dashboard.dart` (haftalık hedef, kilo özeti, haftalık şerit, son 7 gün), `providers/dashboard_provider.dart`, `screens/home/` altında `FighterDashboard`, `DashboardCard` (her kartın kendi yükleme/boş/hata durumu), `WeightProgress`, `WeekStripView`, `WellnessCard`; `TeamSwitcher` ve `UserBadge` (üst başlık); `CheckinRepository.fetchRange`; `dashboard_test.dart`. Yeni migration veya paket yok.
- Kararlar: "Haftalık hedef" bugüne eşit veya sonraki ilk satırdır, yoksa kampın hedef kilosu (S19'daki `targetFor` hepsi geçmişse son satırı verdiği için ayrı fonksiyon yazıldı); `fetchActive` kilo hedeflerini de okur; "Günlük giriş" ve "Ağrı bildir" yan yana, "Sağlığım" kart listesinin sonunda; kilo kartının başlığı alt menüdeki "Kilo" ile karışmasın diye "Son sabah kilosu"; ana sayfada `fl_chart` yok, basit çizimler (ilerleme çubuğu, antrenman şeridi, uyku çubukları); kilo kartı yalnız kilo, kalan kg ve ilerleme çubuğu (hedef, fark ve değişim Kilo sekmesinde); kampı olmayan dövüşçüde kilo kartı yok; kamp yokken S20'de kilo isteğe bağlı (`TodayEntry.hasCamp`).
- Düzeltilen: iki sorgu `(a, b).wait` ile beklenince hata `ParallelWaitError`'a sarılıp "Beklenmeyen bir hata oluştu" gösteriyordu (testte yakalandı); sorgular ayrı beklenir (kilo kartı, `todayEntryProvider`). Ana sayfa artık yer tutucu metin göstermediği için 17 testteki "S06 · Yapım aşamasında" denetimi `find.byType(HomeScreen)` oldu.
- (b1) Üretilen: `fighterStatuses` ve `teamTodaysTrainings` (`models/dashboard.dart`), `teamStatusProvider`, `teamTodayTrainingProvider`, `screens/home/head_coach_dashboard.dart`; `CampRepository.fetchActiveCamps`, `WeightRepository.fetchMornings`. Yeni migration veya paket yok. Commit `6a7da61`. Ek: 7 FAB'a `heroTag: null` (aynı etiketli iki FAB sayfa geçişini bozuyordu).
- Kararlar: dövüşçü başına tek etiket (bayrak, yeni ağrı, kilo uyarısı sırasıyla); "Yeni ağrı bildirimleri" ayrı kart olmadı, ağrı satır etiketinde; kilo uyarısı son 8 günün sabah tartılarından ve aktif kamptan, kamp ve tartılar takım için tek sorguyla okunur. "Tekrar dene" listenin beş kaynağını birlikte yeniler (testte yakalandı: yalnız son provider'ı yenileyince hatalı kaynak önbellekte kalıyordu).
- (b2, b3) Üretilen: `activeFlags`, `flagRemaining`, `teamReadiness`, `bodyRegions`, `weightAlerts` (`models/dashboard.dart`), `DraftAnalysis` (`models/analysis.dart`); altı provider (`teamFlagsProvider`, `teamReadinessProvider`, `teamBodyMapProvider`, `teamWeightAlertsProvider`, `teamRecentSparringProvider`, `teamDraftAnalysesProvider`); `screens/home/physio_dashboard.dart`, `assistant_coach_dashboard.dart`; `widgets/` içinde `readiness_ring`, `body_map`, `weight_sparkline`, `status_tag`, `person_row`, `today_timeline`, `sparring_bars`, `draft_plan_row`, `dashboard_list_card`, `team_today_card`; `AnalysisRepository.fetchDrafts`. Yeni migration veya paket yok. Branş için `NamedSparring` (vuruş toplamları), `maxStrikes`, `NamedDraft`; `DraftAnalysis` artık dövüşçü, planlanan ve yazılan raunt sayısını taşır. Commit `5c73ac8`.
- Kararlar: Fizyo sayfasının ilk hâli yalnız listelerden oluşuyordu; üç tasarım çizildi, kullanıcı halka + vücut haritasını seçti ve yüksek yorgunluk kartını kaldırttı; Branş için halka, zaman çizgisi, vuruş çubukları ve plan ilerlemesi önerildi ve onaylandı. Çizimler `CustomPaint` ile (grafik kütüphanesi yok). Bayrak listesinde dövüşçü bir kez, en ağır bayrağıyla; "hazır" yalnız bayrağı olmayan demektir. Branş'ta son sparringler 3 kayıt ve her zaman "Tümü"; taslak analiz yalnız planlı ve tarihi geçmemiş maçlardan.
- (c) Üretilen: `supabase/migrations/0017_report_views_by_date.sql` (rapor view'ları kampın tarih aralığıyla), `rls_test.sql` SEC-35; `models/report.dart`, `repositories/report_repository.dart`, `providers/report_provider.dart`, `screens/reports/` (S32), `CampRepository.fetchFighterCamps`; ana sayfa rapor simgesi, S15 "Raporlar" düğmesi; yer tutucu ekran kaldırıldı. Yeni paket yok. Commit `49e8509`. `0017` Supabase'e yüklendi, `rls_test.sql` 197/197.
- Kararlar: rapor ekranda okunan kamp özetidir; antrenman ve maç analizi (LLM veya hesaba dayalı) şimdilik eklenmedi, indirilecek dosya (e) konuşulurken yeniden değerlendirilecek.
- (d) Üretilen: S05 bağlantıları, takımsız yönlendirme (`/reports`, `/settings`), `CampRepository.fetchOwnCamps`, raporda takım adı; yeni testler. Yeni migration veya paket yok. Commit `60c73cd`.
- Kararlar: dövüşçünün kamp seçimi aktif takımla sınırlı değildir, yeni takıma katılan da eski kamplarını görür; ayrılınan takımda aktif kalmış kamp ön seçilmez. Düzeltilen: kamp sorgusu takım adını `fight_camps`'tan istiyordu (doğrudan bağlantı yok, sunucu PGRST200 döndürdü; sahte depolu testler yakalamadı), takım adı maçın içinden alınır.
- (b1 yeniden) Baş Antrenör ana sayfası yeni tasarım. Üretilen: `attentionItems`, `upcomingFights` (`models/dashboard.dart`; `fighterStatuses` kaldırıldı), `teamAttentionProvider`, `teamFightsProvider`, `teamActiveCampsProvider`, `teamMorningsProvider`; `widgets/upcoming_fight_row`; `team_today_card` kaldırıldı, halka ve zaman çizgisi Fizyo ve Branş ile ortak. Yeni migration veya paket yok. Commit `0c10407`.
- Kararlar: halkanın altında yalnız sorunu olan dövüşçü yazar, kilo uyarısı maç satırına taşındı ve nedeniyle yazılır; aktif kamplar ve sabah tartıları ayrı provider oldu, böylece kamp veya tartı değişince Baş Antrenör ve Fizyo ana sayfası kendiliğinden yenilenir.
- (e) Üretilen: `services/report_pdf.dart` (PDF sayfaları ve grafikler), `CampReportData` ve `reportSentences` (`models/report.dart`), `ReportActions.downloadPdf`, `screens/reports/download_report_button.dart`, `services/pdf_saver.dart` ve `MainActivity.kt` (kaydetme ve açma), antrenman ve sparring depolarında `fetchRange`, `confirmAction` bağlantısı; `assets/fonts/` Roboto. Yeni paket `pdf` (onaylı). Yeni migration yok. Commit `fe674aa`.
- Kararlar: CSV yerine PDF; paylaşma düğmesi yerine indirme (yeri kullanıcı seçer, depolama izni istenmez, dosya kaydedilince açılır); değerlendirme cümleleri sayılardan kurulur, yapay zekâ kullanılmaz; serbest notlar dosyaya girmez; veri okunamazsa eksik rapor üretilmez. Düzeltilen: haftalık özet sorgusu sıra yönünü yazmadığı için haftalar yeniden eskiye geliyordu (S32 grafiği dahil); gerçek isteği denetleyen test eklendi (`repository_order_test.dart`).
- (e sonrası) Düzeltilen: yönü yazılmamış diğer sıralamalar (üyelikler, üyeler, haftanın antrenmanları, sakatlık güncellemeleri ve bölgeleri, sikletler, günlük durum) ters geliyordu; bütün sorgulara yön yazıldı. Kayıtlı seçimi olmayan çok takımlı kişide en eski takım açılır. Commit `d1d85c5`.
- (f1) Karar: kondisyoner ayrı rol veya Fizyo içinde uzmanlık değil, Branş Antrenörünün dördüncü branşı (`conditioning`); Fizyo antrenman planlamaz, yalnız okur. Üretilen: `0018_conditioning_coach.sql`, `seed.sql`, `rls_test.sql` SEC-27 ve SEC-29. Yerel PostgreSQL 18'de hem sıfırdan kurulumda hem mevcut veritabanı yükseltmesinde 207/207; Supabase'de 207/207. Commit `89b993d`.
- (f2) Üretilen: `conditioningDiscipline` ve "Kondisyon" etiketi (`models/team_member.dart`), `plannableTypes`, rol adı, `screens.dart` S23 erişimi, `home_screen.dart` "Antrenman planla" düğmesi; test güncellemeleri ve 3 yeni test. analyze temiz, 390 test. Yeni migration veya paket yok. Commit `32f134f`.

## Görsel elden geçirme (25.12.2026)
- (logo 1) Üretilen: `widgets/brand_logo.dart` (`ZeroMark` ve `BrandName`, `CustomPainter` ile), S01, S02 ve S03'te logo; Android `ic_launcher_foreground.xml`, `ic_launcher.xml`, `launch_background.xml`, `values-v31/styles.xml`; iPhone simge ve açılış PNG'leri; `brand_logo_test.dart` (5 test). Flutter'ın hazır simgeleri kaldırıldı. analyze temiz, 395 test. Yeni migration veya paket yok. Commit `bc5b15d`.
- Kararlar: simge ve açılış her zaman koyu; açık temada "Round" koyu yazılır; açılıştaki logo telefonun kendi açılışındakiyle aynı yer ve boyda.
- (işaretleme kuralı, BR-14) Üretilen: `0019_training_report_day.sql`, `rls_test.sql` SEC-36, `canBeReported` / `isUnmarked` (`models/training_session.dart`), S22, S23, ana sayfa şeridi ve PDF. analyze temiz, 401 test; yerel PostgreSQL 18'de 213/213, `0019` olmadan SEC-36'nın 3 kontrolü kalıyor.
- Kararlar: aynı gün zorunluluğu yok (unutulan antrenman yükten düşmesin); günü geçen boş kayıt "İşaretlenmedi" görünür, kendiliğinden "kaçırıldı" olmaz, uyuma girmez; gün Türkiye saatine göre.
- (planlama günü, BR-15) Kullanıcı fark etti: antrenman 1 yıl geriye kadar planlanabiliyordu. Üretilen: `0020_training_no_past_plan.sql`, `rls_test.sql` SEC-37, S23 tarih seçicisinde geçmiş günlerin kapatılması. analyze temiz, 403 test; yerel PostgreSQL 18'de 218/218, `0020` olmadan SEC-37'nin 3 kontrolü kalıyor. `0019` ve `0020` Supabase'e yüklendi, `rls_test.sql` 218/218.
- (kilit, BR-16) Kullanıcı denerken fark etti: işaretlenmiş antrenman yeni tarihe taşınınca işareti kalıyordu ve aynı gün saati gelmeden işaretlenebiliyordu. Üretilen: `0021_training_lock_reported.sql`, `rls_test.sql` SEC-38 ve SEC-36'nın bitiş saatine göre yenilenmesi, S23'te kilit yazısı ve "Antrenman bitince (…) değerlendirebilirsin". Baş Antrenörün API ile silebilmesi de kapandı. analyze temiz, 405 test; yerel PostgreSQL 18'de 224/224, `0021` olmadan 8 kontrol kalıyor. `0021` Supabase'e yüklendi, `rls_test.sql` 224/224. Üç kural tek commit: `cd2bb68`.
- Karar: işareti silmek yerine kilit, çünkü silinseydi RPE, yük ve rapor geriye dönük değişirdi; işaretleme başlangıçta değil bitişte açılır, çünkü RPE antrenmandan sonra verilir.
- Karar: planda olmayan antrenman sonradan eklenemez (bilinen kayıp; gerekirse ayrı bir işlem olarak eklenir).
- (logo 2) Üretilen: `widgets/fist_mark.dart` (`CustomPainter`), `EmptyState`'e çizim ve yönlendirme, `AsyncView.empty`, `well_done_dialog.dart`, `WeekProgress` ve `ofSuffix`, `TrainingActions.weekProgress`; `fist_mark_test.dart` (9 test). analyze temiz, 414 test. Yeni migration veya paket yok. Commit `6ee021c`.
- Kararlar: kart yalnız ilk "Tamamlandı"da çıkar; sayı antrenmanın kendi haftasınındır; hafta 5 saniyede okunamazsa kart sayısız açılır, çünkü kayıt zaten yapılmıştır.
- (renk dili) Üretilen: `05` "Renk dili" tablosu, `AppColors.data` (mavi), `StatusTone` ortak klasöre taşındı (`widgets/status_tag.dart`), `color_language_test.dart` (6 test). Düzeltilen 8 yer: rol etiketi gri; hafif temas şeridi ve kilo uyarı kartı sarı; dövüşçünün kilo çubuğu antrenördeki gibi yeşil veya sarı ("Planın dışında" yazısıyla); kilo, uyku ve haftalık yük grafikleri mavi (PDF dahil); maça 14 gün ve altı sarı; antrenman takviminde durum simgeleri renkli; "Tartıdan geçti" ortak yeşil. analyze temiz, 420 test. Yeni migration veya paket yok.
- (branş etiketi) Kondisyon antrenörünün ana sayfasında yalnız "Branş Antrenörü" yazıyordu; etikette ve takım seçicide branş da yazar (`Membership.roleLabel`); sığmazsa etiket adın altına iner. 2 yeni test, toplam 422.
- Karar: ana düğmeler kırmızı kalır (logoyla uyum); tehlike kırmızısı düğmeden etiket, simge ve yazıyla ayrılır.
- (kondisyon branşı) Sorun: kondisyoner, Branş Antrenörü rolünü paylaştığı için sparring ve rakip analizi de yazabiliyordu. Karar: branş kaldırıldı, bu türleri Baş Antrenör planlar; 4 rol kalır. Üretilen: `0022_remove_conditioning.sql`, SEC-29 yeniden yazıldı, S11'de üç branş, Branş Antrenörü ana sayfasında tek düğme düzeni.
- (sparring planı) Sorun: Branş Antrenöründe sparring hem antrenman planında hem "Sparring ekle"de çıkıyordu. Karar: takvime sparringi yalnız Baş Antrenör planlar. Üretilen: `0023_coach_no_sparring_plan.sql`, 3 güvenlik testi; antrenman formunda bayrak uyarısı (`RestrictionBanner`), 1 yeni test.
- (sparring türü) Karar: sparring antrenman değildir; iki antrenör de yalnız "Sparring ekle" ile oluşturur. Üretilen: `0024_sparring_not_training.sql`, antrenman formundan tür ve bayrak uyarısı çıkarıldı, SEC-29 güncellendi.
- (raunt günü) Sorun: ileri tarihli sparringe raunt ve vuruş girilebiliyordu. Karar: raunt yalnız sparring günü ve sonrası girilir (BR-17); partner, tarih ve silme açık kalır. Raundu olan kayıt ileri tarihe taşınamaz, yoksa kural dolaşılırdı. Üretilen: `0025_round_after_sparring_day.sql`, SEC-39 (8 kontrol), S25 ve tarih seçici, 3 yeni test.
- (şifre değiştirme) Karar: Ayarlar'da mevcut şifre sorulur. Supabase onu kendiliğinden sormadığı için yeniden girişle doğrulanır. Üretilen: `AuthRepository.changePassword`, `change_password_screen.dart` (`/settings/password`, takımsız kullanıcıya da açık), 4 yeni test; `change_password_test.dart` gerçek istemciyi yerel sunucuda dener.
- (geri dönüş) Sorun: düğmeler sayfaları `go` ile açtığı için geri oku çıkmıyor ya da gelinen sayfaya değil listeye dönüyordu. Üretilen: sayfa açan geçişler `push`; `back_navigation.dart` (`tabLeading`: sekmesi olmayan ekranda ok, `pageCloser`: kaydettikten sonra kapatma); `back_navigation_test.dart` (11 test; biri alt sayfanın `go` ile açılmasını yasaklar). Bildirimden açılanlar `go` ile kalır: menü dışından `push` uygulamayı çökertiyor.
- `dashboard_test.dart`: iki testin verisi günün tarihine bağlıydı, sabit tarihe alındı.
- (Ayarlar) Düğme sırası: Çıkış yap, Şifre değiştir, takımdan ayrıl, Hesabı sil.

## Adım 13 — testing (26.12.2026)
- (1) Üretilen: `07` her gereksinim için ayrı satır, durum ve kanıtla; `DURUM.md` "Adım 13" bölümünde fark listesi. Kod, test ve SQL değişmedi.
- Ölçüt: sahte depoyla çalışan arayüz testi sunucudaki kuralın kanıtı sayılmadı; bu yüzden beş gereksinim "test edilmedi" kaldı.
- (2) Üretilen: `test/overflow_test.dart` (bütün ekranlar, dört rol, uzun veri, klavye, 1,3 kat yazı) ve `lib/widgets/chart_axis.dart`. Düzeltilen: büyük yazıda "Bitmeyen maç planları" taşması ve bölünen grafik sayıları; haftalık kutuların genişliği; ağrı ve sakatlık formunda kesilen ipucu.
- (3) Üretilen: `integration_test/scenario_test.dart` (`docs/01` senaryosu; dört geçici hesap açar, sonunda siler) ve `rls_test.sql`'de SEC-40…43. `pubspec.yaml`'a Flutter SDK'nın `integration_test` paketi eklendi. Uygulama kodu değişmedi.
- (4) Bağımsız inceleme (`general-purpose` alt ajanı, opus, high; yalnız okudu): kritik veya yüksek bulgu yok, 5 orta, 11 düşük. Sunucu bulguları yerel PostgreSQL'de yeniden üretilerek doğrulandı. Düzeltilen 7: PDF'teki renk adı, eski kodla geri dönme, rekorun ezilmesi, yasakta eski sparringin düzenlenmesi, tartıdan sonraki kilo uyarısı, öne gelince ana sayfanın yenilenmesi, hata kodundan bilgi sızması (`0026`, SEC-44…47). Kalanlar `DURUM.md` fark listesinde.

## Doküman değişiklikleri
| Tarih | Değişiklik |
|---|---|
| 2026-12-26 | BR-18: sonuç maç gününden önce girilemez (02, 06, 07, 08 SEC-48, modules/fight-camp, 0027) |
| 2026-12-26 | Maç sonucunun yeri (S16, S17), kapanmış kampta analiz notu (S31) (modules/fight-camp, modules/opponent-analysis) |
| 2026-12-26 | İnceleme düzeltmeleri: BR-03, BR-07, BR-08 (02, 03, 04, 06, 07, 08 SEC-44…47, modules/role-management, modules/training-sparring, modules/weight-cut, 0026) |
| 2026-12-25 | Antrenman işaretleme zamanı, BR-14 (02, 06, 07, 08 T-29 ve SEC-36, modules/training-sparring, modules/dashboard, prompts/training-sparring, 0019) |
| 2026-12-25 | Geçmiş güne antrenman planlanamaz, BR-15 (02, 06, 07, 08 T-30 ve SEC-37, modules/training-sparring, prompts/training-sparring, 0020) |
| 2026-12-25 | İşaretlenen antrenman antrenöre kilitli, BR-16; işaretleme bitiş saatinden sonra, BR-14 (02, 06, 07, 08 T-29, T-31, SEC-36 ve SEC-38, modules/training-sparring, prompts/training-sparring, 0021) |
| 2026-12-25 | Sparring antrenman türü değil (06, 08, modules/training-sparring) |
| 2026-12-25 | Sparring planı yalnız Baş Antrenörde, planda bayrak uyarısı (06, 07, 08, modules/training-sparring) |
| 2026-12-25 | "Kondisyon" branşı kaldırıldı (01, 04, 05, 06, 08, modules) |
| 2026-12-25 | Renk dili kuralları (05, 08 T-32, modules/dashboard) |
| 2026-12-25 | Eksik kayıtlar tamamlandı: README sayıları, bu tabloda adım 12, `07`'ye test dosyaları, `08`'e SEC-19…23, dört kabul kriterinin denenmesi |
| 2026-12-25 | 11 dashboard-reporting v3: adım 12'de sonradan istenenler tarihli ek olarak yazıldı, v2 metni aynen duruyor (prompts/dashboard-reporting) |
| 2026-12-25 | "Eline sağlık!" kartının kuralları ve boş ekran yönlendirmesi (05, modules/training-sparring) |
| 2026-12-25 | Logo: yandan sıfır ve yumruğun kullanım yerleri, koyu zemin, açık temada yazı rengi (05, modules/user-management) |
| 2026-12-24 | Kondisyon antrenörünün ana sayfasında "Sparring ekle" yerine "Antrenman planla" (05, modules/dashboard) |
| 2026-12-24 | Fizyoterapist ve kondisyoner ayrıldı: Fizyo antrenmanı yalnız okur, kondisyoner "Kondisyon" branşlı Branş Antrenörüdür (README, 01, 04, 05, 06, 08 SEC-27 ve SEC-29, 09, modules/dashboard, modules/role-management, modules/training-sparring, prompts/training-sparring, seed, 0018) |
| 2026-12-22 | FR-38 değişti: CSV yerine kamp raporunu PDF olarak indirme; `pdf` paketi (02, 03, 05, 08 T-28, modules/reporting) |
| 2026-12-22 | Baş Antrenör ana sayfası yeniden tasarlandı: halka ve dikkat gerekenler, yaklaşan maçlar, bugünün programı (05, modules/dashboard) |
| 2026-12-22 | Baş Antrenör ana sayfası: durum listesi kuralları, ayrı ağrı kartı yok, düğme yerleşimi (05, modules/dashboard) |
| 2026-12-22 | Fizyo ve Branş Antrenörü ana sayfaları: kartlar, satır sınırı, hızlı işlemler; Fizyo'da takım durumu halkası ve vücut haritası, yüksek yorgunluk kartı kaldırıldı; Branş'ta halka, zaman çizgisi, vuruş çubukları, bitmeyen maç planları (05, modules/dashboard) |
| 2026-12-22 | Raporlar (S32): giriş yolları, tarih aralığı kuralı, SEC-35 (05, 08, modules/reporting, 0017) |
| 2026-12-22 | Geçmiş kayıtlar: dövüşçü bütün takımlardaki kamplarını görür, takımsız yönlendirme (modules/reporting) |
| 2026-12-21 | Ana sayfa tasarımı: üst başlıkta takım adı ve kişi adı, kilo ilerleme çubuğu ve haftalık hedef, kampsız dövüşçü kartları, haftalık antrenman şeridi, kamp yokken kilo isteğe bağlı (05, modules/dashboard, modules/weight-cut) |
| 2026-12-20 | Adım 12 kararları: takımsız kullanıcı S05'ten "Geçmiş kayıtlarım" ve "Ayarlar" açar; yüksek yorgunluk bugünün girişi; son sparringler en yeni 3; CSV indirme (FR-38) Ayarlar'da, veri türü başına dosya, sağlık uyarısı, ayrılma/silme hatırlatması (02, 05, 07, 08 T-28, 09, modules/dashboard, modules/reporting) |
| 2026-12-20 | Zilin yeri, sayaç sınırı ve sayfalama biçimi (modules/notification) |
| 2026-12-20 | SEC-33 rakip analizi güvenlik testi (08) |
| 2026-12-20 | S31: kamp sekmesinden giriş, bölüm bölüm kayıt, onaylı ve geri alınmaz yayın, biten kampta salt okunur (modules/opponent-analysis, prompts/opponent-analysis) |
| 2026-12-19 | Kayıt düzeni kuralı eklendi (00 "Kayıt"); prompt kayıt tablosu 04–09 dolduruldu, kabul kriterleri kanıtıyla işaretlendi, README güncellendi |
| 2026-12-19 | Kamplar zamanda çakışmaz, kamp içeriği tarih aralığından gelir, biten kamp salt okunur (02 BR-04, 07, 08 T-27 SEC-31, modules/fight-camp, modules/training-sparring, 0015) |
| 2026-12-18 | Yeni sakatlık rotası `/health/injuries/new` (yalnız F) (05, screens.dart) |
| 2026-12-18 | Sakatlık kaydını yalnız Fizyo yazar; Baş Antrenör okur ve bayrak koyar (01, 05 S27, 06, 08 SEC-30, modules/injury, prompts/injury, seed, 0014) |
| 2026-12-17 | Branş Antrenörü kendi branşının antrenmanını planlar (05, 06, 08 SEC-27…29, modules/training-sparring, seed, 0013) |
| 2026-12-17 | Sparring: S24 `?fighter=` ve kamp sekmesi, tarih aralığı süzgeci, `/sparring/new` (yalnız B, A), S25 düzenleme ve onaylı silme, aktif kampa bağlama, S15 "Sparring" düğmesi (05, 09, modules/training-sparring) |
| 2026-12-17 | Antrenman: S22 tek dövüşçü (`?fighter=`) ve kamp sekmesi, `/training/new` (yalnız B, F), plan aktif kampa bağlanır, iptal (silme yok), S15 "Antrenmanlar" düğmesi; branş ayrımı ileriye bırakıldı (05, 09, modules/training-sparring, DURUM) |
| 2026-12-17 | Son kesme ve resmi tartı: FR-36, FR-37, BR-12, BR-13 (01, 02, 04, 06, 07, 08, modules/fight-camp, modules/weight-cut, prompts/weight-cut); Baş Antrenörün tartı düzeltmesi S19 listesinden; hızlı düşüş ölçümü tanımlandı |
| 2026-12-16 | Kamp düzenleme ve iptal veritabanı fonksiyonuyla: `update_camp`, `cancel_camp` (modules/fight-camp, 08 SEC-24, 0011) |
| 2026-12-16 | S14: dövüşçüler tek seferde okunur, ekranda 20'şer gösterilir (modules/fight-camp) |
| 2026-12-12 | İlk gereksinimler: Admin, Baş Antrenör, Dövüşçü |
| 2026-12-12 | 4 rol, davet kodlu takım yapısı; Admin kaldırıldı; şema ve RLS yenilendi |
| 2026-12-13 | Antrenör/fizyo için çoklu takım; dövüşçü kendi geçmişini okur; sürüm kontrolü ve indeksler |
| 2026-12-13 | Denetim kaydı (FR-11, S33, audit_logs) ve rol yetkileri ekranı (FR-09, S13) çıkarıldı; 26 tablo, 31 ekran |
| 2026-12-13 | 10 modül dokümanı 11 başlıklı şablona getirildi; `complete_fight` fonksiyonu ve 23503/P0002 hata kodları eklendi |
| 2026-12-13 | Görsel stil "Köşe" seçildi; grafikler üç yerle sınırlı (05) |
| 2026-12-13 | Bağımsız inceleme kuralı: adım 3 sonrası ve teslim öncesi Opus alt ajanı (CLAUDE.md) |
| 2026-12-15 | Sağlık rızası veritabanında da zorunlu (06 "Adım 3 düzeltmeleri" #10–13, 0005, SEC-18 → 08 ve 07, user-management); provider önbelleği kullanıcıya göre ayrı ve oturumla silinir (03) |
| 2026-12-16 | Tek takımda Baş Antrenör (01, 02, 04, role-management); telefon takım üyelerine görünür (06, user-management, role-management); hesap silme kuralları (06) |
| 2026-12-16 | Şifre kuralı: harf + rakam + yaygın şifre engeli (06, user-management) |
| 2026-12-16 | Baş Antrenör S29'a ana sayfadaki "Rakipler" düğmesinden girer; yeni rakip adresi `/opponents/new` (05, 09, modules/opponent-analysis) |
| 2026-12-16 | Son kişi ayrılınca/hesabını silince takım: kimse olmadıysa silinir, eski üye varsa kodlar iptal (06, role-management, 0010) |

## Sıra
01 → 02 → 03 → 04 → 09A → 05 → 06 → 07 → 08 → 09B → 10 → 11 → 12

Prompt numarası dosyaya, adım numarası yapılış sırasına aittir; bu yüzden aynı değildir.

| Prompt | Adım | Dosya |
|---|---|---|
| 01 | 1 | [project-setup.md](project-setup.md) |
| 02 | 2 | [database-implementation.md](database-implementation.md) |
| 03 | 3 | [authentication.md](authentication.md) |
| 04 | 4 | [user-management.md](user-management.md) |
| 05 | 6 | [fight-camp.md](fight-camp.md) |
| 06 | 7 | [weight-cut.md](weight-cut.md) |
| 07 | 8 | [training-sparring.md](training-sparring.md) |
| 08 | 9 | [injury.md](injury.md) |
| 09 | 5 (9A), 10 (9B) | [opponent-analysis.md](opponent-analysis.md) |
| 10 | 11 | [notification.md](notification.md) |
| 11 | 12 | [dashboard-reporting.md](dashboard-reporting.md) |
| 12 | 13 | [testing.md](testing.md) |
