# 01 — Proje Özeti

## Problem
Maç hazırlığında kilo, antrenman, sparring, sakatlık ve rakip bilgisi mesajlarda, defterlerde ve kişilerin aklında dağınık durur. Ekip aynı tabloyu göremez: branş antrenörü sakat dizden habersiz sert sparring yaptırabilir.

## Çözüm
Her takımın kendi kapalı alanı vardır. Antrenör veya fizyoterapist tek hesapla birden fazla takımda çalışabilir ve takım seçiciden geçiş yapar; dövüşçü tek takımdadır. Bir kişi yalnız bir takımda Baş Antrenör olabilir. İçinde dövüşçü başına, bir maça bağlı **dövüş kampı** açılır; herkes rolünün izin verdiği kadarını görür ve yazar.

## Roller
| Rol | Kod | Ne yapar | Ne yapamaz |
|---|---|---|---|
| Baş Antrenör | `head_coach` | Takımı kurar, davet eder, kamp açar; çoğu modülde okur/yazar; sakatlığı okur, bayrak koyar | Başka takımı göremez; sakatlık kaydı açıp güncelleyemez (yalnız Fizyo) |
| Branş Antrenörü | `assistant_coach` | Kendi branşının (Striking, Güreş, BJJ) antrenmanını planlar; sparring ve rakip analizi girer; uyarı bayraklarını görür | Tıbbi detayı göremez, kamp ayarlarını değiştiremez |
| Fizyoterapist | `physio_sc` | Sakatlık kaydı ve rehabilitasyonu (tek yazar), bayrak, ağrı bildirimlerini inceleme | Antrenman planlayamaz, kiloyu değiştiremez (ikisi de salt okunur) |
| Dövüşçü | `fighter` | Sabah/akşam kilo, uyku, yorgunluk, ağrı girer; hedef, sparring ve analizi okur | Başka dövüşçüyü göremez |

Kondisyoner rolü veya branşı yoktur: kondisyon, kuvvet ve toparlanma antrenmanlarını Baş Antrenör planlar (karar 25.12.2026).

## Örnek senaryo
**Kişiler:** Murat (Baş Antrenör), Ece (güreş antrenörü), Deniz (fizyoterapist), Emre (dövüşçü, Lightweight).

1. Murat kayıt olur, **"Takım kur"** der: "Ankara Fight Team".
2. Her rol için davet kodu üretir ve WhatsApp'tan yollar.
3. Ece, Deniz ve Emre kayıt olup kodu girer; rolleri otomatik belirlenir.
4. Murat rakibi ve maçı girer, 8 haftalık dövüş kampı ve kilo hedefleri açar (77 → 70,3 kg).
5. Emre her sabah ve akşam tartılır; uyku ve yorgunluğunu işaretler.
6. Emre "sol diz, 6/10" ağrı bildirir. Deniz'e ve Murat'a bildirim gider.
7. Deniz sakatlık kaydı açar ve **"Sparring Yasak"** bayrağı koyar.
8. Ece bayrağı görür (teşhisi görmez); sparring kaydı açmak istese sistem reddeder.
9. İki hafta sonra Deniz bayrağı "Hafif Temas"a çeker.
10. Ece ve Murat raunt analizini yazar, Murat yayınlar; Emre telefonundan okur.
11. Maç sonrası sonuç girilir, kamp kapanır.

## Kapsam
**Dahil:** Takım ve davet, 4 rol, dövüş kampı, kilo, günlük durum, ağrı bildirimi, sakatlık ve kısıtlama, antrenman/RPE, sparring, rakip analizi, uygulama içi bildirim, rapor, hesap silme.

**Kapsam dışı (v1):** Push bildirim, ödeme, video, çevrimdışı mod, giyilebilir cihaz, dövüşçünün aynı anda birden fazla takımda olması.

## Sağlık ve gizlilik
- Uygulama kilo ve sağlık verisini **kaydeder ve izler**; su kesme, teşhis veya tedavi önermez. Son kesme dönemi yalnız planda bir tarih aralığı olarak tutulur, yöntemi uygulamanın dışındadır.
- Sağlık verisi hassas kişisel veridir: kayıtta açık rıza alınır, rol bazlı erişim uygulanır, hesap silinebilir.

## Başarı kriterleri
| Kriter | İstenen | RoundZero |
|---|---|---|
| Tablo | ≥ 15 | 26 |
| Ekran | ≥ 15 | 31 |
| Rol | çoklu | 4 |
| Platform | Android/iOS | Android (iOS isteğe bağlı) |
| Backend yetkilendirme | zorunlu | RLS |
