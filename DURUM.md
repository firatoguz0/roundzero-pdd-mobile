# Durum

## Tamamlanan
- Gereksinim, veritabanı, yetki, ekran ve modül dokümanları
- Prompt dosyaları
- Adım 1 (project-setup): Flutter projesi, paketler, tema, rotalar, ortak ekranlar (yükleniyor/hata/boş), yer tutucu ekranlar; 6 test geçti, emülatörde açıldı

- Adım 2 (database-implementation): `supabase/` altında şema, RLS, fonksiyonlar, view'lar, seed; Supabase'e yüklendi, `rls_test.sql` 41/41 geçti, Security Advisor uyarısız (13.12.2026). Supabase'de 26 tablo / 2 view sayımı ayrıca bildirilmedi (yerel denemede 26 tablo, hepsinde RLS)

- Adım 3 (authentication): giriş, kayıt + rıza, şifre sıfırlama, güvenli oturum saklama, rol bazlı yönlendirme ve alt menü; 70 test geçti, debug APK derlendi (15.12.2026). Bağımsız Opus incelemesi yapıldı, düzeltmeler uygulandı (`prompt-log.md`). `0005` Supabase'e yüklendi, `rls_test.sql` 44/44 geçti; emülatörde el testi yapıldı (kayıt → S05, çıkış/giriş, şifre sıfırlama e-postası). Commit `a78871e`, GitHub'a push edildi.

- Adım 4 (user-management): S05, S07, S08, S10–S12, takım seçici, hesap silme; 107 test, `rls_test.sql` 64/64, migration `0006`–`0009` (16.12.2026). Ayrıntı aşağıda.

