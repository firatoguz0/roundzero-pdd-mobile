# Prompt 03 — Kimlik Doğrulama (v3)

**Ekle:** `00`, `03`, `05`, `06`, `modules/user-management.md`

```text
Görev: S01–S04 ve oturum yönetimini geliştir.
- AuthRepository, authStateProvider, currentProfileProvider,
  membershipsProvider, activeTeamProvider, permissionsProvider.
- go_router redirect: oturum yok → /login; takım yok → /onboarding (S05);
  rolün erişemeyeceği rota → /home (05'teki tablo).
- Role göre alt menü (05).
- Kayıtta full_name ve health_consent gönder; rol gönderme.
- Şifre sıfırlama derin bağlantısı.
```

## Kabul kriterleri
- [ ] Kayıt → S05
- [ ] Rıza olmadan kayıt yok
- [ ] Oturum korunuyor
- [ ] Yetkisiz rota engelleniyor
