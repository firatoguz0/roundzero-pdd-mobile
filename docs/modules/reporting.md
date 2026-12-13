# Modül: Raporlama

## 1. Amaç ve kapsam
Kamp performansını özetlemek. (FR-32)
**Kapsam dışı:** PDF/Excel dışa aktarma, takımlar arası karşılaştırma.

## 2. Veri modelleri
| Model | Alanlar |
|---|---|
| `TrainingSummary` | campId, completed, missed, weeklyLoad (hafta → yük) |
| `SparringSummary` | campId, roundCount, avgRating?, strikeDiff |
| `CampReport` | camp, weightSeries, checkinSeries, training, sparring, injuryCount |

Kilo ve günlük durum serileri `weight-cut` modellerini kullanır.

## 3. Veritabanı tabloları (yalnız okuma)
`fight_camps`, `weight_targets`, `weight_logs`, `daily_checkins`, `training_sessions`, `sparring_sessions`, `sparring_rounds`, `injuries`

## 4. Ekranlar (S32)
Kamp seçimi ve bölümler (grafikler `fl_chart`):

| Bölüm | Gösterim | Kim görür |
|---|---|---|
| Kilo | Gerçek/hedef grafiği | B, F, D |
| Günlük durum | Uyku ve yorgunluk eğilimi | B, F, D |
| Antrenman | Uyum, haftalık yük | Tümü |
| Sparring | Raunt sayısı, ortalama puan, fark | B, A, D |
| Sağlık | Sakatlık sayısı | B, F, D |

Her bölüm ayrı yüklenir: iskelet, "veri yok", hata + Tekrar dene.

## 5. Kullanıcı işlemleri ve iş kuralları
- Kullanıcı kamp seçer; rapor salt okunurdur.
- İzinsiz bölüm "veri yok" diye değil, hiç gösterilmez.
- Sıfıra bölmede "–".
- Takımdan ayrılan dövüşçü kendi geçmiş kayıtlarını buradan görür (FR-35).

## 6. Backend iletişimi
Özetler `security_invoker = true` view'larından okunur: `v_training_summary` (kamp ve hafta başına satır), `v_sparring_summary` (kamp başına satır); SQL'leri `supabase/migrations/0004_views.sql` dosyasındadır (adım 2). Kilo ve günlük durum tablolardan doğrudan `select` ile alınır.

## 7. Kimlik ve yetki
`reports` izni tüm rollerde okuma; her bölüm ayrıca alttaki tablonun RLS kuralına tabidir.

## 8. Validasyon ve hata yönetimi
Veri girişi yoktur. Bir bölümün hatası diğerlerini etkilemez.

## 9. Diğer modüllerle ilişki
`fight-camp`, `weight-cut`, `training-sparring`, `injury`, `dashboard`.

## 10. Test senaryoları
- Uyum ve yük elle hesapla aynı.
- Branş antrenörü raporda kilo göremez.
- Başka takımın verisi view üzerinden gelmez.
- Verisi olmayan kampta hata değil boş durum görünür.

## 11. Kodlama ve mimari
Ortak kurallar: [00](../00-ai-working-rules.md), [03](../03-technical-architecture.md).
`ReportRepository`; `campReportProvider`; ekranlar `lib/screens/reports/`.