- Adım 4 sonrası düzeltmeler (16.12.2026): şifre kuralı harf + rakam + yaygın şifre engeli (`a7bfbf8`); son kişi ayrılınca takım kuralı (`0010`, 108 test, Supabase'e yüklendi, `rls_test.sql` 74/74)

## Adım 5 — rakip listesi (9A)
S29, S30 ve Baş Antrenör için ana sayfada "Rakipler" düğmesi: kod yazıldı, 122 test geçti, analyze temiz; emülatörde denendi (16.12.2026). Yeni SQL veya paket yok. Dövüşçü görünümü ve "maçı olan rakip silinemez" adım 6'da maç eklenince uygulamadan görülebilir.

## Adım 6 — maç ve dövüş kampı (üç parça; her parça denendikten sonra commit)
- (a) S14 dövüşçü listesi, S15 detayı: **kod yazıldı, 129 test geçti, analyze temiz; emülatörde denendi (16.12.2026)**
- (b) S18 kamp formu, S16 kamp listesi; S15'e aktif kamp ve "Kamp aç": **kod yazıldı, 138 test geçti, analyze temiz; emülatörde denendi (16.12.2026)**
- (c) S17 kamp detayı, düzenleme, sonuç girme, iptal: **kod yazıldı, 146 test geçti, analyze temiz; `0011` ve SEC-24 yerel PostgreSQL'de 87/87 (16.12.2026). `0011` Supabase'e yüklendi, `rls_test.sql` 87/87; emülatörde denendi**

## Adım 7 — kilo (`docs/prompts/weight-cut.md`; her parça denendikten sonra commit)
- (7-0) son kesme + resmi tartı: **kod yazıldı, 157 test geçti, analyze temiz; yerel RLS 99/99. `0012` Supabase'e yüklendi, `rls_test.sql` başarılı (kullanıcı bildirdi). emülatörde denendi, çalışıyor (17.12.2026). Commit `e6c8069`**
- (a) S20 günlük giriş: **kod yazıldı, 161 test geçti, analyze temiz (17.12.2026). emülatörde denendi; boş kilo mesajı düzeltildi (162 test)**
- (b) S19 kilo grafiği, BR-07 uyarısı, Baş Antrenörün tartı düzeltmesi: **kod yazıldı, 170 test geçti, analyze temiz; emülatörde denendi (17.12.2026). Adım 7 tamamlandı.**

## Adım 8 — antrenman ve sparring (`docs/prompts/training-sparring.md`; her parça denendikten sonra commit)
- (a) S22 antrenman takvimi, S23 detay/plan/değerlendirme, S17 "Antrenman" sekmesi, S15 "Antrenmanlar" düğmesi: **kod yazıldı, 191 test geçti, analyze temiz; emülatörde denendi, çalışıyor (17.12.2026). Yeni migration yok; `rls_test.sql`'e SEC-27 eklendi**
- (b) S24 sparring listesi, S25 rauntlar, sparring yasağı: **kod yazıldı, 204 test geçti, analyze temiz (17.12.2026). Yeni migration yok; `rls_test.sql`'e SEC-28 eklendi. emülatörde denendi, çalışıyor**
- (c) Branş Antrenörü kendi branşının antrenmanını planlar (Striking → Vuruş, Sparring; Güreş/BJJ → Güreş, BJJ, Sparring; branşsız → dördü): **kod yazıldı, 206 test geçti, analyze temiz (17.12.2026). `0013` Supabase'e yüklendi, `rls_test.sql` 124/124**

## Adım 9 — sakatlık (`docs/prompts/injury.md`; plan: (a) S21 + S26 ağrı listesi, (b) sakatlık kaydı + S27, (c) S28 bayraklar + ana sayfa)
- (9-0) Karar 18.12.2026: sakatlık kaydını yalnız Fizyo yazar, Baş Antrenör okur ve bayrak koyar. Dokümanlar, `0014` ve SEC-30 yazıldı; `0014` Supabase'e yüklendi, `rls_test.sql` 135/135 (19.12.2026)
- (a) S21 ağrı bildirimi, S26 ağrı listesi + "İncelendi", ana sayfada "Ağrı bildir" ve "Sağlık/Sağlığım" düğmeleri: **kod yazıldı, 217 test geçti, analyze temiz (18.12.2026). Yeni migration veya paket yok.**
- (b) S26 "Sakatlıklar" bölümü, yeni sakatlık formu (yalnız Fizyo), S27 detay + güncelleme zaman çizelgesi: **kod yazıldı, 226 test geçti, analyze temiz (18.12.2026). Yeni migration veya paket yok.**
- (c) S28 bayraklar, S27 "Bayrak koy", Branş Antrenörü ana sayfa düğmesi, dövüşçü ana sayfa uyarısı: **kod yazıldı, 242 test geçti, analyze temiz (19.12.2026). Yeni migration veya paket yok.**
- (d) S17 "Sağlık" sekmesi (planda atlanmıştı): **kod yazıldı, 245 test geçti, analyze temiz (19.12.2026). Yeni migration veya paket yok.** "Analiz" sekmesi adım 10'da.
- (e) Aynı seviyede çakışan bayrak engeli (`0016`, SEC-32): **kod yazıldı, 246 test geçti, yerel RLS 141/141 (19.12.2026). `0016` Supabase'e yüklendi; ikinci aynı bayrağın kaydedilmediği denendi; `rls_test.sql` Supabase'de 141/141.**
- [ ] Adım 13 bağımsız incelemesinde bakılacak: `guard_sparring` ve `check_camp_overlap` BEFORE tetikleyici olduğu için RLS'ten önce çalışıyor; takım ve dövüşçü kimliğini bilen yetkisiz biri hata kodundan yasak veya kamp olup olmadığını anlayabilir

## Kamp çakışması düzeltmesi (19.12.2026, kullanıcı fark etti)
Kamp detayındaki Antrenman ve Sparring sekmeleri dövüşçünün tüm kayıtlarını gösteriyordu (biten ve aktif kampta aynı veri). Karar: kamplar zamanda çakışmaz, içerik kampın tarih aralığından gelir; biten/iptal kamp salt okunur. **Kod yazıldı, 229 test geçti, analyze temiz. `0015` Supabase'e yüklendi, `rls_test.sql` 135/135 (19.12.2026).** Mevcut çakışan kamplara dokunulmaz.
- [ ] Adım 12'de: raporlar (`0004` view'ları `camp_id` ile topluyor) kampın tarih aralığına göre hesaplanmalı; `camp_id` kamp açılmadan önceki kayıtlarda boş

