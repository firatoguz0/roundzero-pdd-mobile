# RoundZero

MMA dövüş kampı ve performans analiz mobil uygulaması. Flutter + Supabase. Dönem ödevi, PDD yaklaşımı. Kullanıcıyla Türkçe konuş.

## Teknik sabitler
- Mimari: `lib/{core,models,services,repositories,providers,screens,widgets}` katmanlı yapı (`docs/03`); durum yönetimi Riverpod, navigasyon go_router. Onaysız yeni paket ekleme.
- Güvenlik: Supabase tablolarının tümünde RLS zorunlu.
- Doğrulama: Her kod adımından sonra `flutter analyze` ve `flutter test` çalıştır; hata ve uyarıları temizle.

## Kullanıcıyla çalışma tarzı
- Adımlara henüz hâkim değil: işe başlamadan **ne yapacağını ve nedenini** sade Türkçeyle anlat, onay bekle.
- Acele etme; bir seferde tek adım. İstenmeden bir sonraki adıma geçme.
- Adım bitince neyi nasıl deneyeceğini madde madde söyle ve kodun önemli kısmını açıkla (sunumda sorulacak).
- Alt ajan kullanma. Tek istisna aşağıdaki iki inceleme.

## Bağımsız inceleme (alt ajan)
- **Ne zaman:** (1) adım 3 (authentication) bitince, commit'ten önce; (2) teslimden önce, adım 13 (testing) sonunda.
- **Nasıl:** `general-purpose` alt ajanı, `model: opus`, `effort: high`. Kodu ve dosyaları değiştirmez, veritabanına yazmaz.
- **Ne inceler:** (1)'de `supabase/`, `lib/` ve `test/`; (2)'de tüm proje ve dokümanlarla tutarlılık. Güvenlik açıkları ve hatalar, önem sırasıyla, dosya ve satır göstererek.
- **Sonrası:** Bulguları doğrula, kullanıcıya sade Türkçeyle anlat, onay alınca düzelt. Sonucu `docs/prompts/prompt-log.md` içine yaz.

## Her oturumda
1. Önce `DURUM.md` ve `docs/00-ai-working-rules.md` dosyalarını oku.
2. Yalnız yapılacak adımın prompt dosyasını (`docs/prompts/`) ve onun "Ekle:" satırındaki dokümanları oku. Tüm dokümanları baştan okuma.
3. Adım bitince `DURUM.md` ve `docs/prompts/prompt-log.md` dosyalarını güncelle.
4. Gereksinim değişirse önce ilgili dokümanı, sonra kodu değiştir.
