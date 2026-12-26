# Modül: Kilo ve Günlük Durum

## 1. Amaç ve kapsam
Kiloyu hedef eğriyle karşılaştırmak, uyku ve yorgunluğu izlemek. (FR-16…20)
**Kapsam dışı:** kilo verme yöntemi veya beslenme önerisi, akıllı tartı/saat bağlantısı.

## 2. Veri modelleri
| Model | Alanlar |
|---|---|
| `WeightLog` | id, teamId, fighterId, campId?, logDate, period (`morning`/`evening`/`weigh_in`), weightKg |
| `DailyCheckin` | id, teamId, fighterId, checkinDate, sleepH?, fatigue, waterL?, note? |
| `WeightTarget` | [fight-camp](fight-camp.md) modülünde |

## 3. Veritabanı tabloları
`weight_logs`, `daily_checkins`, `weight_targets`, `fight_camps`

## 4. Ekranlar
| Ekran | Davranış | Boş durum |
|---|---|---|
| S19 Kilo grafiği | `fl_chart`: sabah çizgisi + hedef çizgisi (akşam tartıları mavi noktalar), kesme dönemi ayrı renkte bölge, resmi tartı ayrı nokta; güncel kilo, fark, kalan gün, liste. Baş Antrenör listedeki tartıya dokunup yalnız kilosunu düzeltir | "Henüz tartı yok" + (dövüşçüde) Ekle |
| S20 Günlük giriş | Yalnız dövüşçü; ana sayfadaki "Günlük giriş" düğmesinden açılır. Yalnız bugün için: sabah/akşam (15.00'ten önce sabah ön seçili), kilo (aktif kampı varsa zorunlu, kampı yoksa isteğe bağlı; karar 21.12.2026 — boş bırakılırsa yalnız günlük durum kaydedilir); uyku, yorgunluk 1–5 (zorunlu), su, not. Bugün girilmiş değerler dolu gelir. Sayısal klavye, tek "Kaydet" | – |

Yükleniyor iskeleti; hata + Tekrar dene; kaydetme hatasında form korunur (NFR-08).

## 5. Kullanıcı işlemleri ve iş kuralları
- BR-05, 06, 07. Aynı gün aynı dönem ikinci giriş günceller.
- Gelecek tarihli giriş yapılamaz. Virgül ve nokta kabul edilir.
- Aktif kamp varsa `camp_id` atanır. Tarih cihazın yerel günüdür.
- "Günün hedefi": aktif kampta tartı gününe eşit veya sonraki ilk `weight_targets` satırı; hepsi geçmişse sonuncusu. Hedef yoksa uyarı yoktur. Bildirim tetikleyicisi bu tanımı kullanır, uygulamadaki uyarı hesabı da aynısını kullanır. Kesme açıksa son haftalık hedeften kesme başlangıcına kadar olan günlerin hedefi kesme kilosudur.
- Hızlı düşüş: son sabah tartısı, kendisi dahil son 7 günün en yüksek sabah tartısından %1,5'ten fazla düşükse.
- Son kesme dönemi (kesme başlangıcı ≤ tarih ≤ kamp bitişi) tartılarında iki uyarı da hesaplanmaz, bildirim gitmez (BR-12). Tartı gününden sonraki tartılarda da öyledir: tartıdan sonra kilo almak beklenir.
- Resmi tartı (`weigh_in`) uyarıya girmez; yalnız Baş Antrenör girer (BR-13), S17'den.
- Baş Antrenör yalnız var olan sabah/akşam tartısının kilosunu düzeltir; yeni tartı girmez, tarih ve dönem değişmez. Günlük durum (uyku, yorgunluk) dövüşçünün öz bildirimi olduğu için Baş Antrenöre düzeltme ekranı yoktur (yetkisi veritabanında kalır).
- Uyarı metni: "Kilon planın dışında. Antrenörün ve sağlık uzmanınla görüş." Baş Antrenör ve Fizyo ekranında: "Dövüşçünün kilosu planın dışında." Altında nedeni yazar.
- Ekran uyarısı yalnız aktif kampın son sabah tartısına bakar. Sınır değerinin kendisi (%2 üstü, %1,5 düşüş) uyarı sayılmaz.
- S19, S17'nin "Kilo" sekmesinde de aynı içerikle gösterilir. Kamp görünümü kampın tarih aralığındaki tartıları gösterir; güncel kilo son sabah tartısıdır.
- Giriş 30 saniyeden kısa sürmeli (NFR-07).

## 6. Backend iletişimi
| İşlem | Çağrı |
|---|---|
| Tartı kaydet | `from('weight_logs').upsert(..., onConflict: 'team_id,fighter_id,log_date,period')` |
| Günlük durum | `from('daily_checkins').upsert(..., onConflict: 'team_id,fighter_id,checkin_date')` |
| Grafik | `select().eq('team_id', t).eq('fighter_id', f).order('log_date')` |

## 7. Kimlik ve yetki
Dövüşçü yazar; Baş Antrenör okur/düzeltir; Fizyo salt okur; Branş Antrenörü erişemez.

## 8. Validasyon ve hata yönetimi
| Alan | Kural |
|---|---|
| Kilo | 30–200 |
| Yorgunluk | 1–5, zorunlu |
| Uyku / su | 0–24 saat / 0–15 litre |

`23514` → "Değer aralık dışında"; `42501` → "Bu işlem için yetkin yok"; ağ hatası → "Bağlantı yok" + Tekrar dene.

## 9. Diğer modüllerle ilişki
`fight-camp` (hedefler, kamp), `notification` (kilo uyarısı), `dashboard`, `reporting`.

## 10. Test senaryoları
- Aynı gün sabah ve akşam iki satır; ikinci sabah girişi günceller.
- Fizyo güncelleme yapamaz.
- Branş antrenörü 0 satır görür.
- Uyarı yalnız sabah tartılarından hesaplanır.
- Kesme dönemindeki hedef üstü sabah tartısı uyarı ve bildirim üretmez; kesmeden önceki gün üretir.
- Dövüşçü resmi tartı giremez.
- "74,6" ve "74.6" aynı değer olarak kaydedilir.

## 11. Kodlama ve mimari
Ortak kurallar: [00](../00-ai-working-rules.md), [03](../03-technical-architecture.md).
`WeightRepository`, `CheckinRepository`; `weightLogsProvider`, `checkinsProvider`; uyarı hesabı birim testli saf fonksiyon; ekranlar `lib/screens/weight/`.
