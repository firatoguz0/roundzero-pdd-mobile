# Prompt 08 — Ağrı, Sakatlık, Kısıtlama (v3)

**Ekle:** `00`, `04`, `05`, `06`, `modules/injury.md`

```text
Görev: S21, S26–S28'i geliştir.
- HealthRepository (modül dokümanı, bölüm 11).
- Branş Antrenörü yalnız bayrakları görür; sakatlık sorgusu yapma.
- Sakatlık kaydını ve güncellemesini yalnız Fizyo yazar; Baş Antrenör S26/S27'de salt okunur görür (yazma düğmesi yok), bayrağı ikisi de koyar.
- Sakatlığın durumunu uygulama yazmaz; güncelleme eklenince veritabanı eşitler.
- Sakatlık kaydını düzenleme ekranı yok; notlar en çok 500 karakter.
- Teşhis/tedavi önerisi içeren metin yazma.
```

## Kabul kriterleri
- [ ] Ağrı bildirimi Fizyo ve Baş Antrenöre ulaşıyor
- [x] Branş Antrenörü teşhisi API ile de okuyamıyor (SEC-07)
- [ ] Bayrak dövüşçü ana sayfasında görünüyor
