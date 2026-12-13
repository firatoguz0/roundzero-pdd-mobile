# Prompt Kayıt Defteri

Her çalıştırmadan sonra bir satır ekle. Prompt metni değişirse sürümünü artır.

| Tarih | Prompt | Sürüm | Araç/model | Sonuç | Elle düzeltilen | Güncellenen doküman | Commit |
|---|---|---|---|---|---|---|---|
| 2026-12-13 | 01 project-setup | v1 | Claude Code / Sonnet 5.5 | analyze temiz, 6 test geçti, emülatörde açıldı | Gradle RAM sınırı 8→2 GB; NDK elle kuruldu | 03 (paket sürümleri) | dfe9864 |
| 2026-12-13 | 02 database-implementation | v3 | Claude Code / Sonnet 5.5 | SQL ve testler yazıldı; yerel PostgreSQL 18'de 41 kontrol geçti; Supabase'e yüklendi, 41/41 geçti | - | 06, notification, weight-cut, reporting | dfe9864 |

## Çalıştırma notları
Her prompt'un etkisi, sonradan istenenler ve düzeltmeler.

### 01 project-setup
- Üretilen: Flutter iskeleti (`lib/`, `test/`), tema, rotalar, ortak ve yer tutucu ekranlar.

### 02 database-implementation
- Üretilen: `supabase/migrations/0001`–`0004`, `supabase/seed.sql`, `supabase/tests/rls_test.sql`.
- Prompt'un "hata veya açık görürsen düzelt" kuralıyla 9 sorun giderildi ([06](../06-authentication-authorization.md) "Adım 2 düzeltmeleri").
- Dokümanda tanımsız "günün kilo hedefi" tanımlandı (`modules/weight-cut.md`).
- Rapor view'ları adım 11 yerine bu adımda yazıldı (`modules/reporting.md`).
- Yükleme sırasında: PowerShell komutu SQL Editor'e yapıştırıldı; `seed.sql` atlandığı için test ilk seferde hata verdi. Teste "önce seed.sql" kontrolü eklendi.

## Doküman değişiklikleri
| Tarih | Değişiklik |
|---|---|
| 2026-12-12 | İlk gereksinimler: Admin, Baş Antrenör, Dövüşçü |
| 2026-12-12 | 4 rol, davet kodlu takım yapısı; Admin kaldırıldı; şema ve RLS yenilendi |
| 2026-12-13 | Antrenör/fizyo için çoklu takım; dövüşçü kendi geçmişini okur; sürüm kontrolü ve indeksler |
| 2026-12-13 | Denetim kaydı (FR-11, S33, audit_logs) ve rol yetkileri ekranı (FR-09, S13) çıkarıldı; 26 tablo, 31 ekran |
| 2026-12-13 | 10 modül dokümanı 11 başlıklı şablona getirildi; `complete_fight` fonksiyonu ve 23503/P0002 hata kodları eklendi |
| 2026-12-13 | Görsel stil "Köşe" seçildi; grafikler üç yerle sınırlı (05) |

## Sıra
01 → 02 → 03 → 04 → 09A → 05 → 06 → 07 → 08 → 09B → 10 → 11 → 12

| No | Dosya |
|---|---|
| 01 | [project-setup.md](project-setup.md) |
| 02 | [database-implementation.md](database-implementation.md) |
| 03 | [authentication.md](authentication.md) |
| 04 | [user-management.md](user-management.md) |
| 05 | [fight-camp.md](fight-camp.md) |
| 06 | [weight-cut.md](weight-cut.md) |
| 07 | [training-sparring.md](training-sparring.md) |
| 08 | [injury.md](injury.md) |
| 09 | [opponent-analysis.md](opponent-analysis.md) |
| 10 | [notification.md](notification.md) |
| 11 | [dashboard-reporting.md](dashboard-reporting.md) |
| 12 | [testing.md](testing.md) |
