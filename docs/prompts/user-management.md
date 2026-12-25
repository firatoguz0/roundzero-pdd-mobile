# Prompt 04 — Takım, Davet ve Profil (v3)

**Ekle:** `00`, `04`, `05`, `06`, `modules/role-management.md`, `modules/user-management.md`

```text
Görev: S05, S07, S08, S10–S12'ü geliştir.
- TeamRepository, InviteRepository, ProfileRepository.
- Üyelik işlemleri yalnız RPC ile.
- Takım seçici ve "Takım ekle" (FR-34); takım değişince önbelleği temizle.
- S12'de Kopyala ve Paylaş (share_plus) butonları; paylaşım metni modül dokümanındaki gibi.
- delete-account Edge Function: kullanıcıyı JWT'den belirle (gövdeden kimlik alma),
  tek baş antrenör kuralını kontrol et, service_role yalnız sunucuda.
- Çıkış, ayrılma ve üyelik değişiminde önbelleği temizle.
- Yıkıcı işlemlerde onay; her ekranda loading/error/empty.
```

## Kabul kriterleri
- [x] Dört rol de takıma girebiliyor (yerel PostgreSQL 18'de denendi, 25.12.2026: üçü davet koduyla, Baş Antrenör takım kurarak)
- [x] Geçersiz kod anlaşılır hata veriyor (team_onboarding_test)
- [x] Son Baş Antrenör korunuyor (silme: SEC-22; ayrılma ve rol: arayüz testleri)
- [x] Hesap silme çalışıyor (emülatör, SEC-22)
