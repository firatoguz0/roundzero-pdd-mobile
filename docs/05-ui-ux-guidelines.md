# 05 — UI/UX Rehberi

## Tasarım dili
- Koyu tema varsayılan; açık tema seçeneği.
- Zemin `#0F1115`, kart `#1A1D24`, vurgu `#E5383B`, başarı `#2FBF71`, uyarı `#F4A300`.
- Tek elle kullanım: ana işlem altta, dokunma alanı ≥ 48 dp.
- Kısa girişler alttan açılan panelde (bottom sheet); sayılar için sayısal klavye.
- Renk tek başına anlam taşımaz (bayraklarda ikon + metin).

## Seçilen stil: "Köşe" (13.12.2026)
- Koyu zemin, köşeleri yuvarlak kartlar, kırmızı vurgu.
- Ana sayfada tek büyük öğe: maça kalan gün (dövüşçü).
- Uyarı bayrağı en üstte, renkli şerit (sparring yasak kırmızı, hafif temas sarı); her zaman ikon + yazı.
- Ana işlem dolu kırmızı buton, ikincil işlem çerçeveli buton.
- Grafikler (`fl_chart`) yalnız S19 ve S32'de. Ana sayfada (karar 21.12.2026) grafik kütüphanesi kullanılmaz; basit çizimler vardır: kilo kartında hedefe ilerleme çubuğu, "Son 7 gün" kartında uyku çubukları ve yorgunluk noktaları, "Bu hafta" kartında antrenman şeridi, Fizyo ana sayfasında takım durumu halkası, vücut haritası ve kilo çizgisi (karar 22.12.2026). Günlük kilo dalgalanması ana sayfada gösterilmez; kart yalnız hedefe ilerlemeyi gösterir; hedef eğrisi ve fark Kilo sekmesindedir.
- Renk tek başına anlam taşımaz: çizimlerin altında kısa açıklama satırı bulunur, ekran okuyucu her günü yazıyla okur.
- Renkler koda sabit yazılmaz, temadan alınır (açık tema da çalışsın).

## Renk dili (karar 25.12.2026)
Aynı renk her ekranda aynı anlama gelir. Anlam taşıyan her rengin yanında simge veya yazı bulunur.

| Renk | Anlamı | Örnek |
|---|---|---|
| Kırmızı: dolu düğme, logo, seçili öğe | Marka ve ana işlem | "Kamp aç", "Kaydet" |
| Kırmızı: etiket, işaret, şerit | Sorun | Sparring yasak, yeni ağrı, kaçırılan antrenman, kaçırılan kilo, hata |
| Sarı `#F4A300` | Dikkat | Hafif temas, aktif sakatlık, kilo uyarısı, maça 14 gün ve altı |
| Yeşil `#2FBF71` | İyi | Hazır, tamamlandı, tartıdan geçti |
| Mavi `#3B82F6` | Yalnız veri | Sabah tartısı, haftalık yük ve uyku grafikleri (PDF dahil) |
| Gri | Nötr | Rol etiketi, planlı antrenman, akşam tartısı |

- Kilo ilerleme çubuğu dövüşçüde ve antrenörde aynıdır: yeşil, BR-07 uyarısı varsa sarı ve nedeni yazılı.
- Sparring çubuklarında atılan vuruş yeşil, yenilen kırmızıdır. "Günlük durum" grafiğinde yorgunluk çizgisi sarıdır; uykudan ayrılması içindir, uyarı değildir.
- Kodda durum renkleri `StatusTone` (`lib/widgets/status_tag.dart`), veri rengi `AppColors.data`'dır.

