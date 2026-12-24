# Prompt 08 — Ağrı, Sakatlık, Kısıtlama (v4)

**Ekle:** `00`, `04`, `05`, `06`, `modules/injury.md`

```text
Görev: S21, S26–S28'i ve S17'nin "Sağlık" sekmesini geliştir.
- HealthRepository (modül dokümanı, bölüm 11).
- Branş Antrenörü yalnız bayrakları görür; sakatlık sorgusu yapma.
- Sakatlık kaydını ve güncellemesini yalnız Fizyo yazar; Baş Antrenör S26/S27'de salt okunur görür (yazma düğmesi yok), bayrağı ikisi de koyar.
- Sakatlığın durumunu uygulama yazmaz; güncelleme eklenince veritabanı eşitler.
- Sakatlık kaydını düzenleme ekranı yok; notlar en çok 500 karakter.
- Bayrak silinmez, son günü yazılarak kapatılır (o gün dahildir). Branş Antrenörü S28'i ana sayfadan açar; dövüşçü ana sayfasında bugün geçerli en ağır bayrak görünür.
- "Sağlık" sekmesi yalnız görüntüleme; kampın tarihlerine ait bayrak, sakatlık ve ağrı bildirimlerini gösterir (açık kampta iyileşmemiş eski sakatlık da).
- Aynı dövüşçüde kesişen tarihlerde aynı seviyede ikinci bayrak veritabanında reddedilir (`0016`, `23P01`); farklı seviyeler birlikte olabilir.
- Teşhis/tedavi önerisi içeren metin yazma.
```

## Kabul kriterleri
- [x] Ağrı bildirimi Fizyo ve Baş Antrenöre ulaşıyor (emülatörde elle denendi, 19.12.2026)
- [x] Branş Antrenörü teşhisi API ile de okuyamıyor (SEC-07)
- [x] Bayrak dövüşçü ana sayfasında görünüyor (`health_test.dart`, S28 grubu)
