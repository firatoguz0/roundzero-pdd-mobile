# Modül: Rakip ve Raunt Analizi

## 1. Amaç ve kapsam
Raunt bazlı maç planını dövüşçüye iletmek. (FR-13, 28, 29)
**Kapsam dışı:** video yükleme, otomatik (yapay zekâ) analiz, dış veri kaynağından rakip çekme.

## 2. Veri modelleri
| Model | Alanlar |
|---|---|
| `Opponent` | id, version, teamId, fullName, weightClassId?, stance?, reachCm?, record?, notes? |
| `OpponentAnalysis` | id, version, fightId, authorId?, summary, gamePlan?, isPublished, updatedAt |
| `RoundAnalysis` | id, version, analysisId, roundNo, tendencies?, strengths?, weaknesses?, plan? |

## 3. Veritabanı tabloları
`opponents`, `opponent_analyses`, `round_analyses`, `fights`

## 4. Ekranlar
| Ekran | Davranış | Boş durum |
|---|---|---|
| S29 Rakipler | Arama, sıklet ve duruş filtresi, 20'şer yükleme. Baş Antrenör ana sayfadaki düğmeden girer | "Rakip eklenmemiş" + Ekle |
| S30 Rakip detayı / form | Ad, sıklet, duruş, reach, rekor, notlar; silme onaylı | – |
| S31 Raunt analizi | Özet, maç planı, raunt sekmeleri (`scheduled_rounds` kadar), "Kaydet", "Yayınla" | "Henüz analiz yok" |

Yükleniyor iskeleti; hata + Tekrar dene; hata olursa yazılan metin korunur.

## 5. Kullanıcı işlemleri ve iş kuralları
- BR-11. Maç başına tek analiz; ekipçe düzenlenir.
- Güncellemede `version` gönderilir; `updated_at` kaydederken uygulama yazar.
- Taslak dövüşçüye görünmez.
- Maçı olan rakip silinemez.
- S31 kamp detayındaki (S17) "Analiz" sekmesinden açılır; raunt sayısı kampın maçından gelir.
- "Kaydet" yalnız değiştirilen bölümleri gönderir (özet + maç planı bir kayıt, her raunt ayrı kayıt ve ayrı `version`). Boş yeni raunt kaydedilmez.
- "Yayınla" onay ister, önce değişiklikleri kaydeder, en son yayınlar. Baş Antrenör de Branş Antrenörü de yayınlayabilir. Yayını geri alma yoktur; yayından sonraki kayıtları dövüşçü hemen görür (karar 20.12.2026).
- Biten veya iptal edilen kampta analiz salt okunurdur (ekran kuralı, veritabanında ayrıca engel yok; karar 20.12.2026). Düzenleme yetkisi olana sebebi yazılır: "Kamp bitti, analiz değiştirilemez." veya "Kamp iptal edildi, analiz değiştirilemez."
- Eski sürüm hatasında yazılan metin korunur; "Yenile" onay alıp son hali getirir.

## 6. Backend iletişimi
| İşlem | Çağrı |
|---|---|
| Rakip liste / kayıt | `from('opponents').select().eq('team_id', t).ilike('full_name', q)`; `insert` / `update` + `version` |
| Analiz | `from('opponent_analyses').select('*, round_analyses(*)').eq('fight_id', f)` |
| Kaydet / yayınla | `insert` / `update` + `version` (`is_published: true`) |
| Raunt | `from('round_analyses').insert` / `update` + `version` |

## 7. Kimlik ve yetki
Baş Antrenör CRUD; Branş Antrenörü CRU (yayınlayabilir); Dövüşçü yalnız kendi maçının rakibini ve yayınlanmış analizi okur; Fizyo erişemez.

## 8. Validasyon ve hata yönetimi
| Kural | Kod | Mesaj |
|---|---|---|
| Rakip adı ve analiz özeti zorunlu | – | Alan altında uyarı |
| Reach 120–250, raunt 1–5 | 23514 | "Değer aralık dışında" |
| Maça ikinci analiz | 23505 | "Bu maçın analizi var" |
| Maçı olan rakibi silme | 23503 | "Maçı olan rakip silinemez" |
| Eski sürüm | PT409 | "Kayıt değişti, yenile" |

## 9. Diğer modüllerle ilişki
`fight-camp` (maç ve rakip), `notification` (analiz yayınlandı), `dashboard` (taslak analizler).

## 10. Test senaryoları
- Taslak analiz ve rauntları dövüşçü için 0 satır döner.
- Yayın sonrası görünür, bildirim gelir.
- Maçı olan rakip silinemez.
- İki antrenör aynı anda kaydederse ikincisi "Kayıt değişti" alır.

## 11. Kodlama ve mimari
Ortak kurallar: [00](../00-ai-working-rules.md), [03](../03-technical-architecture.md).
`OpponentRepository`, `AnalysisRepository`; `opponentsProvider`, `analysisProvider`; ekranlar `lib/screens/opponents/`.