## Logo (karar 25.12.2026)
Çizimler `docs/logo/` klasöründedir. Uygulama içinde kodla çizilir, paket kullanılmaz.
- **Yandan sıfır** (`yandan-sifir.svg`): sekizgen kafes yandan bakınca "0" olur. Telefon simgesi, açılış (S01), giriş (S02) ve kayıt (S03) ekranı. Yanında veya altında "Round" beyaz, "Zero" kırmızı.
- Telefon simgesi ve açılış her zaman koyu zeminlidir (`#0F1115`). Açık temada giriş ve kayıtta "Round" koyu yazılır, "Zero" kırmızı kalır.
- Girişte logo büyük ve ortadadır, "Giriş yap" başlığının yerini alır. Kayıtta form uzun olduğu için logo küçüktür, "Kayıt ol" başlığı kalır.
- **Yumruk** (`yumruk.svg`): antrenman (S22) ve sparring (S24) boş ekranları (kamp detayındaki aynı sekmeler dahil) ve dövüşçünün "antrenman tamamlandı" kartı. Arama sonucu boşsa ve sağlık ekranlarında kullanılmaz. Boş ekranda ekleme yetkisi olana kısa bir yönlendirme yazar.
- **"Eline sağlık!" kartı** (S23): dövüşçü antrenmanı ilk kez "Tamamlandı" yapınca açılır; yeşil çerçeve, yumruk, "Bu hafta 4 antrenmanın 3'ü tamam." ve "Tamam" düğmesi. Sayı antrenmanın kendi haftasınındır, eski haftada "O hafta…" yazar; iptal edilenler sayılmaz. "Kaçırıldı"da ve tamamlanmış kaydın düzeltilmesinde kart yerine "Kaydedildi" çıkar. Hafta okunamazsa sayı yazılmaz.
- Kafes çizimi hiçbir yerde kullanılmaz.

## Ana sayfa üst başlığı (karar 21.12.2026)
Dört rolde aynı: üst çubukta "RoundZero" yerine **aktif takımın adı** büyük ve vurgulu yazılır, yanında aşağı ok; sağda rapor simgesi (S32, karar 22.12.2026) ve bildirim zili. Çizgiyle ayrılmış alt satırda **giriş yapan kişinin adı** (baş harfleri yuvarlak içinde) ve rolü gri etiketle ("Dövüşçü", "Baş Antrenör"…) bulunur. Branş Antrenöründe branş da yazar: "Branş Antrenörü · Güreş" (takım seçicide de; karar 25.12.2026). Takım adına dokununca takım seçici açılır.

## Takım seçici
Aktif takımın adına (ana sayfa üst çubuğu) dokununca üyelikler, "Takım üyeleri" (S10) ve "Takım ekle" açılır. "Takım üyeleri" dört rolde de görünür (yalnız Baş Antrenörde alt menüde ayrıca "Takım" sekmesi vardır). Takım değişince ana sayfaya dönülür, alt menü o takımdaki role göre kurulur. Tablolardaki yetkiler **aktif takımdaki** role göredir.

## Rakipler girişi
Baş Antrenörün alt menüsünde "Rakipler" sekmesi yoktur (en çok 5 sekme); S29'a ana sayfadaki "Rakipler" düğmesinden girer ve geri okuyla döner (karar 16.12.2026). Branş Antrenörü alt menüdeki sekmeyi kullanır.

## Ayarlar girişi
S08'e S07'nin (Profil) sağ üstündeki dişli simgesinden girilir. Takımsız kullanıcı S05'teki "Ayarlar" bağlantısıyla girer (karar 20.12.2026: hesap silme takımsızken de yapılabilsin).

## Geri dönüş (karar 26.12.2026)
- Bir düğmeyle açılan sayfa eskisinin üstüne açılır; geri oku **gelinen sayfaya** döner. Alt menü sekmesi ve ana sayfadaki sekme düğmesi sekme değiştirir, geri oku koymaz.
- Kaydedince veya silince form kapanır; geri basınca forma dönülmez.
- Rolün alt menüsünde olmayan bir ekrana doğrudan gelindiyse (ör. bildirimden) geri oku ana sayfaya döner. Bildirimden açılan sayfalarda ok o bölümün listesine döner (`modules/notification.md`).

## Ortak durumlar
Loading: iskelet kart · Empty: ikon + açıklama + (yetki varsa) ekle butonu · Error: mesaj + "Tekrar dene".

