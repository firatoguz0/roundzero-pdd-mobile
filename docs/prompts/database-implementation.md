# Prompt 02 — Veritabanı (v3)

**Ekle:** `00`, `02`, `04`, `06`, `08`, `modules/notification.md`, `modules/fight-camp.md`, `modules/reporting.md`

```text
Rolün: Supabase/PostgreSQL uzmanısın.

Görev: supabase/ altında migration, seed ve testleri oluştur.
- 0001_schema.sql: 04'teki şema (26 tablo) ve indeksler.
- 0002_rls.sql: 06'daki yardımcı fonksiyonlar ve politikalar.
- 0003_functions.sql: 06'daki RPC ve tetikleyiciler; notification dokümanındaki
  her olayın tetikleyicisi; create_camp ve complete_fight (security invoker).
- 0004_views.sql: rapor view'ları (security_invoker = true).
- seed.sql: roller, sıkletler, sakatlık bölgeleri, izin matrisi.
- tests/rls_test.sql: 08'deki SEC senaryoları (pgTAP).

Kurallar: Tablo/alan adı değiştirme. SQL'de hata veya güvenlik açığı görürsen
açıkla, düzelt ve ilgili dokümanı güncelle.
```

## Kabul kriterleri
- [x] Temiz projede migration'lar hatasız
- [x] 26 tablo, hepsinde RLS açık (yerel PostgreSQL denemesinde sayıldı; Supabase'de ayrıca sayılmadı)
- [x] Tüm SEC testleri geçiyor (Supabase'de 41/41)
- [x] Supabase Security Advisor'da açık uyarı yok
