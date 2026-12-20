# Prompt 10 — Bildirim (v2)

**Ekle:** `00`, `04`, `05`, `06`, `modules/notification.md`

```text
Görev: S09 ve zil sayacını geliştir.
- NotificationRepository, Realtime aboneliği, okundu, ilgili ekrana yönlendirme.
- Modüldeki her olayın tetikleyicisini kontrol et; eksikleri yeni migration yap.
```

## Kabul kriterleri
- [x] Sekiz olay doğru alıcılara gidiyor (SEC-34; `rls_test.sql` Supabase'de 191/191)
- [x] Sayaç canlı güncelleniyor (emülatörde elle denendi, 20.12.2026)
