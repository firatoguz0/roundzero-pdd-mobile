# RoundZero

**MMA Dövüş Kampı ve Performans Analiz Mobil Uygulaması**

RoundZero; MMA dövüşçüleri ve teknik ekipleri için maç öncesi hazırlık kamplarını, kilo düşme sürecini, sparring günlüklerini, sakatlık durumlarını ve raunt bazlı rakip analizlerini yöneten çok rollü bir mobil uygulamadır. Her Baş Antrenör kendi takımını kurar, ekibini ve sporcularını davet koduyla dahil eder.

**Roller:** Baş Antrenör · Branş Antrenörü · Fizyoterapist/Kondisyoner · Dövüşçü
**Teknoloji:** Flutter + Supabase (RLS)
**Durum:** Giriş ve takım, rakipler, maç ve kamp, kilo, antrenman, sparring, sakatlık kayıtları, sağlık bayrakları ve rakip analizi hazır. Sırada bildirimler, ana sayfa ve raporlar, son testler. Ayrıntı: [DURUM.md](DURUM.md), [prompt kayıt defteri](docs/prompts/prompt-log.md).

## Kurulum ve çalıştırma
Gerekenler: Flutter (3.47 ile geliştirildi), Android emülatör veya cihaz, bir Supabase projesi.

**1. Veritabanı** (Supabase SQL Editor, her dosya bir kez ve sırayla):
1. `supabase/migrations/0001` → `0016`
2. `supabase/seed.sql`
3. İsteğe bağlı güvenlik testi: `supabase/tests/rls_test.sql`. Sonuç bilerek hata kutusunda görünür; beklenen `160 geçti, 0 kaldı`.

**2. Supabase ayarları**
- Authentication: "Confirm email" kapalı, en az şifre uzunluğu 8.
- Redirect URL listesine `roundzero://reset` eklenir.
- Edge Functions: `supabase/functions/delete-account` yüklenir (hesap silme).

**3. Uygulama**

`env.example.json` dosyasını `env.json` adıyla kopyalayıp proje adresini ve publishable (anon) anahtarını yazın. `service_role` anahtarını yazmayın.

```powershell
flutter pub get
```

```powershell
flutter run --dart-define-from-file=env.json
```

**Testler**

```powershell
flutter test
```

## Okuma sırası
| # | Doküman | İçerik |
|---|---|---|
| 00 | [AI çalışma kuralları](docs/00-ai-working-rules.md) | Her prompt'a eklenen kurallar |
| 01 | [Proje özeti](docs/01-project-overview.md) | Roller, örnek senaryo, kapsam |
| 02 | [Gereksinimler](docs/02-functional-requirements.md) | FR, BR, NFR |
| 03 | [Teknik mimari](docs/03-technical-architecture.md) | Katmanlar, paketler |
| 04 | [Veritabanı](docs/04-database-design.md) | 26 tablo |
| 05 | [UI/UX](docs/05-ui-ux-guidelines.md) | 31 ekran (29 tamamlandı) |
| 06 | [Kimlik ve yetki](docs/06-authentication-authorization.md) | Rol matrisi, RLS |
| 07 | [İzlenebilirlik](docs/07-traceability-matrix.md) | Gereksinim → test |
| 08 | [Test planı](docs/08-test-plan.md) | Senaryolar |
| 09 | [Ekran akışı](docs/09-screen-flow.md) | Role göre akış, go_router yapısı |

Modüller: [docs/modules](docs/modules) · Prompt'lar: [docs/prompts](docs/prompts) · [Prompt kayıt defteri](docs/prompts/prompt-log.md)

## PDD döngüsü
1. Modül dokümanını oku; eksik varsa **önce dokümanı** güncelle.
2. Prompt'u listelenen dokümanlarla birlikte yapay zekâya ver.
3. Kodu incele, kabul kriterlerine göre test et.
4. Prompt log'a yaz.
5. Kod ve doküman uyuşmuyorsa eşitle.
