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
Üstte takım seçici ve bildirim zili.

| Rol | Kartlar | Hızlı işlem |
|---|---|---|
| Baş Antrenör | Dövüşçü durum listesi (bayrak ve uyarılılar üstte), bugünkü antrenmanlar, yeni ağrı bildirimi | Davet kodu, kamp aç |
| Branş Antrenörü | Aktif bayraklar, bugünkü antrenmanlar, son sparringler, taslak analizler | Sparring ekle |
| Fizyo/Kondisyoner | Yeni ağrı bildirimi, aktif sakatlık ve bayraklar, yüksek yorgunluk (≥4), kilo uyarıları | Bayrak ekle |
| Dövüşçü | Bayrak, maça kalan gün, son sabah kilosu, hedefe fark, bugünkü antrenman | Günlük giriş, ağrı bildir |

Her kart bağımsız yüklenir: iskelet, "kayıt yok" metni veya hata + Tekrar dene. Aşağı çekince yenilenir.

## 5. Kullanıcı işlemleri ve iş kuralları
- Karta dokununca ilgili ekran açılır.
- Kartlar yalnız aktif takımın verisini gösterir.
- "Hedef": bugüne eşit veya sonraki ilk `weight_targets` satırı, yoksa `target_weight_kg`.
- Aktif bayrak: `starts_on ≤ bugün` ve (`ends_on` boş veya `≥ bugün`).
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
