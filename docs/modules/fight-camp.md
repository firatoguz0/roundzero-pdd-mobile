# Modül: Dövüşçü, Maç ve Dövüş Kampı

## 1. Amaç ve kapsam
Hazırlık sürecinin omurgası. (FR-12, 14, 15)
**Kapsam dışı:** organizasyon/etkinlik yönetimi, sözleşme ve ücret, aynı anda birden fazla aktif kamp.

## 2. Veri modelleri
| Model | Alanlar |
|---|---|
| `Fight` | id, teamId, fighterId, opponentId, weightClassId, eventName, fightDate, scheduledRounds, status, result?, method? |
| `FightCamp` | id, version, fightId, teamId, fighterId, startDate, endDate, startWeightKg, targetWeightKg, status, notes? |
| `WeightTarget` | id, campId, targetDate, targetKg |

## 3. Veritabanı tabloları
`fighter_profiles`, `fights`, `fight_camps`, `weight_targets`, `opponents`, `weight_classes`

## 4. Ekranlar
| Ekran | Davranış | Boş durum |
|---|---|---|
| S14 Dövüşçüler | Aktif dövüşçüler; arama, sıklet filtresi, bayrak rozeti | "Takımda dövüşçü yok" |
| S15 Dövüşçü detayı | Sportif bilgiler, aktif kamp, bayraklar | "Aktif kamp yok" + (yetkiliyse) Kamp aç |
| S16 Kamplar | Durum filtresi (planlı, aktif, bitti, iptal) | "Kamp yok" |
| S17 Kamp detayı | Maç bilgisi, gün sayacı; role göre sekmeler (Kilo, Antrenman, Sparring, Sağlık, Analiz) | Sekme bazında |
| S18 Kamp formu | Yalnız Baş Antrenör. Dövüşçü → rakip → maç → kamp → haftalık hedefler | – |

Tüm ekranlarda yükleniyor iskeleti ve hata + Tekrar dene vardır; listeler 20'şer yüklenir. İstisna S14: takım kadrosu küçük olduğu için dövüşçüler tek seferde okunur, ekranda 20'şer gösterilir; arama (ad, lakap) ve sıklet süzgeci uygulamada yapılır.

## 5. Kullanıcı işlemleri ve iş kuralları
- BR-04. Hedef kilo varsayılanı sıklet limiti.
- Maç, kamp ve hedefler tek işlemde oluşur.
- Sonuç girilince maç ve kamp `completed` olur, dövüşçünün rekoru güncellenir (tek işlemde).
- Silme yerine iptal.

## 6. Backend iletişimi
| İşlem | Çağrı |
|---|---|
| Kamp oluşturma | `rpc('create_camp', {p_team, p_fighter, p_opponent, p_weight_class, p_event, p_fight_date, p_rounds, p_start, p_end, p_start_kg, p_target_kg, p_targets})` |
| Sonuç girme | `rpc('complete_fight', {p_fight, p_result, p_method})` |
| Liste / detay | `from('fight_camps').select('*, fights(*, opponents(full_name)), weight_targets(*)').eq('team_id', t)` |
| Güncelleme | `rpc('update_camp', {p_camp, p_version, p_start, p_end, p_target_kg, p_notes, p_targets})` (0011) |
| İptal | `rpc('cancel_camp', {p_camp})`: maç ve kamp birlikte iptal (0011) |

`create_camp`, `complete_fight`, `update_camp` ve `cancel_camp` `security invoker` fonksiyonlardır (RLS geçerli kalır); SQL'leri adım 2'de yazılır.

## 7. Kimlik ve yetki
Baş Antrenör CRUD; Branş Antrenörü ve Fizyo okur; Dövüşçü yalnız kendi maç ve kampını okur.

## 8. Validasyon ve hata yönetimi
| Kural | Kod | Mesaj |
|---|---|---|
| Bitiş < başlangıç | 23514 | "Bitiş tarihi başlangıçtan önce olamaz" |
| Kilo 30–200 dışı | 23514 | "Kilo 30–200 arasında olmalı" |
| İkinci aktif kamp | 23505 | "Bu dövüşçünün aktif kampı var" |
| Eski sürüm | PT409 | "Kayıt değişti, yenile" (form metni korunur) |
| Yetkisiz | 42501 | "Bu işlem için yetkin yok" |

## 9. Diğer modüllerle ilişki
`weight-cut` (hedefler), `training-sparring`, `injury`, `opponent-analysis` (rakip ve analiz), `notification` (kamp açıldı), `reporting`.

## 10. Test senaryoları
- Branş antrenörü ve fizyo kamp açamaz/değiştiremez.
- İkinci aktif kamp reddedilir.
- Yarıda hata olursa maç kaydı da kalmaz.
- Başka takımın dövüşçüsüne kamp açılamaz.
- İki kişi aynı kampı düzenlerse ikincisi "Kayıt değişti" alır.

## 11. Kodlama ve mimari
Ortak kurallar: [00](../00-ai-working-rules.md), [03](../03-technical-architecture.md).
`FighterRepository`, `CampRepository`; `fightersProvider`, `campsProvider`, `campDetailProvider`; ekranlar `lib/screens/fighters/`, `lib/screens/camps/`.
