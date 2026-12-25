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
| Baş Antrenör | Takım durumu halkası ve dikkat gerekenler, yaklaşan maçlar (kilo ilerleme çubuğu), bugünün programı (zaman çizgisi) | Kamp aç, davet kodu (altında Sağlık, Rakipler) |
| Branş Antrenörü | Takım durumu halkası ve bayraklar, bugünün programı (zaman çizgisi), son 3 sparring (vuruş çubukları), bitmeyen maç planları | Sparring ekle (kondisyon antrenöründe antrenman planla), bayraklar |
| Fizyoterapist | Takım durumu halkası (sparringe hazır / hafif temas / yasak), ağrı ve sakatlık haritası, aktif bayraklar, kilo uyarıları | Bayrak ekle, sakatlık ekle |
| Dövüşçü (kampı var) | Bayrak, maça kalan gün, kilo (son sabah kilosu, hedefe ilerleme çubuğu, kalan kg), bu haftanın antrenman şeridi ve bugünkü antrenman | Günlük giriş, ağrı bildir |
| Dövüşçü (kampı yok) | Bayrak, "Şu an kampın yok", son 7 gün (uyku, yorgunluk, ağrı bildirimi), bu haftanın antrenman şeridi ve bugünkü antrenman | Günlük giriş, ağrı bildir |

Her kart bağımsız yüklenir: iskelet, "kayıt yok" metni veya hata + Tekrar dene. Aşağı çekince yenilenir.

