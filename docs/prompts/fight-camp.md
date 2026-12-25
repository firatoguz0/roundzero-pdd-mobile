# Prompt 05 — Dövüşçü, Maç ve Kamp (v3)

**Ekle:** `00`, `02`, `04`, `05`, `06`, `modules/fight-camp.md`

```text
Görev: S14–S18'i geliştir.
- FighterRepository, CampRepository; Fight, FightCamp, WeightTarget modelleri.
- Kamp oluşturma create_camp RPC ile; yalnız head_coach.
- S17 sekmeleri role göre; geliştirilmemiş modüller yer tutucu.
- Dövüşçünün iptal edilmemiş kampları zamanda çakışamaz (veritabanında, `23P01` mesaja çevrilir).
- S17'nin Kilo, Antrenman ve Sparring sekmeleri yalnız kampın tarihlerini gösterir; biten veya iptal edilen kamp salt okunur.
```

## Kabul kriterleri
- [x] Baş Antrenör kamp açıyor, diğerleri salt okunur (SEC-08, SEC-24, camps_test, emülatör)
- [x] İkinci aktif kamp reddediliyor (yerel PostgreSQL 18'de denendi, 25.12.2026)
- [x] Dövüşçü yalnız kendi kampını görüyor (yerel PostgreSQL 18'de denendi, 25.12.2026)
- [x] Çakışan tarihli kamp açılamıyor (SEC-31)
- [x] Her kampın sekmelerinde yalnız o kampın kayıtları görünüyor (camp_detail_test)
