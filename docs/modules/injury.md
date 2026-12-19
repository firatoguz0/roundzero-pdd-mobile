# Modül: Ağrı, Sakatlık ve Kısıtlama

## 1. Amaç ve kapsam
Ağrının ekibe ulaşması, sakatlığın takibi, riskli antrenmanın önlenmesi. (FR-21…23)
**Kapsam dışı:** teşhis veya tedavi önerisi, tıbbi belge/fotoğraf yükleme.

## 2. Veri modelleri
| Model | Alanlar |
|---|---|
| `PainReport` | id, teamId, fighterId, categoryId, painLevel, note?, status (`new`/`reviewed`), createdAt |
| `Injury` | id, version, teamId, fighterId, categoryId, severity, status (`active`/`recovering`/`healed`), occurredOn, diagnosisNote? |
| `InjuryUpdate` | id, injuryId, authorId?, status, note, createdAt |
| `TrainingRestriction` | id, teamId, fighterId, injuryId?, level (`no_sparring`/`light_contact`), publicNote?, startsOn, endsOn? |
| `InjuryCategory` | id, name |

## 3. Veritabanı tabloları
`pain_reports`, `injuries`, `injury_updates`, `training_restrictions`, `injury_categories`

Üç ayrı kayıt vardır. RLS satır bazlı olduğu için Branş Antrenörüne bayrağı gösterip teşhisi gizlemenin güvenli yolu ayrı tablodur.

## 4. Ekranlar
| Ekran | Davranış | Boş durum |
|---|---|---|
| S21 Ağrı bildirimi | Bölge, ağrı 1–10, not; 3 dokunuşta gönderilir | – |
| S26 Sağlık | Yeni ağrı bildirimleri ("İncelendi" butonu) ve sakatlıklar | "Aktif sakatlık yok" |
| S27 Sakatlık detayı | Kayıt + güncelleme zaman çizelgesi; Fizyo durum seçip not ekler. Kaydın bölge, şiddet ve teşhis notunu sonradan değiştiren ekran yoktur (karar 18.12.2026) | "Henüz güncelleme yok" |
| S28 Bayraklar | Seviye, kısa açıklama (≤140, "tıbbi detay yazma" uyarısı), başlangıç, bitiş. Fizyo ve Baş Antrenör ekler ve son günü yazarak bitirir (o gün dahildir); Branş Antrenörü ve dövüşçü yalnız görür. Biten bayraklar ayrı listelenir. S26'dan, S27'deki "Bayrak koy" düğmesinden, Branş Antrenöründe ana sayfadan açılır; dövüşçü ana sayfasında bugün geçerli en ağır bayrak uyarı olarak görünür | "Aktif bayrak yok" |

**S17 "Sağlık" sekmesi** (Baş Antrenör, Fizyo, dövüşçü; yalnız görüntüleme): kampın dövüşçüsünün, süresi kamp tarihleriyle kesişen bayrakları, kamp tarihlerindeki sakatlıkları (açık kampta, öncesinden kalıp iyileşmemiş olanlar da) ve kamp tarihlerinde gönderilen ağrı bildirimleri. Sakatlığa dokununca S27 açılır. Ekleme ve "İncelendi" Sağlık ekranlarındadır.

Tüm ekranlarda yükleniyor iskeleti, hata + Tekrar dene; gönderirken buton kilitli.

## 5. Kullanıcı işlemleri ve iş kuralları
- BR-06, 08.
- Sakatlık güncellemesi, sakatlığın durumunu eşitler.
- Sakatlık silinmez. Bayrak `ends_on` girilerek kapatılır.
- Aynı dövüşçüde kesişen tarihlerde aynı seviyede ikinci bayrak açılamaz (`0016`); süre mevcut bayrağın bitişi değiştirilerek uzatılır. Farklı seviyeler birlikte olabilir.
- Uygulama teşhis veya tedavi önermez.

## 6. Backend iletişimi
| İşlem | Çağrı |
|---|---|
| Ağrı bildir | `from('pain_reports').insert(...)` |
| İncelendi | `update({status: 'reviewed'})` |
| Sakatlık | `from('injuries').insert`; durum `injury_updates` eklenince tetikleyiciyle değişir (`update` + `version` uygulamada kullanılmaz) |
| Güncelleme | `from('injury_updates').insert(...)` |
| Bayrak | `from('training_restrictions').insert` / `update` |

Tüm okumalar `eq('team_id', t)` ile süzülür (`injury_updates` sakatlık kimliğiyle; izin üst kayıttan gelir). S26 en yeni 50 ağrı bildirimini gösterir. Ağrı, teşhis ve güncelleme notları arayüzde en çok 500 karakterdir.

## 7. Kimlik ve yetki
| Kayıt | Yazar | Görür |
|---|---|---|
| Ağrı bildirimi | Dövüşçü | Baş Antrenör, Fizyo, kendisi |
| Sakatlık ve rehabilitasyon | **Yalnız Fizyo** (tıbbi kayıt) | Baş Antrenör (salt okunur), Fizyo, ilgili dövüşçü |
| Bayrak (tıbbi detay yok) | Fizyo, Baş Antrenör | Tüm ekip, ilgili dövüşçü |

## 8. Validasyon ve hata yönetimi
Ağrı 1–10, şiddet 1–5, bölge zorunlu, açıklama ≤140, güncelleme notu zorunlu, bitiş ≥ başlangıç.
`23514` → "Değer geçerli değil"; `23P01` → "Bu tarihlerde bu bayrak zaten var"; `PT409` → "Kayıt değişti, yenile"; `42501` → "Bu işlem için yetkin yok"; ağ hatasında form korunur.

## 9. Diğer modüllerle ilişki
`training-sparring` (bayrak sparring'i engeller), `notification`, `dashboard`, `reporting`.

## 10. Test senaryoları
- Branş antrenörü `injuries` ve `pain_reports` için 0 satır, bayrak için 1 satır görür.
- "İyileşti" güncellemesi durumu değiştirir.
- Dövüşçü sakatlık kaydı açamaz.
- Biten kampın "Sağlık" sekmesi sonraki dönemin bayrak, sakatlık ve ağrı kayıtlarını göstermez.
- Baş Antrenör sakatlığı okur ama kayıt açamaz, güncelleyemez, rehabilitasyon notu yazamaz; bayrak koyabilir (SEC-30).
- Bayrak bitince sparring yeniden açılabilir.
- Dövüşçü ana sayfasında bugün geçerli en ağır bayrak görünür; bitmiş veya başlamamış bayrak görünmez.
- Branş Antrenörü ve dövüşçü bayrak ekleyemez, bitiremez.
- Dövüşçü başka dövüşçünün ağrı bildirimini göremez.

## 11. Kodlama ve mimari
Ortak kurallar: [00](../00-ai-working-rules.md), [03](../03-technical-architecture.md).
`HealthRepository`; `painReportsProvider`, `injuriesProvider`, `restrictionsProvider`; ekranlar `lib/screens/health/`.
