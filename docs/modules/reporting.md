# Modül: Raporlama

## 1. Amaç ve kapsam
Kamp performansını özetlemek (FR-32); kişinin görebildiği verileri CSV olarak indirmesi (FR-38, karar 16.12.2026, ayrıntı 20.12.2026).
**Kapsam dışı:** PDF ve Excel (.xlsx) dosyası (yeni paket gerektirir), ZIP arşivi, takımlar arası karşılaştırma.

## 2. Veri modelleri
| Model | Alanlar |
|---|---|
| `TrainingSummary` | campId, completed, missed, weeklyLoad (hafta → yük) |
| `SparringSummary` | campId, roundCount, avgRating?, strikeDiff |
| `CampReport` | camp, weightSeries, checkinSeries, training, sparring, injuryCount |

Kilo ve günlük durum serileri `weight-cut` modellerini kullanır.

## 3. Veritabanı tabloları (yalnız okuma)
`fight_camps`, `weight_targets`, `weight_logs`, `daily_checkins`, `training_sessions`, `sparring_sessions`, `sparring_rounds`, `injuries`; CSV için ayrıca `pain_reports`, `training_restrictions`

## 4. Ekranlar (S32)
**Giriş (karar 22.12.2026):** dört rolün ana sayfasında üst çubuktaki rapor simgesi ve dövüşçü detayında (S15) "Raporlar" düğmesi (`/reports?fighter=`). Takım rolleri dövüşçü ve kamp seçer; dövüşçü yalnız kendi kamplarını seçer. Ön seçim: aktif kamp, yoksa en yeni kamp. Seçilen kampın adı, tarihleri ve varsa maç sonucu üstte yazar.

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
- Takımdan ayrılan dövüşçü kendi geçmiş kayıtlarını buradan görür (FR-35). Takımsız kullanıcı S32'ye S05'teki "Geçmiş kayıtlarım" bağlantısından girer (ekran başlığı da budur).
- Dövüşçünün kamp seçiminde **bütün takımlardaki** kendi kampları listelenir; şu anki takımına ait olmayan kampta takım adı yazar. Yeni bir takıma katılan dövüşçü de eski kamplarını görür. Takım rolleri yalnız aktif takımın kamplarını görür.
- Takımsız yönlendirme yalnız S05, S32 ve S08'i açar.

### Verileri CSV olarak indirme (FR-38)
- **Yer:** S08 Ayarlar'da "Verilerimi indir". Her zaman açıktır; takımsız kullanıcı da S05 → Ayarlar'dan ulaşır.
- **Hatırlatma:** "Takımdan ayrıl" ve "Hesabı sil" onay pencerelerinde "Önce verilerini indirmek ister misin?" ve indirme düğmesi bulunur.
- **Uyarı:** İndirmeden önce onay penceresi: dosyalar sağlık verisi içerebilir, paylaşılan yere dikkat edilmelidir.
- **Kapsam:** Kişi yalnız görebildiğini indirir (sınırı RLS koyar). Antrenör ve Fizyo: aktif takımda okuyabildikleri. Dövüşçü: kendi kayıtlarının tamamı (ayrıldığı takımlar dahil). Rolün okuyamadığı veri türünün dosyası üretilmez; boş tablo için de dosya üretilmez.
- **Biçim:** Her veri türü ayrı dosya: `kilo.csv` (`weight_logs`), `gunluk_durum.csv` (`daily_checkins`), `antrenman.csv` (`training_sessions`), `sparring.csv` (`sparring_sessions` + `sparring_rounds`, raunt başına satır), `agri.csv` (`pain_reports`), `sakatlik.csv` (`injuries`), `bayrak.csv` (`training_restrictions`). Ayırıcı noktalı virgül, UTF-8 BOM (Türkçe Excel doğru açsın), ilk satır Türkçe sütun adları. İç kimlikler (uuid) yazılmaz; dövüşçü adı yazılır.
- **Gönderme:** Dosyalar telefonun paylaşım menüsüyle (`share_plus`, projede var) birlikte gönderilir; uygulama dosyayı kendisi bir yere yüklemez.

## 6. Backend iletişimi
Raporun bütün bölümleri kampın **tarih aralığına** göre sayılır (başlangıç ve bitiş dahil), `camp_id` kullanılmaz: kamp açılmadan önce girilen kayıtlarda boştur (`0017`). Kilo, günlük durum ve sakatlık tablolardan okunup aralığa göre süzülür; sakatlıkta `occurred_on` esas alınır.

Özetler `security_invoker = true` view'larından okunur: `v_training_summary` (kamp ve hafta başına satır), `v_sparring_summary` (kamp başına satır); SQL'leri `supabase/migrations/0004_views.sql` (adım 2) ve tarih aralığı için `0017_report_views_by_date.sql` dosyalarındadır. Kilo ve günlük durum tablolardan doğrudan `select` ile alınır.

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
- CSV: Branş Antrenörünün indirdiği dosyalarda kilo ve sağlık yok; dövüşçünün dosyalarında başka dövüşçü yok; Türkçe harfler Excel'de bozulmaz.

## 11. Kodlama ve mimari
Ortak kurallar: [00](../00-ai-working-rules.md), [03](../03-technical-architecture.md).
`ReportRepository`; `campReportProvider`; ekranlar `lib/screens/reports/`.
