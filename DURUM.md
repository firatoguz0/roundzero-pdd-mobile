# Durum

## Tamamlanan
- Gereksinim, veritabanı, yetki, ekran ve modül dokümanları
- Prompt dosyaları
- Adım 1 (project-setup): Flutter projesi, paketler, tema, rotalar, ortak ekranlar (yükleniyor/hata/boş), yer tutucu ekranlar; 6 test geçti, emülatörde açıldı

- Adım 2 (database-implementation): `supabase/` altında şema, RLS, fonksiyonlar, view'lar, seed; Supabase'e yüklendi, `rls_test.sql` 41/41 geçti, Security Advisor uyarısız (13.12.2026). Supabase'de 26 tablo / 2 view sayımı ayrıca bildirilmedi (yerel denemede 26 tablo, hepsinde RLS)

- Adım 3 (authentication): giriş, kayıt + rıza, şifre sıfırlama, güvenli oturum saklama, rol bazlı yönlendirme ve alt menü; 70 test geçti, debug APK derlendi (15.12.2026). Bağımsız Opus incelemesi yapıldı, düzeltmeler uygulandı (`prompt-log.md`). **Kodda bitti; el testi ve commit bekliyor** (aşağıya bak)

## Sıradaki adım
Önce adım 3'ün kapanışı (aşağıdaki "Bekleyen işler"), sonra `docs/prompts/user-management.md` — takım, davet, profil (S05, S07, S08, S10–S12).
Sonraki sıra: `docs/prompts/prompt-log.md` içindeki liste.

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
- [x] Android SDK kurulumu; `flutter doctor` Android satırı temiz
- [x] Geçici geliştirici menüsü ve rol seçimi kaldırıldı (adım 3)
- [x] Supabase projesi açıldı, URL ve publishable anahtar `env.json` dosyasında (git'e eklenmez); bağlantı denendi (13.12.2026)
- [x] GitHub: https://github.com/firatoguz0/roundzero-pdd-mobile (herkese açık); her adım sonunda commit + push, numarası `docs/prompts/prompt-log.md` içine yazılır
- [x] Supabase panel ayarları (adım 3): "Confirm email" kapalı, en az şifre uzunluğu 8, Redirect URL `roundzero://reset`
- [ ] `supabase/migrations/0005_require_consent.sql` dosyasını Supabase SQL Editor'de çalıştır, sonra `rls_test.sql`'i yeniden çalıştır (beklenen: 44/44; SEC-18 ile 3 kontrol eklendi)
- [ ] Adım 3'ün el testi (emülatörde): kayıt → S05 → çıkış → giriş; yanlış şifre; rızasız kayıt engeli; uygulamayı kapat-aç (oturum korunuyor)
- [ ] Adım 3 commit + push; numarası `prompt-log.md` içine yazılır
- [ ] Adım 4'te: S05'teki geçici "Çıkış yap" kalıcı mı karar ver (gerekirse önce docs/05); profilde telefon/rıza zamanı görünürlüğü kararı (inceleme bulgusu 11)

## Bilinmesi gerekenler
- Geçerli SQL `supabase/` altındadır; değişiklik yeni bir migration dosyasıyla yapılır (yüklenmiş dosyalar yeniden çalıştırılmaz).
- Kararlar: 4 rol; antrenör ve fizyo birden fazla takımda olabilir, dövüşçü tek takımda; push bildirim yok.
- Hesabı Supabase panelinden elle eklersen `user_metadata` içine `{"health_consent": true}` yaz; yoksa veritabanı hesabı reddeder (0005).
- Test hesapları uygulamadan açılır (`seed.sql`'de kullanıcı yok). Takımlı rolü elle denemek için adım 4'ü bekle veya SQL Editor'den üyelik ekle.

## Ortam (13.12.2026)
- Proje yolu: D:\oguzf\roundzero (C sürücüsünde yer az)
- GRADLE_USER_HOME = D:\oguzf\gradle-cache, PUB_CACHE = D:\oguzf\pub-cache (kullanıcı ortam değişkeni)
- Android SDK: D:\oguzf\Android\Sdk (ANDROID_HOME); emülatör verisi: D:\oguzf\avd (ANDROID_AVD_HOME)
- Test cihazı: emülatör `Medium_Phone_API_37.0` (kullanıcı şimdilik telefon istemiyor). RAM 15,3 GB; emülatör açıkken az kalıyor, Gradle sınırı 2 GB
- Yeni `sdkmanager` NDK paket adını yanlış bölüyor; paket kurmak gerekirse `cmdline-tools\latest\bin\android.exe --sdk=... sdk install ndk/<sürüm>`
- Çalıştırma: `flutter run --dart-define-from-file=env.json` (env.json yokken uygulama "Supabase ayarı bulunamadı" ekranı gösterir)
