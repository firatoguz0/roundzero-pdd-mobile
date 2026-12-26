# 02 — Gereksinimler

**P1** zorunlu, **P2** önemli, **P3** zaman kalırsa. Rol sınırları [06](06-authentication-authorization.md)'dadır.

## Hesap ve takım
| ID | Gereksinim | Öncelik |
|---|---|---|
| FR-01 | E-posta/şifre ile kayıt, sağlık verisi açık rızası | P1 |
| FR-02 | Giriş, çıkış, kalıcı oturum | P1 |
| FR-03 | Şifre sıfırlama; oturum açıkken Ayarlar'dan şifre değiştirme (karar 25.12.2026) | P2 |
| FR-04 | Profil; dövüşçü için sportif bilgiler | P1 |
| FR-05 | Takım kurma (kuran Baş Antrenör olur) | P1 |
| FR-06 | Role özel, süreli davet kodu üretme, kopyalama, telefonun paylaşım menüsüyle paylaşma ve iptal | P1 |
| FR-07 | Davet koduyla takıma katılma | P1 |
| FR-08 | Üye listesi, ekip rolü/branşı değiştirme, üye çıkarma | P1 |
| FR-10 | Takımdan ayrılma ve hesabı silme | P2 |
| FR-34 | Birden fazla takıma üyelik, takım ekleme ve aktif takımı değiştirme | P1 |
| FR-35 | Dövüşçünün ayrıldığı takımdaki kendi geçmişini okuması | P2 |

## Maç ve kamp
| ID | Gereksinim | Öncelik |
|---|---|---|
| FR-12 | Takım dövüşçülerini listeleme, arama, detay | P1 |
| FR-13 | Rakip ekleme/düzenleme, arama | P1 |
| FR-14 | Maç ve dövüş kampı oluşturma, güncelleme, iptal | P1 |
| FR-15 | Sonuç girme, kamp kapatma | P2 |

## Kilo ve günlük durum
| ID | Gereksinim | Öncelik |
|---|---|---|
| FR-16 | Tarihli kilo hedefleri | P1 |
| FR-17 | Sabah ve akşam tartısı | P1 |
| FR-18 | Günlük uyku, yorgunluk, su | P1 |
| FR-19 | Gerçek/hedef grafiği, kalan kilo ve gün | P1 |
| FR-20 | Sapma ve hızlı düşüş uyarısı | P2 |
| FR-36 | İsteğe bağlı son kesme dönemi: kesmeye başlama kilosu ve tarihi (varsayılan tartıdan 3 gün önce) | P2 |
| FR-37 | Resmi tartı kaydı; "tartıdan geçti / kilo kaçırıldı" gösterimi | P2 |

## Sağlık
| ID | Gereksinim | Öncelik |
|---|---|---|
| FR-21 | Dövüşçü ağrı bildirimi | P1 |
| FR-22 | Sakatlık kaydı ve rehabilitasyon takibi | P1 |
| FR-23 | "Sparring Yasak / Hafif Temas" bayrağı; dövüşçü ekranlarında görünür | P1 |

## Antrenman, sparring, analiz
| ID | Gereksinim | Öncelik |
|---|---|---|
| FR-24 | Antrenman planlama (BR-15, BR-16) | P1 |
| FR-25 | Tamamlandı/kaçırıldı ve RPE (BR-14) | P1 |
| FR-26 | Sparring ve raunt istatistiği girişi (antrenörler) | P1 |
| FR-27 | Sparring arama/filtre | P2 |
| FR-28 | Maç planı ve raunt bazlı rakip analizi | P1 |
| FR-29 | Dövüşçü yalnız yayınlanmış analizi okur | P1 |

## Ortak
| ID | Gereksinim | Öncelik |
|---|---|---|
| FR-30 | Bildirim listesi ve sayaç | P1 |
| FR-31 | Role göre ana sayfa | P1 |
| FR-32 | Kamp raporu | P2 |
| FR-38 | Kamp raporunu PDF olarak telefona indirme; takımdan ayrılırken ve hesap silerken hatırlatma | P2 |
| FR-33 | Tema ve ayarlar | P3 |

