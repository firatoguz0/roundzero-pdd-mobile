# Modül: Dövüşçü, Maç ve Dövüş Kampı

## 1. Amaç ve kapsam
Hazırlık sürecinin omurgası. (FR-12, 14, 15)
**Kapsam dışı:** organizasyon/etkinlik yönetimi, sözleşme ve ücret, aynı anda birden fazla aktif kamp.

## 2. Veri modelleri
| Model | Alanlar |
|---|---|
| `Fight` | id, teamId, fighterId, opponentId, weightClassId, eventName, fightDate, scheduledRounds, status, result?, method? |
| `FightCamp` | id, version, fightId, teamId, fighterId, startDate, endDate (resmi tartı günü), startWeightKg, targetWeightKg, cutStartDate?, cutStartKg?, status, notes?; detayda weighInKg? |
| `WeightTarget` | id, campId, targetDate, targetKg |

## 3. Veritabanı tabloları
`fighter_profiles`, `fights`, `fight_camps`, `weight_targets`, `opponents`, `weight_classes`

## 4. Ekranlar
| Ekran | Davranış | Boş durum |
|---|---|---|
| S14 Dövüşçüler | Aktif dövüşçüler; arama, sıklet filtresi, bayrak rozeti | "Takımda dövüşçü yok" |
| S15 Dövüşçü detayı | Sportif bilgiler, aktif kamp, bayraklar | "Aktif kamp yok" + (yetkiliyse) Kamp aç |
| S16 Kamplar | Durum filtresi (planlı, aktif, bitti, iptal); biten kampta durumun yanında sonuç ve yöntem | "Kamp yok" |
| S17 Kamp detayı | Maç bilgisi, gün sayacı; sonuç girildiyse etkinlik adının hemen altında sonuç ve yöntem; kilo görebilenlere kesme dönemi ve resmi tartı ("Tartıdan geçti" / "Kilo kaçırıldı: +x kg"). Baş Antrenör, tartı gününden itibaren "Resmi tartı gir" ile kaydeder veya düzeltir (kamp kapansa da). Role göre sekmeler (Kilo, Antrenman, Sparring, Sağlık, Analiz). Kilo, Antrenman, Sparring ve Sağlık yalnız kampın başlangıç–bitiş tarihlerine ait kayıtları gösterir (Sağlık: [injury](injury.md)); biten veya iptal edilen kampta sekmeler salt okunurdur (yeni kayıt düğmesi yok) | Sekme bazında |
| S18 Kamp formu | Yalnız Baş Antrenör. Dövüşçü → rakip → maç → kamp → "Son kesme yapılacak" anahtarı (kapalı başlar; açılınca kesmeye başlama kilosu ve kesme başlangıcı, varsayılan bitişten 3 gün önce) → haftalık hedefler | – |

Tüm ekranlarda yükleniyor iskeleti ve hata + Tekrar dene vardır; listeler 20'şer yüklenir. İstisna S14: takım kadrosu küçük olduğu için dövüşçüler tek seferde okunur, ekranda 20'şer gösterilir; arama (ad, lakap) ve sıklet süzgeci uygulamada yapılır.

## 5. Kullanıcı işlemleri ve iş kuralları
- BR-04. Hedef kilo varsayılanı sıklet limiti.
- Kamplar zamanda çakışmaz (karar 19.12.2026): kamp açılırken veya tarihleri değiştirilirken dövüşçünün iptal edilmemiş başka kampıyla çakışma reddedilir (`0015`, tetikleyici; eski veriye dokunmaz). Bir gün en fazla bir kampa ait olduğundan kampın içeriği tarih aralığıyla belirlenir; `camp_id` yalnız yardımcı bağdır.
- BR-12, BR-13. Kampın bitiş tarihi resmi tartı günüdür.
- Hedef önerisi yalnız aşağı iner: başlangıç kilosu hedefin altında veya eşitse tek hedef (bitişte hedef kilo) önerilir.
- Kesme açıksa öneri başlangıçtan kesme başlangıcına kadar kesme kilosuna kademeli iner; kesme başlangıcında kesme kilosu, bitişte hedef kilo hedeftir; aradaki günlerde hedef yoktur. Kesme kilosu başlangıç kilosuna eşitse ("yalnız kesme") kesmeye kadar hedef sabittir.
- Kaydederken kesme açıksa hedef listesi buna göre düzeltilir: kesme başlangıcındaki hedef kesme kilosu olur, kesme günlerindeki ara hedefler silinir.
- Maç, kamp ve hedefler tek işlemde oluşur.
- BR-18. "Sonuç gir" maç gününden itibaren çıkar; daha önce veritabanı da reddeder (`0027`).
- Sonuç girilince maç ve kamp `completed` olur, dövüşçünün rekoru güncellenir (tek işlemde).
- Silme yerine iptal.

