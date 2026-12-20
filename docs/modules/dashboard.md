# Modül: Ana Sayfa

## 1. Amaç ve kapsam
Her rolün o gün bilmesi gerekeni göstermek. (FR-31)
**Kapsam dışı:** kartları kullanıcının düzenlemesi, ana sayfada kayıt düzenleme, takımları birleştiren görünüm.

## 2. Veri modelleri
Yeni tablo modeli yoktur; diğer modüllerin modelleri kullanılır.
`DashboardData`: role göre kart listesi. `FighterStatus`: fighterId, fullName, activeRestriction?, hasWeightWarning, hasNewPain.

## 3. Veritabanı tabloları (yalnız okuma)
`team_members`, `fight_camps`, `fights`, `weight_targets`, `weight_logs`, `daily_checkins`, `training_sessions`, `sparring_sessions`, `pain_reports`, `injuries`, `training_restrictions`, `opponent_analyses`, `notifications`

## 4. Ekranlar (S06)
Üstte takım adı (vurgulu, takım seçici), bildirim zili, altında kişinin adı ve rolü ([05](../05-ui-ux-guidelines.md), "Ana sayfa üst başlığı").

| Rol | Kartlar | Hızlı işlem |
|---|---|---|
| Baş Antrenör | Dövüşçü durum listesi (bayrak ve uyarılılar üstte), bugünkü antrenmanlar, yeni ağrı bildirimi | Davet kodu, kamp aç |
| Branş Antrenörü | Aktif bayraklar, bugünkü antrenmanlar, son sparringler, taslak analizler | Sparring ekle |
| Fizyo/Kondisyoner | Yeni ağrı bildirimi, aktif sakatlık ve bayraklar, yüksek yorgunluk (≥4), kilo uyarıları | Bayrak ekle |
| Dövüşçü (kampı var) | Bayrak, maça kalan gün, kilo (son sabah kilosu, hedefe ilerleme çubuğu, tartıya kalan kg ve gün, haftalık hedef), bu haftanın antrenman şeridi ve bugünkü antrenman | Günlük giriş, ağrı bildir |
| Dövüşçü (kampı yok) | Bayrak, "Şu an kampın yok", son 7 gün (uyku, yorgunluk, ağrı bildirimi), bu haftanın antrenman şeridi ve bugünkü antrenman | Günlük giriş, ağrı bildir |

Her kart bağımsız yüklenir: iskelet, "kayıt yok" metni veya hata + Tekrar dene. Aşağı çekince yenilenir.

## 5. Kullanıcı işlemleri ve iş kuralları
- Karta dokununca ilgili ekran açılır.
- Kartlar yalnız aktif takımın verisini gösterir.
- "Haftalık hedef": bugüne eşit veya sonraki ilk `weight_targets` satırı (tarihiyle birlikte yazılır), yoksa `target_weight_kg`. Günlük hedef gösterilmez (karar 21.12.2026: gerçekçi değil).
- Kilo kartı yalnız aktif kampı olan dövüşçüde vardır. İlerleme = (başlangıç kilosu − son sabah kilosu) / (başlangıç − hedef), 0–%100 arasına sıkıştırılır. "Tartıya kalan": son sabah kilosu − kampın hedef kilosu (hedefteyse "Hedefte") ve kamp bitişine (resmi tartı günü) kalan gün.
- "Bu hafta" şeridi (pazartesi–pazar, iptal edilmeyen antrenmanlar): gün kutusu; kaçırılan varsa kırmızı, planlı varsa gri, hepsi tamamsa yeşil, antrenmansız gün kesikli, bugün çerçeveli. Sayaç: tamamlanan / iptal edilmeyen toplam.
- "Son 7 gün" kartı (bugün dahil): `daily_checkins` uyku (çubuk) ve yorgunluk (nokta), `pain_reports` olan günde ağrı simgesi; ağrı bildirimlerinin ayrıntısı yalnız Sağlığım'dadır.
- Aktif bayrak: `starts_on ≤ bugün` ve (`ends_on` boş veya `≥ bugün`).
- Yüksek yorgunluk: bugünün (cihazın yerel günü) `daily_checkins` kaydında `fatigue ≥ 4`. Bugün giriş yapmayan dövüşçü kartta görünmez (karar 20.12.2026).
- Son sparringler: en yeni 3 kayıt ve S24'e giden "Tümü" bağlantısı (karar 20.12.2026).
- Kamp yoksa boş durum; dövüşçüsü olmayan takımda "Davet kodu üret" yönlendirmesi.

## 6. Backend iletişimi
Ayrı fonksiyon yoktur. Her kart ilgili repository'den `select ... eq('team_id', t)` ile ve sınırlı satırla (`limit`) okur. Canlı güncelleme yalnız bildirim sayacında vardır.

## 7. Kimlik ve yetki
Sorgular RLS ile sınırlanır. Rolün erişemediği kart hiç sorgulanmaz.

## 8. Validasyon ve hata yönetimi
Veri girişi yoktur. Bir kartın hatası diğerlerini etkilemez. Ağ yoksa "Bağlantı yok" + Tekrar dene.

## 9. Diğer modüllerle ilişki
`fight-camp`, `weight-cut`, `training-sparring`, `injury`, `opponent-analysis`, `notification`, `role-management` (takım seçici).

## 10. Test senaryoları
- Her rol yalnız kendi kartlarını görür.
- Branş antrenörü ana sayfasında kilo ve teşhis bilgisi yok.
- Takım değişince eski takımın verisi görünmez.
- 360 dp genişlikte taşma olmaz.

## 11. Kodlama ve mimari
Ortak kurallar: [00](../00-ai-working-rules.md), [03](../03-technical-architecture.md).
Yeni repository yazılmaz; `dashboardProvider` mevcut repository'leri kullanır. Kartlar `lib/screens/home/widgets/`.
