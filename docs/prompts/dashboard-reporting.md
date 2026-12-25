# Prompt 11 — Ana Sayfa ve Raporlar (v3)

**Ekle:** `00`, `02`, `04`, `05`, `06`, `modules/dashboard.md`, `modules/reporting.md`, `modules/role-management.md`, `modules/training-sparring.md`

```text
Görev: S06 (dört rol varyantı) ve S32'yi geliştir.
- Kartlar bağımsız yüklensin; izinsiz kart sorgulanmasın.
- Raporlar 0004 view'larını kullansın.
- Ek (20.12.2026): takımsız kullanıcı S05'ten "Geçmiş kayıtlarım" (S32) ve "Ayarlar"ı (S08) açar; dövüşçü bütün takımlardaki kendi kamplarını görür (FR-35).
- Ek (21.12.2026): dövüşçü ana sayfası kampı olan ve olmayan için ayrıdır.
- Ek (22.12.2026): Baş Antrenör, Branş Antrenörü ve Fizyo ana sayfaları modules/dashboard.md'deki kart sırasına göre; çizimler CustomPaint ile.
- Ek (22.12.2026): rapor view'ları camp_id yerine kampın tarih aralığıyla sayar (0017).
- Ek (22.12.2026): kamp raporu PDF olarak indirilir (FR-38, `pdf` paketi); bölümler role göre, yapay zekâ yorumu yok.
- Ek (24.12.2026): Fizyo antrenmanı yalnız okur; branşı "Kondisyon" olan Branş Antrenörü planlar (0018).
- Ek (25.12.2026): "Kondisyon" branşı kaldırıldı; kondisyon türlerini yalnız Baş Antrenör planlar (0022).
```

## Kabul kriterleri
- [x] Dört rol kendi ana sayfasını görüyor (dashboard_test)
- [x] Rapor değerleri elle hesapla uyuşuyor (training_test, reports_test, SEC-35)
- [x] Rapor, `camp_id` boş olsa da yalnız kampın tarihlerindeki kayıtları sayıyor (SEC-35)
- [x] Takımsız dövüşçü geçmiş kayıtlarını açıyor (reports_test)
- [x] PDF'te yalnız rolün görebildiği bölümler var; veri okunamazsa dosya inmiyor (reports_test, report_pdf_test)
