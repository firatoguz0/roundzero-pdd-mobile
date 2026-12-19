# Prompt 01 — Proje Kurulumu (v1)

**Ekle:** `00-ai-working-rules.md`, `03-technical-architecture.md`, `05-ui-ux-guidelines.md`, `09-screen-flow.md`

```text
Rolün: Kıdemli Flutter geliştiricisisin. Ekli dokümanlar bağlayıcıdır.

Görev: "roundzero" adlı Flutter projesinin iskeletini kur.
1. Mevcut docs/ klasörünü koruyarak flutter create çalıştır (android, ios).
2. 03'teki paketleri güncel kararlı sürümleriyle ekle; sürümleri 03'e yaz.
3. 03'teki klasör yapısını oluştur.
4. core/: env okuma, koyu/açık tema (05'teki renkler), go_router, AppFailure.
5. widgets/: AsyncView (loading/error/empty/data), EmptyState, ErrorState.
6. env.example.json ekle, env.json'u .gitignore'a yaz.
7. 05'teki rotalar için yalnızca yer tutucu ekranlar oluştur.

Yapma: İş mantığı, sahte veri, dokümanda olmayan paket.

Çıktı: Dosya listesi, çalıştırma komutu, test adımları.
```

## Kabul kriterleri
- [x] `flutter analyze` temiz (flutter analyze)
- [x] Android emülatörde açılıyor (emülatör)
- [x] `env.json` git'te yok (git ls-files)
- [x] AsyncView dört durumu gösteriyor (widget testi) (async_view_test)
