# Modül: Antrenman ve Sparring

## 1. Amaç ve kapsam
Antrenman yükü ve sparring performansı. (FR-24…27)
**Kapsam dışı:** video analizi, giyilebilir cihaz verisi, tekrar eden antrenman şablonları.

## 2. Veri modelleri
| Model | Alanlar |
|---|---|
| `TrainingSession` | id, version, teamId, fighterId, campId?, type, title, scheduledAt, durationMin, status, rpe?, coachNote?, fighterNote? |
| `SparringSession` | id, version, teamId, fighterId, campId?, trainingSessionId?, sessionDate, partnerName, intensity, note? |
| `SparringRound` | id, version, sparringId, roundNo, strikesLanded, strikesAbsorbed, takedownsLanded, takedownsConceded, subAttempts, rating?, note? |

Türler: `striking`, `wrestling`, `bjj`, `sparring`, `conditioning`, `strength`, `recovery`. `sparring` yalnız eski kayıtlardadır, yeni antrenmanda seçilemez (`0024`). Yoğunluk: `light`, `medium`, `hard`.

## 3. Veritabanı tabloları
`training_sessions`, `sparring_sessions`, `sparring_rounds`, `training_restrictions` (okuma)

## 4. Ekranlar
| Ekran | Davranış | Boş durum |
|---|---|---|
| S22 Takvim | Haftalık görünüm, tür ve durum ikonu; haftanın uyumu ve yükü. `?fighter=` ile tek dövüşçü. Kamp detayının "Antrenman" sekmesinde de aynı görünüm (o dövüşçü, yalnız kampın tarihleri; hafta gezinme kamp dışına çıkmaz, biten kamp son haftasından açılır) | "Bu hafta antrenman yok" |
| S23 Detay / form | Yetkili plan yapar (`/training/new?fighter=`); dövüşçü tamamlandı/kaçırıldı, RPE, not girer; antrenman bitmediyse form yerine ne zaman değerlendirebileceği yazar. İşaretlenmiş antrenman antrenöre salt okunur | – |
| S24 Sparring listesi | Partner araması, tarih aralığı ve yoğunluk filtresi, 20'şer yükleme. `?fighter=` ile tek dövüşçü; kamp detayının "Sparring" sekmesinde de aynı görünüm (yalnız kampın tarihleri, tarih süzgeci kamp aralığıyla sınırlı). Yeni kayıt `/sparring/new?fighter=` (yalnız B, A) | "Sparring kaydı yok" |
| S25 Rauntlar | Kayıt bilgisi, vuruş farkı, raunt kartları, +/- sayaçlar; B ve A düzenler ve siler (onaylı); dövüşçüde salt okunur | "Raunt ekle" |

Tüm ekranlarda yükleniyor iskeleti ve hata + Tekrar dene.

## 5. Kullanıcı işlemleri ve iş kuralları
- BR-06, 08, 10, 14, 15, 16.
- **Kilit (BR-16, karar 25.12.2026):** işaretlenen antrenman geçmiş kaydıdır; antrenör plan formunu ve iptali görmez, veritabanı da engeller (`guard_training_locked`, `0021`). İşareti silip yeniden planlamak yerine kilit seçildi: silinseydi RPE, haftalık yük ve rapor geriye dönük değişirdi.
- **Planlama günü (BR-15, karar 25.12.2026):** yeni plan bugün veya ileri bir güne yapılır; var olan plan geçmiş güne taşınamaz. S23 formunda geçmiş günler seçilemez (eski antrenman düzenlenirken kendi günü seçili kalabilir); veritabanı da engeller (`guard_training_day`, `0020`). Planda olmayan antrenmanı sonradan eklemek kapsam dışıdır.
- **İşaretleme zamanı (BR-14, karar 25.12.2026):** bitmemiş antrenman (başlangıç + süre) işaretlenemez, çünkü RPE antrenmandan sonra verilir (veritabanı da engeller: `guard_training_update`, `0019`, `0021`). Aynı gün zorunluluğu yoktur: unutulan antrenman sonradan işaretlenir, yoksa haftalık yük eksik kalırdı. Günü geçip `planned` kalan kayıt "İşaretlenmedi" görünür (S22, S23, PDF); veritabanında ayrı durum değildir, tarihten hesaplanır. Tek dövüşçünün haftalık özetinde uyumun altında sayısı yazar, çünkü uyuma girmez.
- Fizyo antrenman planlamaz; takvimi ve ayrıntıyı yalnız okur (karar 24.12.2026). Yüke bayrakla müdahale eder.
- Dövüşçü "Tamamlandı" kaydedince haftanın sayısını gösteren "Eline sağlık!" kartı açılır (`05` "Logo").
- Dövüşçü yalnız `status`, `rpe`, `fighter_note` alanlarını değiştirir; iptal edemez. RPE yalnız "tamamlandı"da girilir.
- Antrenman silinmez, "iptal" edilir (planlayan rol). İptal edilen kayıt uygulamada salt okunurdur (dövüşçü için veritabanı da engeller: `guard_training_update`).
- Plan eklenirken dövüşçünün aktif kampı varsa ve antrenman günü kamp tarihleri içindeyse `camp_id` o kamp olur (karar 17.12.2026).
- Baş Antrenör takvime S15'teki "Antrenmanlar" düğmesinden veya kamp detayından girer (alt menüsünde Antrenman yok).
- Branş Antrenörü kendi branşının antrenmanını planlar, düzenler, iptal eder (karar 17.12.2026): Striking → Vuruş; Güreş veya BJJ → Güreş, BJJ; branş seçilmemişse Vuruş, Güreş, BJJ. Diğer türleri yalnız okur; Kondisyon, Kuvvet ve Toparlanmayı yalnız Baş Antrenör planlar (karar 25.12.2026). Branş, S11'de Baş Antrenör tarafından seçilir (`team_members.discipline`).
- Sparring formunda aktif bayrak üstte gösterilir: "Sparring Yasak" yeni kaydı ve yasaklı güne taşımayı engeller (yasaktan önceki kayıt düzenlenir), "Hafif Temas" `light` önerir ve uyarır.
- Sparring antrenman türü değildir: Baş ve Branş Antrenörü yalnız "Sparring ekle" ile oluşturur, antrenman planında çıkmaz (karar 25.12.2026).
- Sparring ileri tarihli oluşturulabilir; rauntları sparring günü girilir (BR-17). O güne kadar S25'te "Raunt ekle" yerine bunu söyleyen yazı durur, kayıt düzenlenir ve silinir.
- Sparring eklenirken dövüşçünün aktif kampı varsa ve gün kamp tarihleri içindeyse `camp_id` o kamp olur.
- Kamp detayı kayıtları `camp_id` ile değil kampın tarih aralığıyla süzer (karar 19.12.2026): kamp açılmadan önce planlanan kayıtlarda `camp_id` boştur. Biten veya iptal edilen kampın sekmelerinde yeni kayıt düğmesi yoktur.
- Antrenörler S15'teki "Sparring" düğmesinden veya kamp detayından girer (Baş Antrenörün alt menüsünde Sparring yok).
- Uyum = tamamlanan / (tamamlanan + kaçırılan). Haftalık yük = Σ(RPE × süre). Sparring farkı = vurulan − yenilen.