## 5. Kullanıcı işlemleri ve iş kuralları
- Karta dokununca ilgili ekran açılır.
- Kartlar yalnız aktif takımın verisini gösterir.
- Kilo kartı yalnız aktif kampı olan dövüşçüde vardır ve sade tutulur (karar 21.12.2026): son sabah kilosu, "N kg kaldı" ve kampın başlangıç kilosundan hedef kilosuna ilerleme çubuğu (üzerinde mevcut kiloyu gösteren işaret). İlerleme = (başlangıç kilosu − son sabah kilosu) / (başlangıç − hedef), 0–%100 arasına sıkıştırılır; hedefteyse "Hedefte". Çubuk yeşildir; BR-07 uyarısı varsa sarı olur ve altında "Planın dışında" yazar. Hedef eğrisi, fark ve uyarı ayrıntıları karta dokununca açılan Kilo sekmesindedir; ana sayfada günlük veya haftalık hedef yazılmaz.
- "Bu hafta" şeridi (pazartesi–pazar, iptal edilmeyen antrenmanlar): gün kutusu; kaçırılan varsa kırmızı, günü geçip işaretlenmeyen varsa soru işareti ve altında hatırlatma yazısı (BR-14), planlı varsa gri, hepsi tamamsa yeşil, antrenmansız gün kesikli, bugün çerçeveli. Sayaç: tamamlanan / iptal edilmeyen toplam.
- "Son 7 gün" kartı (bugün dahil): `daily_checkins` uyku (çubuk) ve yorgunluk (nokta), `pain_reports` olan günde ağrı simgesi; ağrı bildirimlerinin ayrıntısı yalnız Sağlığım'dadır.
- Aktif bayrak: `starts_on ≤ bugün` ve (`ends_on` boş veya `≥ bugün`).
- Son sparringler: en yeni 3 kayıt ve S24'e giden "Tümü" bağlantısı (karar 20.12.2026).
- Baş Antrenör ana sayfası (karar 22.12.2026; 21.12.2026'daki durum listesinin yerine), yukarıdan aşağıya:
  - Takım durumu halkası: Fizyo ile aynı; altında yalnız sorunu olan dövüşçüler: bugün geçerli bayrağı olanlar (seviye ve kalan gün; yeni ağrısı da varsa "yeni ağrı" eklenir), sonra yalnız yeni ağrısı olanlar (`status = 'new'`; bölge ve şiddet, birden çoksa en şiddetlisi). Kendi içinde ada göre, en çok 5 ve "Tümü (N) ›" S14. Dokununca S15. Sorun yoksa satır çıkmaz.
  - Yaklaşan maçlar: aktif kampı olan dövüşçüler, maç tarihine göre en yakın üstte; en çok 5 ve "Tümü (N) ›" S16. Satırda ad, rakip ve maç, kalan gün (14 gün ve altı sarı), son sabah kilosu, hedef ve ilerleme çubuğu (dövüşçü kilo kartıyla aynı hesap). BR-07 uyarısı varsa çubuk sarıdır ve nedeni yazar ("Hedefin üstünde", "7 günde N kg düşüş"), yoksa yeşildir. Son 8 günde sabah tartısı yoksa çubuk yerine bu yazar. Dokununca S15.
  - Bugünün programı: Branş Antrenörü ile aynı zaman çizgisi.
- Kilo uyarısı için takımın aktif kampları (hedeflerle) ve son 8 günün sabah tartıları dövüşçü başına değil tek sorguyla okunur.
- Fizyo ana sayfası (karar 22.12.2026), yukarıdan aşağıya:
  - Takım durumu halkası: her dövüşçü bugünkü en ağır bayrağına göre bir kez sayılır ("Sparring yasak", "Hafif temas"; bayrağı yoksa "Hazır"). "Hazır" yalnız sparring bayrağı olmadığını söyler; ağrısı olup bayrağı olmayan dövüşçü de hazır sayılır, ağrısı haritada görünür.
  - Ağrı ve sakatlık haritası: incelenmemiş ağrı bildirimleri (`status = 'new'`) ve iyileşmemiş sakatlıklar `injury_categories` bölgesine göre toplanır; işaretteki sayı kayıt sayısıdır. Bölgede yeni ağrı varsa kırmızı, yalnız sakatlık varsa sarı. Kayıtta sağ/sol bilgisi olmadığı için bölge başına tek işaret vardır; "Diğer" yalnız listede yazar. En çok 4 bölge ve bölge başına 3 kişi yazılır, fazlası "+N". Dokununca Sağlık (S26) açılır.
  - Aktif bayraklar: kalan günle; en çok 5 satır ve "Tümü (N) ›"; dokununca S28. Kayıt yoksa kart gizlenir.
  - Kilo uyarıları (BR-07): son 7 günün sabah tartılarının çizgisi ve düşüş; dokununca kampın Kilo ekranı. Uyarı yoksa kart gizlenir.
  - Yüksek yorgunluk kartı yoktur.
- Aktif bayrak listelerinde (Fizyo ve Branş) bir dövüşçü bir kez, en ağır bayrağıyla yazılır.
- Branş Antrenörü ana sayfası (karar 22.12.2026), yukarıdan aşağıya:
  - Takım durumu halkası: Fizyo ile aynı; altında bugün geçerli bayrağı olan dövüşçüler (ad, kalan gün, seviye; en çok 5 ve "Tümü (N) ›" S28). Bayrakta yalnız seviye ve herkese açık not vardır.
  - Bugünün programı: iptal edilmeyen antrenmanlar saate göre zaman çizgisi olarak; tamamlanan yeşil dolu, kaçırılan kırmızı dolu, planlı boş nokta. Dokununca S23.
  - Son sparringler: en yeni 3 kayıt (S24'ün ilk sayfası) ve her zaman "Tümü ›" (S24). Satırda dövüşçü, partner, yoğunluk, vuruş farkı (atılan − yenilen) ve iki yönlü çubuk: solda yenilen (kırmızı), sağda atılan (yeşil); üç kaydın en büyük vuruş sayısına göre ölçeklenir, sayılar çubuğun altında yazılır. Rauntsuz kayıtta çubuk yerine "Raunt girilmemiş." yazar. Dokununca S25.
  - Bitmeyen maç planları: taslak (yayınlanmamış) analizi olan, planlı ve tarihi geçmemiş maçlar, maç tarihine göre en yakın üstte; en çok 5. Satırda maça kalan gün (14 gün ve altı sarı), dövüşçü, rakip ve "N/M raunt yazıldı" (M = maçın planlanan raunt sayısı). Dokununca S31. Taslak yoksa kart gizlenir.
  - Kilo ve sakatlık ayrıntısı gösterilmez. Hızlı işlemler "Sparring ekle" ve "Bayraklar" (S28); branşı "Kondisyon" olanda "Sparring ekle" yerine "Antrenman planla" (S23) (karar 24.12.2026).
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
