# Prompt 07 — Antrenman ve Sparring (v5)

**Ekle:** `00`, `04`, `05`, `06`, `modules/training-sparring.md`, `modules/injury.md`

```text
Görev: S22–S25'i geliştir.
- TrainingRepository, SparringRepository.
- Role göre form alanları (modül dokümanı).
- Aktif kısıtlama bayrağını sparring formunda göster; DB reddini anlaşılır mesaja çevir.
- Hesaplamalar saf fonksiyon + birim testi.
- Kamp detayında aynı görünümler kampın tarih aralığıyla süzülür (`camp_id` ile değil); biten kampta ekleme düğmesi yok.
- Dövüşçü bitmemiş antrenmanı (başlangıç + süre) işaretleyemez, sonradan işaretleyebilir; günü geçip boş kalan "İşaretlenmedi" görünür (BR-14).
- Geçmiş güne antrenman planlanamaz ve plan geçmiş güne taşınamaz (BR-15).
- İşaretlenmiş antrenman antrenöre kilitlidir; dövüşçü kendi işaretini düzeltebilir (BR-16).
```

## Kabul kriterleri
- [x] Antrenörler sparring giriyor, dövüşçü okuyor (SEC-28, sparring_test)
- [x] Yasaklı dövüşçüye kayıt açılamıyor (rls_test "Sparring yasağı", sparring_test)
- [x] Fizyo antrenman yazamıyor, Branş Antrenörü yalnız kendi türlerini yazıyor (SEC-27, SEC-29)
- [x] Kamp sekmesinde başka kampın kaydı görünmüyor (camp_detail_test)
- [x] Bitmemiş antrenman işaretlenemiyor, geçmiş antrenman işaretlenebiliyor (training_test; SEC-36, Supabase 224/224)
- [x] Geçmiş güne antrenman planlanamıyor ve taşınamıyor (training_test; SEC-37, Supabase 224/224)
- [x] İşaretlenmiş antrenmanı antrenör değiştiremiyor, iptal edemiyor, silemiyor (training_test; SEC-38, Supabase 224/224)