## İş kuralları
| ID | Kural |
|---|---|
| BR-01 | Takım başına tek rol; kullanıcı birden fazla takımda olabilir, dövüşçü üyeliği yalnız birinde, Baş Antrenörlük de yalnız birinde |
| BR-02 | Takımda en az bir Baş Antrenör kalır |
| BR-03 | Davet kodu süre, kullanım sayısı ve iptal durumuna tabi. Takımdan ayrılan veya çıkarılan kişi, ayrılmadan önce üretilmiş kodla geri dönemez (karar 26.12.2026) |
| BR-04 | Dövüşçü başına tek aktif dövüş kampı; bitiş ≥ başlangıç. Dövüşçünün iptal edilmemiş kamplarının tarihleri çakışamaz (uçlar dahil); kampın içeriği (antrenman, sparring, kilo) tarih aralığından gelir |
| BR-05 | Günde en çok bir sabah, bir akşam tartısı; ikinci giriş günceller |
| BR-06 | Kilo 30–200, RPE 1–10, yorgunluk 1–5, ağrı 1–10, şiddet 1–5 |
| BR-07 | Kilo uyarısı: sabah tartısı günün hedefinin %2 üstünde **veya** sabah tartıları arasında 7 günde %1,5'ten fazla düşüş. Uygulama sabitidir, tıbbi ölçüt değildir. Son kesme dönemindeki (BR-12) ve tartı gününden sonraki tartılarda uyarı ve bildirim yoktur (karar 26.12.2026) |
| BR-08 | Aktif "Sparring Yasak" bayrağında sparring kaydı açılamaz, var olan kayıt yasaklı güne taşınamaz. Yasaktan önce girilmiş kayıt, tarihi değişmedikçe düzenlenir (karar 26.12.2026) |
| BR-09 | Takımdan çıkan üye takım verisine erişemez; dövüşçü yalnız kendi geçmiş kayıtlarını okur |
| BR-10 | Raunt numarası sparring içinde benzersiz |
| BR-11 | Eski sürüme dayanan güncelleme reddedilir; kullanıcıya "kayıt değişti, yenile" gösterilir |
| BR-12 | Kampın bitiş tarihi resmi tartı günüdür. Son kesme isteğe bağlıdır; kesme başlangıcı kamp başlangıcıyla bitiş arasında (bitiş hariç), kesmeye başlama kilosu hedef kilo ile başlangıç kilosu arasındadır. Kesme başlangıcından tartı gününe kadar BR-07 uygulanmaz. Uygulama kesme yöntemi önermez |
| BR-13 | Resmi tartıyı yalnız Baş Antrenör girer ve düzeltir. Kampın hedef kilosunun üstündeki her değer "kilo kaçırıldı" sayılır (tolerans yok) |
| BR-14 | Dövüşçü antrenmanı bitmeden (başlangıç + süre) "tamamlandı" veya "kaçırıldı" yapamaz; bittikten sonra süre sınırı olmadan işaretler. Günü geçip işaretlenmeyen antrenman "İşaretlenmedi" görünür, kendiliğinden "kaçırıldı" olmaz ve uyuma girmez (karar 25.12.2026) |
| BR-15 | Antrenman geçmiş bir güne planlanamaz, var olan plan geçmiş bir güne taşınamaz; bugün serbesttir. Geçmiş ve işaretlenmemiş antrenmanın başlığı, notu veya saati, günü değişmeden düzeltilebilir; antrenman bugüne veya ileriye ertelenebilir. Planda olmayan antrenman sonradan eklenemez (karar 25.12.2026). Gün, Türkiye saatine göredir |
| BR-16 | "Tamamlandı" veya "kaçırıldı" işaretlenmiş antrenman antrenöre kilitlidir: değiştirilemez, ertelenemez, iptal edilemez, silinemez. Dövüşçü kendi işaretini, RPE'sini ve notunu düzeltebilir. Tekrarı için yeni antrenman planlanır (karar 25.12.2026) |
| BR-17 | Raunt, sparring günü gelmeden eklenemez ve değiştirilemez; o gün ve sonrası serbesttir. Raundu girilmiş sparring ileri bir güne taşınamaz. Partner, yoğunluk, not ve silme her zaman açıktır (karar 25.12.2026). Gün, Türkiye saatine göredir |
| BR-18 | Maç sonucu maç gününden önce girilemez; o gün ve sonrası serbesttir. Önceden bitmiş maçlar değişmez (karar 26.12.2026). Gün, Türkiye saatine göredir |

## Fonksiyonel olmayan
| ID | Gereksinim |
|---|---|
| NFR-01 | Android 8.0+ |
| NFR-02 | 360–430 dp'de taşma yok; güvenli alan ve klavye açıkken form kullanılabilir |
| NFR-03 | Listeler 20'şer sayfalanır |
| NFR-04 | Her ekranda loading, error, empty |
| NFR-05 | HTTPS; oturum güvenli depoda |
| NFR-06 | Tüm tablolarda RLS |
| NFR-07 | Sabah girişi 30 saniyeden kısa |
| NFR-08 | Bağlantı koparsa formdaki veri kaybolmaz |
| NFR-09 | Dokunma hedefi ≥ 48 dp, büyük yazı tipi ayarında okunur |