## Adım 10 — rakip ve raunt analizi (`docs/prompts/opponent-analysis.md`, 9B)
- (a) Antrenör tarafı, S17 "Analiz" sekmesi: **kod yazıldı, 255 test geçti, analyze temiz (20.12.2026). Yeni migration veya paket yok.**
- (b) Dövüşçü görünümü (yalnız yayınlanmış plan) ve `rls_test.sql` SEC-33: **kod yazıldı, 257 test geçti, analyze temiz, yerel PostgreSQL 18'de 160/160 (20.12.2026). Yeni migration yok. `rls_test.sql` Supabase'de 160/160. Emülatörde denendi, çalışıyor. Adım 10 tamamlandı.**
- [x] Adım 11'de: `/fights/:id/analysis` rotası hâlâ yer tutucu; "maç planı yayınlandı" bildirimine dokununca ilgili analiz açılmalı
- [ ] Adım 13 bağımsız incelemesinde bakılacak: `oa_upd` güncellemede `author_id` ve `fight_id` değişmesini engellemiyor

## Adım 11 — bildirimler (`docs/prompts/notification.md`; plan: (a) S09 + zil, (b) dokununca ilgili ekran, (c) sekiz olayın testleri; her parça denendikten sonra commit)
- (a) S09 bildirim listesi, Ana Sayfa'da zil ve okunmamış sayacı (Realtime), okundu / "Tümünü okundu yap": **kod yazıldı, 268 test geçti, analyze temiz (20.12.2026). Yeni migration veya paket yok. Emülatörde denendi. Commit `c7df023`.**
- (b) Bildirime dokununca ilgili ekran (gerekirse takım değişir), S31 `/fights/:id/analysis` sayfası: **kod yazıldı, 282 test geçti, analyze temiz (20.12.2026). Yeni migration veya paket yok. Emülatörde denendi. Commit `89c6d4e`.**
- (c) Sekiz olayın alıcı testleri (`rls_test.sql` SEC-34, 31 kontrol): **yazıldı, yerel PostgreSQL 18'de ve Supabase'de 191/191 (20.12.2026). Tetikleyicilerde eksik çıkmadı; yeni migration yok. Commit `a060c30`. Adım 11 tamamlandı.**

## Adım 12 — ana sayfalar ve raporlar (`docs/prompts/dashboard-reporting.md`; plan: (a) dövüşçü ana sayfası, (b) Baş Antrenör, Branş Antrenörü, Fizyo ana sayfaları, (c) S32 raporlar + view'ların kamp tarih aralığına geçmesi, (d) takımsız kullanıcının geçmişi ve ayarları, (e) kamp raporunu PDF olarak indirme; her parça denendikten sonra commit)
- (12-0) Kararlar 20.12.2026, dokümanlara işlendi (`02` FR-38, `05`, `07`, `08` T-28, `09`, `modules/dashboard.md`, `modules/reporting.md`): takımsız kullanıcı S05'ten "Geçmiş kayıtlarım" (S32) ve "Ayarlar" (S08) açar; yüksek yorgunluk bugünün girişine bakar; son sparringler en yeni 3 + "Tümü"; CSV Ayarlar'da "Verilerimi indir", veri türü başına ayrı dosya, paylaşım menüsüyle, sağlık uyarısı ve ayrılma/silme hatırlatması

