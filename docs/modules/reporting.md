# Modül: Raporlama

## 1. Amaç ve kapsam
Kamp performansını özetlemek (FR-32); kamp raporunu PDF olarak indirmek (FR-38, karar 22.12.2026: CSV'nin yerine).
**Kapsam dışı:** CSV ve Excel (.xlsx) dosyası, kamp dışındaki günlerin dökümü, yapay zekâ yorumu, takımlar arası karşılaştırma.

## 2. Veri modelleri
| Model | Alanlar |
|---|---|
| `TrainingSummary` | campId, completed, missed, weeklyLoad (hafta → yük) |
| `SparringSummary` | campId, roundCount, avgRating?, strikeDiff |
| `CampReportData` | PDF'in içeriği: camp, dövüşçü ve takım adı, tartılar, günlük durum, antrenmanlar ve özeti, sparringler ve özeti, ağrılar, sakatlıklar. Rolün görmediği bölüm `null` |

Kilo ve günlük durum serileri `weight-cut` modellerini kullanır.

## 3. Veritabanı tabloları (yalnız okuma)
`fight_camps`, `weight_targets`, `weight_logs`, `daily_checkins`, `training_sessions`, `sparring_sessions`, `sparring_rounds`, `injuries`; PDF için ayrıca `pain_reports`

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

### Kamp raporunu PDF olarak indirme (FR-38)
- **Yer:** S32'de kamp seçiliyken "PDF indir". Takımsız kullanıcı da S05 → "Geçmiş kayıtlarım"dan ulaşır.
- **Uyarı:** Önce onay penceresi: dosya sağlık verisi içerebilir (Branş Antrenöründe kişisel veri), kiminle paylaşıldığına dikkat edilmelidir.
- **Kapsam:** Seçili kampın tarih aralığı. Bölümler S32 ile aynı role göre: Branş Antrenöründe kilo, günlük durum ve sağlık; Fizyo'da sparring yoktur. Asıl sınır RLS'tedir.
- **1. sayfa:** dövüşçü, takım, maç, tarihler, oluşturma günü; özet kutuları; "Değerlendirme" cümleleri; kilo (gerçek ve hedef) ve haftalık yük grafikleri.
- **Sonraki sayfalar:** antrenman, sparring, kilo ve günlük durum, ağrı, sakatlık tabloları. İptal edilen antrenman yazılmaz. Kaydı olmayan tablo yazılmaz. Teşhis notu ve diğer serbest notlar dosyaya girmez.
- **Değerlendirme:** Cümleleri uygulama sayılara göre kurar (`reportSentences`), yapay zekâ kullanılmaz. Verisi olmayan konu yazılmaz; tıbbi yorum yapılmaz.
- **Hata:** Verilerden biri okunamazsa dosya üretilmez, hata gösterilir (eksik rapor inmesin).
- **Hatırlatma:** "Takımdan ayrıl" ve "Hesabı sil" onay pencerelerinde raporları önce PDF olarak indirme hatırlatması ve "Raporlar" düğmesi bulunur.
- **Kaydetme:** Dosya telefonda oluşur (`pdf` paketi, Roboto yazı tipi); uygulama dosyayı bir yere yüklemez. Android'de telefonun "nereye kaydedilsin" ekranı açılır, dosya kaydedilince PDF uygulamasında açılır; açan uygulama yoksa yalnız "PDF kaydedildi" yazar. Vazgeçilirse bir şey kaydedilmez, yazılamazsa hata gösterilir. iPhone'da paylaşım menüsü açılır ("Dosyalara Kaydet"). Göndermek isteyen açılan PDF'ten paylaşır.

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
- PDF: Branş Antrenörünün dosyasında kilo, günlük durum ve sağlık; Fizyo'nunkinde sparring yok; veri okunamazsa dosya oluşmaz; Türkçe harfler doğru.
- Değerlendirme cümleleri sayılarla uyuşur; verisi olmayan konu yazılmaz.

## 11. Kodlama ve mimari
Ortak kurallar: [00](../00-ai-working-rules.md), [03](../03-technical-architecture.md).
`ReportRepository`; `campReportProvider`; ekranlar `lib/screens/reports/`.
