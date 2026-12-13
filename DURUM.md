# Durum

## Tamamlanan
- Gereksinim, veritabanı, yetki, ekran ve modül dokümanları
- Prompt dosyaları
- Adım 1 (project-setup): Flutter projesi, paketler, tema, rotalar, ortak ekranlar (yükleniyor/hata/boş), yer tutucu ekranlar; 6 test geçti, emülatörde açıldı

- Adım 2 (database-implementation): `supabase/` altında şema, RLS, fonksiyonlar, view'lar, seed; Supabase'e yüklendi, `rls_test.sql` 41/41 geçti, Security Advisor uyarısız (13.12.2026). Supabase'de 26 tablo / 2 view sayımı ayrıca bildirilmedi (yerel denemede 26 tablo, hepsinde RLS)

## Sıradaki adım
`docs/prompts/authentication.md` — kayıt, giriş, oturum (S01–S04).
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
- [ ] Giriş eklenince (adım 3) geçici geliştirici menüsünü (`lib/screens/dev_menu_screen.dart`) ve `active_role_provider` içindeki rol seçimini kaldır
- [x] Supabase projesi açıldı, URL ve publishable anahtar `env.json` dosyasında (git'e eklenmez); bağlantı denendi (13.12.2026)
- [x] GitHub: https://github.com/firatoguz0/roundzero-pdd-mobile (herkese açık); her adım sonunda commit + push, numarası `docs/prompts/prompt-log.md` içine yazılır

## Bilinmesi gerekenler
- Geçerli SQL `supabase/` altındadır; değişiklik yeni bir migration dosyasıyla yapılır (yüklenmiş dosyalar yeniden çalıştırılmaz).
- Kararlar: 4 rol; antrenör ve fizyo birden fazla takımda olabilir, dövüşçü tek takımda; push bildirim yok.

## Ortam (13.12.2026)
- Proje yolu: D:\oguzf\roundzero (C sürücüsünde yer az)
- GRADLE_USER_HOME = D:\oguzf\gradle-cache, PUB_CACHE = D:\oguzf\pub-cache (kullanıcı ortam değişkeni)
- Android SDK: D:\oguzf\Android\Sdk (ANDROID_HOME); emülatör verisi: D:\oguzf\avd (ANDROID_AVD_HOME)
- Test cihazı: emülatör `Medium_Phone_API_37.0` (kullanıcı şimdilik telefon istemiyor). RAM 15,3 GB; emülatör açıkken az kalıyor, Gradle sınırı 2 GB
- Yeni `sdkmanager` NDK paket adını yanlış bölüyor; paket kurmak gerekirse `cmdline-tools\latest\bin\android.exe --sdk=... sdk install ndk/<sürüm>`
- Çalıştırma: `flutter run --dart-define-from-file=env.json` (env.json yokken: `flutter run`)