- (12-1) Tasarım kararları 21.12.2026, dokümanlara işlendi (`05`, `modules/dashboard.md`, `modules/weight-cut.md`): ana sayfa üst çubuğunda takım adı vurgulu (takım seçici), altında kişinin adı + rol etiketi (dört rol); kilo kartı hedefe ilerleme çubuğu, tartıya kalan kg ve gün, günlük değil haftalık hedef; kampı olmayan dövüşçüde kilo kartı yok, "Şu an kampın yok" ve "Son 7 gün" (uyku, yorgunluk, ağrı) kartı; "Bu hafta" antrenman şeridi her dövüşçüde; kamp yokken Günlük giriş'te kilo isteğe bağlı
- (a) Dövüşçü ana sayfası: **kod yazıldı, 302 test geçti, analyze temiz (21.12.2026). Yeni migration veya paket yok.** Üst başlık (`TeamSwitcher`, `UserBadge`), kilo ilerleme kartı (`WeightProgress`), `WellnessCard`, `WeekStripView`; `CheckinRepository.fetchRange`; S20'de `TodayEntry.hasCamp`. Emülatörde denendi. Commit `82898dd`; kilo kartı sadeleştirmesi `a007689`.
- (b1) Baş Antrenör ana sayfası: **tamamlandı, commit `6a7da61`, 311 test geçti, analyze temiz (22.12.2026). Yeni migration veya paket yok.** Ayrıca 7 FAB'a `heroTag: null` eklendi (çift FAB hero çakışması). Dövüşçü durum listesi (`fighterStatuses`, en çok 5 satır + "Tümü"), bugünkü takım antrenmanları, Kamp aç / Davet kodu / Sağlık / Rakipler düğmeleri; `CampRepository.fetchActiveCamps` ve `WeightRepository.fetchMornings` (takım için tek sorgu).
- (b2) Fizyo ve (b3) Branş Antrenörü ana sayfaları: **tamamlandı, commit `5c73ac8`, 336 test geçti, analyze temiz (22.12.2026). Yeni migration veya paket yok.** Fizyo: takım durumu halkası (sparringe hazır / hafif temas / yasak), ağrı ve sakatlık haritası (vücut çizimi), aktif bayraklar (kalan gün), kilo uyarıları (7 günlük çizgi), "Bayrak ekle" ve "Sakatlık ekle"; yüksek yorgunluk kartı kaldırıldı. Branş: aynı halka ve altında bayraklı dövüşçüler, bugünün programı (zaman çizgisi), son 3 sparring (yediği/attığı vuruş çubukları, fark), bitmeyen maç planları (maça kalan gün, yazılan raunt), "Sparring ekle" ve "Bayraklar". `AnalysisRepository.fetchDrafts` eklendi. Sırada (c) S32 raporlar.
- (c) S32 raporlar: **tamamlandı, commit `49e8509`, 347 test geçti, analyze temiz (22.12.2026). Yeni paket yok. `0017` Supabase'e yüklendi, `rls_test.sql` 197/197 (SEC-35 eklendi).** Kamp seçimi, kilo, günlük durum, antrenman, sparring ve sağlık bölümleri role göre; giriş ana sayfadaki rapor simgesi ve dövüşçü detayındaki "Raporlar". Rapor değerleri `camp_id` yerine kampın tarih aralığıyla sayılır. Yer tutucu ekran kaldırıldı. Kamp analizi eklenmedi (karar: indirilen dosya için ileride konuşulacak).
- (d) Takımsız kullanıcı ve eski takım geçmişi: **tamamlandı, commit `60c73cd`, 352 test geçti, analyze temiz (22.12.2026). Yeni migration veya paket yok.** S05'te "Geçmiş kayıtlarım" ve "Ayarlar"; dövüşçü raporda bütün takımlardaki kendi kamplarını görür (FR-35).
- (b1 yeniden) Baş Antrenör ana sayfasının yeni tasarımı: **tamamlandı, commit `0c10407`, 355 test geçti, analyze temiz (22.12.2026). Yeni migration veya paket yok.** Durum listesinin yerine takım durumu halkası ve dikkat gerekenler, yaklaşan maçlar (kalan gün, kilo ilerleme çubuğu, kilo uyarısı), bugünün programı (zaman çizgisi).
- (e) Kamp raporunu PDF olarak indirme (FR-38, karar 22.12.2026: CSV'nin yerine): **tamamlandı, commit `fe674aa`, 379 test geçti, analyze temiz; emülatörde denendi (22.12.2026). Yeni migration yok; yeni paket `pdf` ve Roboto yazı tipi (onaylı).** S32'de "PDF indir": önce uyarı, sonra telefonun kaydetme ekranı, kaydedilen dosya açılır (Android kodu `MainActivity.kt`; iPhone'da paylaşım menüsü); bölümler role göre; ayrılma ve hesap silme pencerelerinde hatırlatma. Haftalık yük grafiğinde haftaların ters sırası düzeltildi (S32 ve PDF).
- (f1) Fizyoterapist ve kondisyoner ayrımı, kurallar (karar 24.12.2026): **dokümanlar, `0018_conditioning_coach.sql`, `seed.sql` ve `rls_test.sql` (SEC-27, SEC-29) yazıldı; `0018` Supabase'e yüklendi, `rls_test.sql` 207/207 (24.12.2026). Commit `89b993d`.** Fizyo antrenmanı yalnız okur; kondisyoner, branşı "Kondisyon" olan Branş Antrenörüdür.
- (f2) Fizyoterapist ve kondisyoner ayrımı, uygulama: **commit `32f134f`, 390 test geçti, analyze temiz (24.12.2026). Yeni migration veya paket yok.** Rol adı "Fizyoterapist"; S11'de "Kondisyon" branşı; `plannableTypes` (Fizyo boş, kondisyon antrenörü üç tür); `/training/new` yalnız Baş ve Branş Antrenörüne açık; kondisyon antrenörünün ana sayfasında "Antrenman planla".

## Sıradaki adım
**Buradan devam:** Adım 13 tamamlandı (26.12.2026).

Genel görsel elden geçirme, sıra (karar 25.12.2026):
1. Logo parça 1, yandan sıfır (Android ve iPhone simgesi ve açılışı, S01, S02, S03): **tamamlandı, commit `bc5b15d`, 395 test geçti, analyze temiz (25.12.2026). Yeni migration veya paket yok.** `lib/widgets/brand_logo.dart`; Android `ic_launcher_foreground.xml` ve `values-v31`; iPhone PNG'leri.
2. Antrenman tarih kuralları (BR-14, BR-15, BR-16): **tamamlandı, commit `cd2bb68`, 405 test geçti, analyze temiz; yerel PostgreSQL 18'de 224/224 (25.12.2026). `0019`, `0020` ve `0021` Supabase'e yüklendi, `rls_test.sql` 224/224.** Antrenman bitmeden işaretlenemez, sonradan işaretlenebilir; günü geçip boş kalan "İşaretlenmedi" görünür; geçmiş güne antrenman planlanamaz ve taşınamaz; işaretlenen antrenman antrenöre kilitlidir. Yeni paket yok.
3. Logo parça 2, yumruk: **tamamlandı, commit `6ee021c`, 414 test geçti, analyze temiz (25.12.2026). Yeni migration veya paket yok.** `lib/widgets/fist_mark.dart`; antrenman ve sparring boş ekranları (arama sonucu boşsa çıkmaz); dövüşçü antrenmanı ilk kez "Tamamlandı" yapınca "Eline sağlık!" kartı (`well_done_dialog.dart`), antrenmanın kendi haftasını sayar.

Logo kuralları `docs/05` "Logo" bölümündedir.

Sonra gelenler, sırayla; her parçaya başlamadan kullanıcı onayı alınır:
1. Renk dili: aynı renk her ekranda aynı anlamda (`05` "Renk dili"): **kod yazıldı, 422 test geçti, analyze temiz (25.12.2026). Yeni migration veya paket yok.** Durum renkleri `lib/widgets/status_tag.dart`, veri rengi `AppColors.data`; düğmeler kırmızı kaldı. Rol etiketinde branş da yazar. Commit `2d43810`.
2. "Kondisyon" branşı kaldırıldı (karar 25.12.2026; f1 ve f2'deki kondisyoner kuralının yerine): **420 test geçti, analyze temiz; yerel PostgreSQL 18'de 221/221. `0022` Supabase'e yüklendi, `rls_test.sql` 221/221 (25.12.2026).** Kondisyon, kuvvet ve toparlanmayı yalnız Baş Antrenör planlar; bu branştaki üyelerin branşı boşalır, kayıtlar kalır. `0022_remove_conditioning.sql`; yeni paket yok. Haftalık yük kartı bu yüzden yapılmayacak. Commit `9539404`.
3. Takvime sparringi yalnız Baş Antrenör planlar (karar 25.12.2026); Branş Antrenörü sparring sonucunu yine girer. Antrenman formunda sparring planlanırken o günün bayrağı uyarı kartıyla görünür, planı engellemez. **421 test geçti, analyze temiz; yerel PostgreSQL 18'de 224/224. `0023` Supabase'e yüklendi, `rls_test.sql` 224/224 (25.12.2026).** `0023_coach_no_sparring_plan.sql`; yeni paket yok. Commit `922d6c5`.
4. Sparring antrenman türü değildir (karar 25.12.2026; 3. maddenin yerine): Baş ve Branş Antrenörü yalnız "Sparring ekle" ile oluşturur, antrenman planında kimseye çıkmaz; plandaki bayrak uyarısı bu yüzden kaldırıldı. Eski sparring planları görünür ve iptal edilebilir. **422 test geçti, analyze temiz; yerel PostgreSQL 18'de 226/226. `0024` Supabase'e yüklendi, `rls_test.sql` 226/226 (25.12.2026).** `0024_sparring_not_training.sql`; yeni paket yok. Commit `c3b9ffe`.
5. Raunt, sparring günü gelmeden girilemez; raundu girilmiş sparring ileri tarihe taşınamaz (BR-17, karar 25.12.2026). Ayarlar'a "Şifre değiştir" eklendi (FR-03): mevcut şifre sorulur. **429 test geçti, analyze temiz; yerel PostgreSQL 18'de 234/234. `0025` Supabase'e yüklendi, `rls_test.sql` 234/234 (25.12.2026).** `0025_round_after_sparring_day.sql`, `change_password_screen.dart`; yeni paket yok. Commit `dbb1d39`.
6. Geri dönüş (karar 26.12.2026, `05` "Geri dönüş"): düğmeyle açılan sayfada geri oku gelinen sayfaya döner; kaydedince forma dönülmez. **440 test geçti, analyze temiz (26.12.2026). Yeni migration veya paket yok.** `lib/core/router/back_navigation.dart`, `test/back_navigation_test.dart`. Commit `3620aac`.
7. Adım 13: testler ve bağımsız inceleme (`docs/prompts/testing.md`); ayrıntı aşağıdaki "Adım 13" bölümünde.

Emülatörde denenecek (f2): Fizyoterapistte "Plan ekle" düğmesinin olmaması.

Biten: adım 1–11 ve adım 12 (a)–(f). Hepsi commit edildi ve GitHub'da (`ef60773`).

## Adım 13 — test ve doğrulama (`docs/prompts/testing.md`; dört parça, her parça ayrı onayla)
- (1) Gereksinim denetimi: **tamamlandı (26.12.2026). 440 test geçti, analyze temiz; kod ve veritabanı değişmedi.** 36 gereksinim: 30 geçti, 1 kaldı (FR-23), 5 test edilmedi (FR-03, FR-07, FR-08, FR-13, FR-22). Durumlar ve eksik parçalar `docs/07`'de. Commit `e4bbf4c`.
- (2) 360 dp ve 430 dp taşma denetimi: **tamamlandı (26.12.2026). 492 test geçti, analyze temiz; yeni migration veya paket yok.** Normal yazıda taşma çıkmadı; 1,3 kat yazıda bir taşma çıktı, düzeltildi. Kalıcı test: `test/overflow_test.dart`. Commit `21652c6`.
- (3) `docs/01` senaryosunun uçtan uca testi: **tamamlandı (26.12.2026). Senaryo gerçek sunucuda geçti (`integration_test/scenario_test.dart`); test hesapları ve takımı silindi. `rls_test.sql`'e SEC-40…43 eklendi, yerel PostgreSQL 18'de 267/267.** 492 test geçti, analyze temiz. Uygulama kodu değişmedi. `docs/07`: 35 geçti, 1 kaldı (FR-23). Commit `ae7d6ee`.
- (4) Bağımsız inceleme (`CLAUDE.md`): **yapıldı (26.12.2026); kritik veya yüksek bulgu yok, 5 orta ve 11 düşük. Kullanıcının seçtiği 7'si düzeltildi: 496 test geçti, analyze temiz, yerel PostgreSQL 18'de 280/280.** Yeni migration `0026_review_fixes.sql`, yeni paket yok. Commit `c7b6ff6`.
  - [x] `0026` Supabase'e yüklendi, `rls_test.sql` 280/280 geçti (26.12.2026)

### Fark listesi (26.12.2026; kararı kullanıcı verir)
- [x] Dövüşçü listesi ve detayında (S14, S15) bugün geçerli bayrak görünüyor (FR-23, 26.12.2026): 499 test geçti, analyze temiz. `docs/07`: 36 gereksinimin 36'sı geçti. Commit `9655c6a`.
- [x] Maç sonucu kamp listesinde ve kamp detayının üstünde yazıyor; kapanmış kampta analizin neden değişmediği yazıyor (26.12.2026): 504 test geçti, analyze temiz. Commit `2b64be4`.
- [x] Maç gününden önce sonuç girilemez (BR-18, `0027`, 26.12.2026): 505 test geçti, analyze temiz, yerel PostgreSQL 18'de 282/282. Uçtan uca senaryo testi bu kurala göre değişti (sonuç yerine iptal). Commit `2591756`.
  - [ ] Kullanıcı Supabase SQL Editor'de sırayla çalıştırır: `0027_result_after_fight_day.sql`, sonra `rls_test.sql` (beklenen: 282 geçti, 0 kaldı)
- [ ] Alt menüdeki bir sekmedeyken telefonun geri hareketi uygulamayı kapatıyor. Öneri: önce Ana Sayfa'ya dönsün, yalnız Ana Sayfa'dan çıkılsın
- [ ] Branş Antrenörü ana sayfasındaki "Son sparringler" henüz yapılmamış ileri tarihli sparringi de "Raunt girilmemiş" diye gösteriyor
- [ ] Kullanılmayanlar: kampın "Planlı" durumu hiç oluşmuyor; `sparring_sessions.training_session_id` uygulamada yok
- [ ] İncelemeden kalan, düşük: tartı günü maçtan sonraya seçilebiliyor; kampın bitişi değişince ara hedefler ve eski resmi tartı yerinde kalıyor; antrenör API ile bitmemiş antrenmanı tamamlandı yapabiliyor; `oa_upd` analizin maçını ve yazarını değiştirmeyi engellemiyor; SEC-17 ve SEC-29 yeterince sıkı değil; senaryo testinin temizliği başarısız olursa test düşmüyor; Sağlık sekmesi 50 ağrı bildiriminden eskisini göstermiyor; Android yedekleme ayarı açık
- [ ] Testler: sabit tarihler gün geçince bozulabilir (yaklaşık 190 yer); S24 tarih aralığı süzgeci, rekorun artması, NFR-07 ve NFR-09'un dokunma hedefi denetlenmedi
- [ ] Görünüm, düzeltilmedi: büyük yazıda alt menüde ve "Bayraklar" düğmesinde kelime bölünüyor (360 dp); "99+" bildirim sayısı sağ kenara yapışıyor
- [ ] Dokümanda eski veya eksik: `04` (`is_head_coach`), `05` (S20 yetkisi, "[Fizyo]" etiketi), `06` ("henüz çalıştırılmadı" notu), `09` §5 (`/new` rotaları), `modules/weight-cut.md` (akşam tartısının rengi gri), `modules/notification.md` (yinelenen satır, eski "adım 2" ifadesi)

## Adım 4 parçaları
`docs/prompts/user-management.md` — takım, davet, profil (S05, S07, S08, S10–S12). **Parçalara bölündü** (karar 15.12.2026). Her parça (a, b, c, d) bitince commit + push (karar 16.12.2026):
- (a) S05 takım kur/katıl + takım seçici + ana sayfa — **kod yazıldı, 85 test geçti, analyze temiz, commit edildi (`Adım 4a`, 809b834); emülatörde el testi yapıldı, çalıştı (16.12.2026)**
- (b) **Kod yazıldı, 95 test geçti, analyze temiz (16.12.2026); `0006` Supabase'e yüklendi, `rls_test.sql` 49/49 geçti; emülatörde denendi (kodla katılma, dövüşçü görünümü), kullanıcı göze çarpan hata görmedi; `Adım 4b`.** S10–S12 üyeler, davet kodları (Kopyala/Paylaş; `share_plus` pubspec'te zaten var). Telefon ve rıza zamanı takım üyelerine **görünmeyecek** (karar): `profiles_sel` daraltan migration `0006` + doküman güncellemesi
- (c) S07 profil, S08 ayarlar — **kod yazıldı, 104 test geçti, analyze temiz (16.12.2026); emülatörde denendi; `Adım 4c`. Ardından "tek takımda Baş Antrenör" kuralı (`0007`, 105 test). Telefon takım üyelerine görünür (`0008` Supabase'e yüklendi, `rls_test.sql` 56/56)**
- (d) `delete-account` Edge Function — **kod yazıldı, 107 test geçti (16.12.2026); `0009` yüklendi, `rls_test.sql` 64/64, `delete-account` panelden (Via Editor) yüklendi; emülatörde deneme hesabı silindi; `Adım 4d`. Tek Baş Antrenör engeli `rls_test.sql` ve widget testiyle doğrulandı**

## Yol haritası
| Adım | Prompt | Sonunda ne görürsün |
|---|---|---|
| 1 | project-setup | Telefonda açılan boş uygulama |
| 2 | database-implementation | Supabase'de 26 tablo |
| 3 | authentication | Kayıt ol, giriş yap |
| 4 | user-management | Takım kur, davet koduyla katıl |
| 5 | opponent-analysis (9A) | Rakip listesi |
| 6 | fight-camp | Maç ve dövüş kampı |
| 7 | weight-cut | Tartı girişi ve grafik |
| 8 | training-sparring | Antrenman takvimi, sparring |
| 9 | injury | Ağrı, sakatlık, sparring yasağı |
| 10 | opponent-analysis (9B) | Raunt analizi |
| 11 | notification | Bildirimler |
| 12 | dashboard-reporting | Ana sayfalar ve raporlar |
| 13 | testing | Teslime hazır uygulama |

## Bekleyen işler
- [ ] İleride gerekirse: haftalık hedefler arasında günlük hedef hesabı (karar 17.12.2026: şimdilik yok, uygulama karmaşıklaşmasın)
- [x] Android SDK kurulumu; `flutter doctor` Android satırı temiz
- [x] Geçici geliştirici menüsü ve rol seçimi kaldırıldı (adım 3)
- [x] Supabase projesi açıldı, URL ve publishable anahtar `env.json` dosyasında (git'e eklenmez); bağlantı denendi (13.12.2026)
- [x] GitHub: https://github.com/firatoguz0/roundzero-pdd-mobile (herkese açık); her adım sonunda commit + push, numarası `docs/prompts/prompt-log.md` içine yazılır
- [x] Supabase panel ayarları (adım 3): "Confirm email" kapalı, en az şifre uzunluğu 8, Redirect URL `roundzero://reset`
- [x] `0005_require_consent.sql` Supabase'e yüklendi, `rls_test.sql` 44/44 (15.12.2026)
- [x] Adım 3'ün el testi (emülatörde)
- [x] Adım 3 commit `a78871e`; numarası `prompt-log.md` içine yazıldı
- [x] Adım 3 push edildi (GitHub, 155681d)
- [x] Adım 4: S05'teki "Çıkış yap" kalıcı; telefon takım üyelerine görünür, rıza zamanı gizli (`0006`, `0008`)

- [x] Adım 12'de: verileri CSV olarak indirme (karar 16.12.2026) yerine kamp raporu PDF olarak indirilir (karar 22.12.2026, adım 12 (e))
- [x] Yönü yazılmamış sorgular azalan sırada geliyordu (paketin varsayılanı); bütün `.order(...)` çağrılarına yön yazıldı, `repository_order_test.dart` gerçek isteği denetler (387 test, analyze temiz, 22.12.2026, commit `d1d85c5`)
- [x] Görsel kimlik (istek 16.12.2026): logo, uygulama simgesi ve yumruk uygulandı (`bc5b15d`, `6ee021c`)

## Bilinmesi gerekenler
- Geçerli SQL `supabase/` altındadır; değişiklik yeni bir migration dosyasıyla yapılır (yüklenmiş dosyalar yeniden çalıştırılmaz).
- Kararlar: 4 rol; antrenör ve fizyo birden fazla takımda olabilir ama kişi yalnız bir takımda Baş Antrenör olabilir (16.12.2026, `0007` Supabase'e yüklendi, `rls_test.sql` 52/52); telefon isteğe bağlı, takımın aktif üyeleri görür; dövüşçü tek takımda; push bildirim yok.
- Hesabı Supabase panelinden elle eklersen `user_metadata` içine `{"health_consent": true}` yaz; yoksa veritabanı hesabı reddeder (0005).
- Test hesapları uygulamadan açılır (`seed.sql`'de kullanıcı yok). Takımlı rol için uygulamada davet koduyla katıl.
- `delete-account` Supabase panelinden (Edge Functions → Via Editor) yüklenir; kod değişirse `supabase/functions/delete-account/index.ts` yeniden yapıştırılır.

## Ortam (13.12.2026)
- Proje yolu: D:\oguzf\roundzero (C sürücüsünde yer az)
- GRADLE_USER_HOME = D:\oguzf\gradle-cache, PUB_CACHE = D:\oguzf\pub-cache (kullanıcı ortam değişkeni)
- Android SDK: D:\oguzf\Android\Sdk (ANDROID_HOME); emülatör verisi: D:\oguzf\avd (ANDROID_AVD_HOME)
- Test cihazı: emülatör `Medium_Phone_API_37.0` (kullanıcı şimdilik telefon istemiyor). RAM 15,3 GB; emülatör açıkken az kalıyor, Gradle sınırı 2 GB
- Yeni `sdkmanager` NDK paket adını yanlış bölüyor; paket kurmak gerekirse `cmdline-tools\latest\bin\android.exe --sdk=... sdk install ndk/<sürüm>`
- Çalıştırma: `flutter run --dart-define-from-file=env.json` (env.json yokken uygulama "Supabase ayarı bulunamadı" ekranı gösterir)
