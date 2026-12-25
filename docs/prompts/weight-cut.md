# Prompt 06 — Kilo ve Günlük Durum (v2)

**Ekle:** `00`, `02`, `04`, `05`, `06`, `modules/weight-cut.md`

```text
Görev: S19 ve S20'yi geliştir.
- WeightRepository, CheckinRepository (upsert), fl_chart grafiği.
- Sabah/akşam ayrımı.
- BR-07 saf Dart fonksiyonu ve sınır değer testleri.
- Kilo verme yöntemi önerme.
- Ek (17.12.2026), önce yapılır: isteğe bağlı son kesme ve resmi tartı (FR-36, FR-37, BR-12, BR-13; migration 0012). Kesme döneminde uyarı yok.
```

## Kabul kriterleri
- [ ] Sabah girişi 30 saniyeden kısa
- [x] Aynı periyot ikinci girişte güncelleniyor (yerel PostgreSQL 18'de denendi, 25.12.2026)
- [x] Fizyo salt okunur, Branş Antrenörü erişemiyor (SEC-09, weight_test, route_access_test)
- [x] Kesme isteğe bağlı; kesme döneminde uyarı ve bildirim yok (SEC-25, weight_test)
- [x] Resmi tartıyı yalnız Baş Antrenör giriyor; hedef üstü "kilo kaçırıldı" (SEC-26, camp_detail_test)