## 6. Backend iletişimi
| İşlem | Çağrı |
|---|---|
| Kamp oluşturma | `rpc('create_camp', {p_team, p_fighter, p_opponent, p_weight_class, p_event, p_fight_date, p_rounds, p_start, p_end, p_start_kg, p_target_kg, p_targets, p_cut_start, p_cut_kg})` (kesme 0012) |
| Sonuç girme | `rpc('complete_fight', {p_fight, p_result, p_method})` |
| Liste / detay | `from('fight_camps').select('*, fights(*, opponents(full_name)), weight_targets(*)').eq('team_id', t)`; detayda ayrıca `weight_logs(weight_kg, period)` süzgeci `period = weigh_in` (RLS: kilo göremeyen boş alır) |
| Güncelleme | `rpc('update_camp', {p_camp, p_version, p_start, p_end, p_target_kg, p_notes, p_targets, p_cut_start, p_cut_kg})` (0011, kesme 0012) |
| Resmi tartı | `from('weight_logs').upsert({team_id, fighter_id, camp_id, log_date: bitiş, period: 'weigh_in', weight_kg}, onConflict: 'team_id,fighter_id,log_date,period')` |
| İptal | `rpc('cancel_camp', {p_camp})`: maç ve kamp birlikte iptal (0011) |

`create_camp`, `complete_fight`, `update_camp` ve `cancel_camp` `security invoker` fonksiyonlardır (RLS geçerli kalır); SQL'leri adım 2'de yazılır.

## 7. Kimlik ve yetki
Baş Antrenör CRUD; Branş Antrenörü ve Fizyo okur; Dövüşçü yalnız kendi maç ve kampını okur.

## 8. Validasyon ve hata yönetimi
| Kural | Kod | Mesaj |
|---|---|---|
| Bitiş < başlangıç | 23514 | "Bitiş tarihi başlangıçtan önce olamaz" |
| Kilo 30–200 dışı | 23514 | "Kilo 30–200 arasında olmalı" |
| Kesme kilosu hedef–başlangıç dışında, kesme tarihi kamp dışında | 23514 | Formda: "Kesme kilosu hedef ile başlangıç kilosu arasında olmalı", "Kesme başlangıcı kamp içinde ve tartı gününden önce olmalı" |
| İkinci aktif kamp | 23505 | "Bu dövüşçünün aktif kampı var" |
| Tarihleri çakışan kamp | 23P01 | "Bu tarihlerde dövüşçünün başka kampı var" |
| Eski sürüm | PT409 | "Kayıt değişti, yenile" (form metni korunur) |
| Yetkisiz | 42501 | "Bu işlem için yetkin yok" |

## 9. Diğer modüllerle ilişki
`weight-cut` (hedefler), `training-sparring`, `injury`, `opponent-analysis` (rakip ve analiz), `notification` (kamp açıldı), `reporting`.

## 10. Test senaryoları
- Branş antrenörü ve fizyo kamp açamaz/değiştiremez.
- İkinci aktif kamp reddedilir.
- Tarihleri dövüşçünün biten veya planlı kampıyla çakışan kamp açılamaz, tarihler çakışacak şekilde değiştirilemez; iptal edilen kampla çakışmaya izin verilir.
- Kamp detayındaki Antrenman ve Sparring yalnız kampın tarihleri arasındaki kayıtları gösterir.
- Yarıda hata olursa maç kaydı da kalmaz.
- Başka takımın dövüşçüsüne kamp açılamaz.
- İki kişi aynı kampı düzenlerse ikincisi "Kayıt değişti" alır.
- Kesme kilosu başlangıçtan büyükse veya kesme tarihi kamp dışındaysa reddedilir.
- Resmi tartıyı dövüşçü giremez/değiştiremez, branş antrenörü göremez; hedefin 0,1 kg üstü "kilo kaçırıldı" sayılır.

## 11. Kodlama ve mimari
Ortak kurallar: [00](../00-ai-working-rules.md), [03](../03-technical-architecture.md).
`FighterRepository`, `CampRepository`; `fightersProvider`, `campsProvider`, `campDetailProvider`; ekranlar `lib/screens/fighters/`, `lib/screens/camps/`.