## Ekranlar (31)
S13 ve S33 numaraları boştur (13.12.2026'da kapsamdan çıkarıldı).
B = Baş Antrenör, A = Branş Antrenörü, F = Fizyoterapist, D = Dövüşçü.
✎ yazabilir, 👁 okur, – erişemez.

| ID | Ekran | B | A | F | D | Öncelik |
|---|---|---|---|---|---|---|
| S01 | Splash | ✎ | ✎ | ✎ | ✎ | P1 |
| S02 | Giriş | ✎ | ✎ | ✎ | ✎ | P1 |
| S03 | Kayıt + açık rıza | ✎ | ✎ | ✎ | ✎ | P1 |
| S04 | Şifre sıfırlama | ✎ | ✎ | ✎ | ✎ | P2 |
| S05 | Takım kur / Koda katıl (ilk giriş veya "Takım ekle") | ✎ | ✎ | ✎ | ✎ | P1 |
| S06 | Ana sayfa | 👁 | 👁 | 👁 | 👁 | P1 |
| S07 | Profil | ✎ | ✎ | ✎ | ✎ | P1 |
| S08 | Ayarlar, şifre değiştir, ayrıl, hesabı sil | ✎ | ✎ | ✎ | ✎ | P2 |
| S09 | Bildirimler | ✎ | ✎ | ✎ | ✎ | P1 |
| S10 | Takım ve üyeler | ✎ | 👁 | 👁 | 👁 | P1 |
| S11 | Üye detayı / rol | ✎ | – | – | – | P1 |
| S12 | Davet kodları | ✎ | – | – | – | P1 |
| S14 | Dövüşçü listesi | 👁 | 👁 | 👁 | – | P1 |
| S15 | Dövüşçü detayı | ✎ | 👁 | 👁 | – | P1 |
| S16 | Dövüş kampı listesi | 👁 | 👁 | 👁 | 👁 | P1 |
| S17 | Kamp detayı | 👁 | 👁 | 👁 | 👁 | P1 |
| S18 | Kamp formu + hedefler | ✎ | – | – | – | P1 |
| S19 | Kilo grafiği | ✎ | – | 👁 | ✎ | P1 |
| S20 | Günlük giriş (tartı, uyku, yorgunluk) | ✎ | – | – | ✎ | P1 |
| S21 | Ağrı bildirimi | – | – | – | ✎ | P1 |
| S22 | Antrenman takvimi | ✎ | ✎ | 👁 | 👁 | P1 |
| S23 | Antrenman detayı / formu | ✎ | ✎ | 👁 | ✎ | P1 |
| S24 | Sparring listesi | ✎ | ✎ | – | 👁 | P1 |
| S25 | Sparring detayı ve rauntlar | ✎ | ✎ | – | 👁 | P1 |
| S26 | Sakatlık listesi + gelen ağrı bildirimleri | ✎ | – | ✎ | 👁 | P1 |
| S27 | Sakatlık detayı / rehabilitasyon | 👁 | – | ✎ | 👁 | P1 |
| S28 | Kısıtlama bayrakları | ✎ | 👁 | ✎ | 👁 | P1 |
| S29 | Rakip listesi | ✎ | ✎ | – | – | P1 |
| S30 | Rakip detayı / formu | ✎ | ✎ | – | 👁 | P1 |
| S31 | Raunt analizi | ✎ | ✎ | – | 👁 | P1 |
| S32 | Raporlar | 👁 | 👁 | 👁 | 👁 | P2 |

## Rotalar
| Ekran | Rota | Ekran | Rota |
|---|---|---|---|
| S01 | `/` | S18 | `/camps/edit` |
| S02 | `/login` | S19 | `/camps/:id/weight` |
| S03 | `/register` | S20 | `/daily` |
| S04 | `/forgot` | S21 | `/pain/new` |
| S05 | `/onboarding` | S22 | `/training` |
| S06 | `/home` | S23 | `/training/:id`; yeni plan `/training/new` (yalnız B, A) |
| S07 | `/profile` | S24 | `/sparring` |
| S08 | `/settings`; şifre `/settings/password` | S25 | `/sparring/:id`; yeni kayıt `/sparring/new` (yalnız B, A) |
| S09 | `/notifications` | S26 | `/health` |
| S10 | `/team` | S27 | `/health/injuries/:id`; yeni kayıt `/health/injuries/new` (yalnız F) |
| S11 | `/team/members/:id` | S28 | `/health/restrictions`; yeni bayrak `/health/restrictions/new` (yalnız B, F) |
| S12 | `/team/invites` | S29 | `/opponents` |
| | | S30 | `/opponents/:id`; yeni kayıt `/opponents/new` (yalnız B, A) |
| S14 | `/fighters` | S31 | `/fights/:id/analysis` |
| S15 | `/fighters/:id` | S32 | `/reports` |
| S16 | `/camps` | | |
| S17 | `/camps/:id` | S19 (dövüşçü sekmesi) | `/weight` |

## Alt menü (en çok 5 sekme)
| Rol | Sekmeler |
|---|---|
| Baş Antrenör | Ana Sayfa · Dövüşçüler · Kamplar · Takım · Profil |
| Branş Antrenörü | Ana Sayfa · Dövüşçüler · Sparring · Rakipler · Profil |
| Fizyoterapist | Ana Sayfa · Dövüşçüler · Sağlık · Antrenman · Profil |
| Dövüşçü | Ana Sayfa · Kilo · Antrenman · Kamp · Profil |

## Navigasyon
```mermaid
flowchart TD
  S01 -->|oturum yok| S02
  S02 --> S03 & S04
  S01 -->|takım yok| S05
  S02 --> S05
  S05 --> S06
  S01 -->|takım var| S06
  S06 --> S09 & S16 & S14
  S10 --> S11 & S12
  S14 --> S15 --> S17
  S16 --> S17
  S16 --> S18
  S17 --> S19 --> S20
  S17 --> S22 --> S23
  S17 --> S24 --> S25
  S17 --> S26 --> S27 --> S28
  S17 --> S31
  S29 --> S30
```

## Taslaklar

**Takımsız kullanıcı (S05)**
```
┌──────────────────────────────┐
│ Hoş geldin Emre              │
│ Davet kodun var mı?          │
│ [ _ _ _ _ _ _ _ _ _ _ ]      │
│ [ TAKIMA KATIL ]             │
│ ── veya ──                   │
│ [ Yeni takım kur ]           │
│ Geçmiş kayıtlarım · Ayarlar  │
│ [ Çıkış yap ]                │
└──────────────────────────────┘
```
"Çıkış yap" yalnız takımsız kullanıcıda görünür (alt menüsü ve profili olmadığı için; karar 15.12.2026). "Takım ekle" ile gelen kullanıcıda onun yerine geri oku bulunur. "Geçmiş kayıtlarım" (S32) ve "Ayarlar" (S08) bağlantıları da yalnız takımsız kullanıcıda görünür (karar 20.12.2026); takımı olan kullanıcı bunlara ana sayfa ve profilden girer. Geçmiş kaydı olmayan kullanıcı S32'de boş durum görür.

**Dövüşçü ana sayfa — kampı olan** (karar 21.12.2026)
```
┌──────────────────────────────┐
│ Kafes Gym ˅              🔔  │
│ (EK) Emre Kaya  [Dövüşçü]    │
│ ⛔ SPARRING YASAK (diz)       │
│ MAÇA 34 GÜN · vs. K. Aydın   │
│ 75 kg              5 kg kaldı│
│ [■■■■■■◉─────────]           │
│ 80 kg                  70 kg │
│ Bu hafta · antrenman  3/5    │
│ [■][■][■][■][□][ ][ ]        │
│ [ GÜNLÜK GİRİŞ ] [ Ağrı bildir ]│
│ Ana · Kilo · Antr · Kamp · Profil│
└──────────────────────────────┘
```
**Raporlar (S32, karar 22.12.2026):** üstte dövüşçü (takım rolleri) ve kamp seçimi, altında "PDF indir" düğmesi, seçilen kampın maçı, tarihleri ve varsa sonucu; altında rolün izinli olduğu kartlar: Kilo (gerçek/hedef grafiği), Günlük durum (uyku ve yorgunluk çizgileri, ortalamalar), Antrenman (uyum, tamamlanan, kaçırılan, haftalık yük çubukları), Sparring (raunt, ortalama puan, vuruş farkı), Sağlık (sakatlık sayısı).

**Dövüşçü ana sayfa — kampı olmayan:** üst başlıktan sonra "Şu an kampın yok" bilgisi, "Son 7 gün · uyku, yorgunluk, ağrı" kartı (çubuk uyku, nokta yorgunluk, ağrı bildirilen günde simge, altında "Son 7 günde N ağrı bildirimi"), "Bu hafta · antrenman" şeridi ve aynı iki düğme. Kilo kartı yoktur: kampsızken kilo takibi gerekmez.

**Baş Antrenör ana sayfa** (karar 22.12.2026)
```
┌──────────────────────────────┐
│ Kafes Gym ˅          📊  🔔  │
│ (MY) Mert Yıldız [Baş Antrenör]│
│ Bugün kim sparringe hazır    │
│   ◜◝   [✓ Hazır · 3]         │
│  (3/4) [Sparring yasak · 1]  │
│  Can Ak   3 gün kaldı [Sparring yasak]│
│  Berk Demir  Diz 6/10 [Yeni ağrı]│
│ Yaklaşan maçlar              │
│  Emre Kaya  vs Aydın    4 gün│
│  ███████████░░░              │
│  79 kg          hedef 77.1 kg│
│  [Hedefin üstünde]           │
│ Bugünün programı             │
│  09:00 ● Kondisyon · Can Ak  │
│ [ KAMP AÇ ] [ Davet kodu ]   │
│ [ Sağlık ] [ Rakipler ]      │
│ Ana · Dövüşçüler · Kamplar · Takım · Profil│
└──────────────────────────────┘
```
Durum etiketi ve kilo uyarısı yazılıdır (renk tek başına anlam taşımaz).

**Fizyoterapist ana sayfa** (karar 22.12.2026)
```
┌──────────────────────────────┐
│ Kafes Gym ˅              🔔  │
│ (AY) Ayşe Yılmaz [Fizyo]     │
│ Bugün kim sparringe hazır    │
│   ◜◝   [✓ Hazır · 3]         │
│  (3/6) [Hafif temas · 2]     │
│   ◟◞   [Sparring yasak · 1]  │
│ Ağrı ve sakatlık haritası    │
│   O    [Diz · 2]             │
│  /█\   Emre, yeni ağrı 6/10  │
│   ║    [Omuz · 1]            │
│  ② ║   Berk, iyileşiyor      │
│ Aktif bayraklar              │
│ (CA) Can Ak    [Sparring yasak]│
│      3 gün kaldı             │
│ Kilo uyarıları               │
│ (EK) Emre Kaya          ╲_•  │
│ [ BAYRAK EKLE ] [ Sakatlık ekle ]│
│ Ana · Dövüşçüler · Sağlık · Antrenman · Profil│
└──────────────────────────────┘
```
Renkler: kırmızı = sparring yasak veya incelenmemiş yeni ağrı, sarı = hafif temas, aktif veya iyileşen sakatlık, kilo uyarısı, yeşil = hazır. Renk tek başına anlam taşımaz: her etikette yazı ve simge vardır. Ağrı ve sakatlık yoksa vücut yeşil çizilir ve "Temiz" yazar; bayrak ve kilo kartları kayıt yokken gizlenir.

**Branş Antrenörü ana sayfa** (karar 22.12.2026)
```
┌──────────────────────────────┐
│ Kafes Gym ˅              🔔  │
│ (CK) Cem Kara [Branş Antrenörü]│
│ Bugün kim sparringe hazır    │
│  (4/6) [Hazır · 4] ...       │
│  (CA) Can Ak   [Sparring yasak]│
│ Bugünün programı             │
│  09:00 ● Güreş · Emre Kaya   │
│  16:30 ○ Sparring · Okan Tan │
│ Son sparringler        Tümü ›│
│  Emre Kaya  vs K. Aydın  +13 │
│  ■■■■■■ | ■■■■■■■■  21 / 34  │
│ Bitmeyen maç planları        │
│  [12 gün] Emre Kaya ▬▬▭ 2/3  │
│ [ SPARRING EKLE ] [ Bayraklar ]│
│ Ana · Dövüşçüler · Sparring · Rakipler · Profil│
└──────────────────────────────┘
```
Halka Fizyo ana sayfasındakiyle aynıdır; altında en çok 5 bayraklı dövüşçü (kalan gün, "Tümü" S28) vardır. Sparring çubuklarında solda yenilen vuruş (kırmızı), sağda atılan vuruş (yeşil) ve fark yazılır; çubuklar üç kaydın en büyük sayısına göre ölçeklenir. Branş Antrenörü kilo ve tanı ayrıntısı görmez; bayraklarda yalnız seviye ve herkese açık not vardır.