## 6. Backend iletişimi
| İşlem | Çağrı |
|---|---|
| Takvim | `from('training_sessions').select().eq('team_id', t).gte/lt('scheduled_at', hafta)` |
| Plan ekle / güncelle | `insert` / `update` + `version` |
| Sparring listesi | `from('sparring_sessions').select('*, sparring_rounds(*)').eq('team_id', t).ilike('partner_name', q).range(...)` |
| Raunt kaydet | `from('sparring_rounds').insert` / `update` + `version` |

## 7. Kimlik ve yetki
| Kayıt | B | A | F | D |
|---|---|---|---|---|
| Antrenman | CRUD | okur; kendi branşında ekler ve değiştirir | okur | durum, RPE, not |
| Sparring | CRUD | CRUD | – | okur |

Veritabanı: `ts_coach_*` politikaları (`coach_can_plan`), `guard_training_update`, `guard_training_day`, `guard_training_locked`, `guard_sparring`, `guard_round_day`, `guard_sparring_move` tetikleyicileri.

## 8. Validasyon ve hata yönetimi
| Kural | Kod | Mesaj |
|---|---|---|
| Süre 10–300 dk, RPE 1–10, raunt 1–20, puan 1–10 | 23514 | "Değer aralık dışında" |
| Aynı raunt numarası | 23505 | "Bu raunt zaten var" |
| Sparring yasağı | 23514 | "Dövüşçüde sparring yasağı var" |
| Günü gelmeden raunt ekleme veya değiştirme | PT422 | "Rauntlar sparring günü girilir" |
| Raundu girilmiş sparringi ileri tarihe taşıma | PT423 | "Raundu girilmiş sparring ileri tarihe taşınamaz" |
| Geçmiş güne planlama veya taşıma | PT400 | "Geçmiş bir güne antrenman planlanamaz" |
| Bitmemiş antrenmanı işaretleme | PT422 | "Antrenman bitmeden işaretlenemez" |
| İşaretlenmiş antrenmanı değiştirme, iptal, silme | PT423 | "İşaretlenen antrenman değiştirilemez" |
| Eski sürüm | PT409 | "Kayıt değişti, yenile" |
| Yetkisiz alan | 42501 | "Bu işlem için yetkin yok" |

## 9. Diğer modüllerle ilişki
`injury` (bayraklar), `fight-camp` (kamp), `notification` (antrenman eklendi), `dashboard`, `reporting`.

## 10. Test senaryoları
- Dövüşçü sparring ekleyemez.
- Dövüşçü antrenman saatini değiştiremez (`42501`).
- Fizyo antrenman oluşturamaz, değiştiremez.
- Baş Antrenör kuvvet antrenmanı oluşturur, Branş Antrenörü oluşturamaz.
- Güreş antrenörü vuruş antrenmanı oluşturamaz.
- Yasaklı dövüşçüye sparring kaydı reddedilir.
- Günü gelmeden raunt girilemez; raundu girilmiş sparring ileri tarihe taşınamaz (SEC-39).
- Dövüşçü bitmemiş antrenmanı işaretleyemez; biteni ve eskiyi işaretler (SEC-36).
- Antrenör işaretlenmiş antrenmanı değiştiremez, iptal edemez, silemez; dövüşçü kendi işaretini düzeltir (SEC-38).
- Geçmiş güne antrenman planlanamaz ve taşınamaz; geçmiş antrenmanın başlığı düzeltilir (SEC-37).
- Haftalık yük elle hesapla aynı çıkar.

## 11. Kodlama ve mimari
Ortak kurallar: [00](../00-ai-working-rules.md), [03](../03-technical-architecture.md).
`TrainingRepository`, `SparringRepository`; `trainingWeekProvider`, `sparringListProvider`; hesaplar birim testli saf fonksiyonlar; ekranlar `lib/screens/training/`, `lib/screens/sparring/`.
