# Prompt 09 — Rakip ve Raunt Analizi (v3)

**Ekle:** `00`, `04`, `05`, `06`, `modules/opponent-analysis.md`

## 9A — Rakip kayıtları (kamp modülünden önce)
```text
Görev: S29 ve S30'u geliştir: OpponentRepository, arama/filtre, ekle-düzenle-sil.
```

## 9B — Raunt analizi (kamp modülünden sonra)
```text
Görev: S31'i geliştir (S17 "Analiz" sekmesi): AnalysisRepository, özet, maç planı,
raunt sekmeleri, taslak/yayınla (onaylı, geri alınmaz), version ile çakışma kontrolü
(yalnız değişen bölüm gönderilir), biten kampta salt okunur, dövüşçü için salt
okunur görünüm. Parçalar: (a) antrenör tarafı, (b) dövüşçü tarafı ve rls_test.sql.
```

## Kabul kriterleri
- [x] İki antrenör aynı analizi düzenleyebiliyor, sessiz üzerine yazma yok (`analysis_test.dart`; SEC-33, yerel PostgreSQL)
- [x] Taslak dövüşçüye görünmüyor (SEC-33, yerel PostgreSQL)
