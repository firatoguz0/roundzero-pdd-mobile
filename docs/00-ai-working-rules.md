# 00 — AI Çalışma Kuralları

Bu dosya **her prompt ile birlikte** yapay zekâya verilir.

## Genel
1. Kaynak doğruluk dokümanlardır. Dokümanda olmayan tablo, alan, ekran, rol veya paket ekleme; gerekiyorsa önce sor ve doküman değişikliği öner.
2. Bir prompt'ta yalnızca o prompt'un kapsamını değiştir. İlgisiz dosyalara dokunma.
3. Belirsizlik varsa varsayım yapma; soruyu yaz.
4. Her teslimde değişen dosyaların listesini ve nasıl test edileceğini ver.

## Kod
- Dart null-safety; `dynamic` yalnızca Supabase JSON dönüşümünde.
- Dosya adları `snake_case`, sınıflar `PascalCase`, üyeler `camelCase`.
- Kod İngilizce, kullanıcıya görünen metinler Türkçe.
- Widget'lar Supabase'i doğrudan çağırmaz: `screen → provider → repository → service`.
- Hiçbir ekran loading, error ve empty durumlarını atlamaz.
- `flutter analyze` hatasız geçmeli.

## Güvenlik
- `service_role` anahtarı mobil uygulamaya **asla** konmaz.
- Anahtarlar koda gömülmez; `--dart-define-from-file` kullanılır ve dosya git'e eklenmez.
- Her yeni tabloda RLS açılır ve politikası yazılır.
- Takıma ait her tabloda `team_id` bulunur; bir takım başka takımın verisine erişemez.
- Kullanıcı birden fazla takımda olabilir: her sorgu **aktif takımın** `team_id` değeriyle süzülür, yetki her zaman takıma göre sorulur.
- `version` sütunu olan tabloyu güncellerken okunan `version` geri gönderilir.
- Terimler: **Takım** (`teams`) kalıcı çalışma alanı, **Dövüş kampı** (`fight_camps`) tek maça hazırlık. Karıştırma.
- UI'da buton gizlemek yetkilendirme sayılmaz; kural veritabanında da olmalıdır.

## Kayıt (her adım veya parça sonunda, istenmeden)
1. `docs/prompts/prompt-log.md`: kayıt tablosuna satır (tarih, prompt, sürüm, araç/model, sonuç, elle düzeltilen, güncellenen doküman, commit). Commit atılınca numarası yazılır.
2. Aynı dosyada "Çalıştırma notları": ne üretildi, neye neden karar verildi. Sohbette yazılan anlık mesajlar kayda alıntılanmaz; yalnız istenen bilgi yazılır.
3. İlgili prompt dosyası: metin gerçek duruma eşitlenir (değişirse sürüm artar). Kabul kriteri yalnız testle veya elle denemeyle doğrulandıysa işaretlenir, yanına kanıtı yazılır.
4. `docs/07-traceability-matrix.md` Durum sütunu ve `DURUM.md` güncellenir.
