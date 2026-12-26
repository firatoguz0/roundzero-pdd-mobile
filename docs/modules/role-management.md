# Modül: Takım, Davet ve Rol Yönetimi

## 1. Amaç ve kapsam
Self-servis takım, davet kodu, üyelik ve rol. (FR-05…08, FR-34)
**Kapsam dışı:** uygulama içi yönetici paneli, yeni rol veya izin tanımlama, uygulamanın kendisinin mesaj göndermesi.

## 2. Veri modelleri
| Model | Alanlar |
|---|---|
| `Team` | id, name, createdBy?, createdAt |
| `TeamMember` | id, teamId, userId, roleCode, fullName, discipline?, isFighter, status, joinedAt, leftAt? |
| `TeamInvite` | id, teamId, roleCode, code, expiresAt, maxUses, usedCount, revokedAt? |
| `TeamRole` (enum) | `head_coach`, `assistant_coach`, `physio_sc`, `fighter` |
| `Permission` | module, action |

## 3. Veritabanı tabloları
`teams`, `team_members`, `team_invites`, `roles`, `permissions`, `role_permissions`

## 4. Ekranlar
| Ekran | Davranış | Boş / hata |
|---|---|---|
| S05 Takım kur / katıl | Kod alanı (10 karakter, büyük harfe çevrilir) + "Takıma katıl"; veya takım adı + "Takım kur" | Geçersiz kod alanın altında yazılır |
| S10 Takım ve üyeler | Üyeler role göre gruplu. Dövüşçü yalnız ekibi ve kendini görür | "Henüz üye yok, davet kodu üret" |
| S11 Üye detayı | Ekip rolü, Branş Antrenöründe branş (Striking, Güreş, BJJ), "Takımdan çıkar" (onaylı) | Hata mesajı + Tekrar dene |
| S12 Davet kodları | Rol, süre (1–30 gün), kullanım sayısı (1–50) → kod; iptal; **Kopyala**, **Paylaş** | "Aktif davet kodu yok" |

- **Kopyala:** kodu panoya alır, "Kopyalandı" gösterir.
- **Paylaş:** `share_plus` ile paylaşım menüsü. Metin: "RoundZero'da {takım adı} takımına {rol} olarak davetlisin. Davet kodun: {kod} (son kullanma: {tarih})."
- **Takım seçici** ana sayfanın üstündedir; aktif takım adı ve rol yazar.

## 5. Kullanıcı işlemleri ve iş kuralları
- BR-01, 02, 03, 09.
- Takımı kuran Baş Antrenör olur.
- Son aktif üye ayrılınca: takımda başka kimse olmadıysa takım silinir, eski üyeler varsa takım kalır ve davet kodları iptal edilir (`0010`).
- Bir kişi yalnız bir takımda Baş Antrenör olabilir: zaten Baş Antrenör olan ikinci takım kuramaz (S05'te "Takım kur" gösterilmez) ve ikinci takımda Baş Antrenör yapılamaz. Başka takımda branş antrenörü veya fizyo olabilir.
- Kondisyoner rolü veya branşı yoktur; o antrenmanları Baş Antrenör planlar (karar 25.12.2026).
- Dövüşçü ↔ ekip rolü dönüşümü yoktur: çıkarılır, yeni kodla davet edilir.
- Ayrılan veya çıkarılan kişi yalnız sonradan üretilen kodla dönebilir (`0026`).
- Aynı kişi bir takımda Baş Antrenör, diğerinde Branş Antrenörü olabilir; dövüşçü üyeliği tektir.
- Çıkarılan üyenin verisi takımda saklanır ama ona gösterilmez.
- Takım değişince önbellek temizlenir, ana sayfaya dönülür.

## 6. Backend iletişimi
| İşlem | Çağrı |
|---|---|
| Takım kur / katıl | `rpc('create_team', {p_name})` / `rpc('join_team', {p_code})` |
| Davet üret / iptal | `rpc('create_invite', {p_team, p_role, p_days, p_max_uses})` / `rpc('revoke_invite', {p_invite})` |
| Rol değiştir / çıkar | `rpc('manage_member', {p_member, p_role, p_discipline, p_remove})` |
| Ayrıl | `rpc('leave_team', {p_team})` |
| Üye telefonları | `rpc('team_phones', {p_team})` |
| Üye listesi | `from('team_members').select('*, roles(code,name), profiles(full_name)').eq('team_id', t).eq('status','active')` |
| Kod listesi | `from('team_invites').select().eq('team_id', t)` |

Üyelik ve davet tablolarına doğrudan yazma yoktur.

## 7. Kimlik ve yetki
| İşlem | B | A | F | D |
|---|---|---|---|---|
| Takım ve üyeleri görme | ✓ | ✓ | ✓ | yalnız ekip |
| Davet kodu | ✓ | – | – | – |
| Rol değiştirme, çıkarma | ✓ | – | – | – |

`permissionsProvider` aktif roldeki izinleri çeker; `can('invites','create')` butonları belirler. Asıl kontrol RLS ve RPC'lerdedir.

## 8. Validasyon ve hata yönetimi
| Durum | Kod | Mesaj |
|---|---|---|
| Takım adı 2–60 karakter değil | 23514 | "Takım adı 2–60 karakter olmalı" |
| Geçersiz, süresi dolmuş, tükenmiş kod | P0002 | "Kod geçersiz veya süresi dolmuş" |
| Zaten üye veya başka takımda dövüşçü | 23505 | "Zaten bu takımdasın ya da başka bir takımda dövüşçüsün" |
| Zaten Baş Antrenör olan takım kurarsa | 23505 | "Zaten bir takımda Baş Antrenörsün" |
| Başka takımın Baş Antrenörü yükseltilirse | 23505 | "Bu kişi başka bir takımda Baş Antrenör" |
| Son Baş Antrenör | 23514 | "Önce başka bir Baş Antrenör ata" |
| Yetkisiz işlem | 42501 | "Bu işlem için yetkin yok" |

## 9. Diğer modüllerle ilişki
`user-management` (profil), `notification` (yeni üye), `dashboard` (takım seçici); tüm modüller aktif `team_id` değerine bağlıdır.

## 10. Test senaryoları
- Süresi dolmuş, iptal edilmiş, tükenmiş kod reddedilir.
- Tek kullanımlık kodu iki kişi aynı anda kullanırsa yalnız biri girer.
- Branş antrenörü davet üretemez.
- Son Baş Antrenör çıkarılamaz.
- Takım A, takım B'nin hiçbir kaydını göremez.
- A'da Baş Antrenör, B'de Branş Antrenörü olan kişi B'de davet üretemez.
- İkinci dövüşçü üyeliği reddedilir ve kodun kullanım sayısı artmaz.
- Çıkarılan üye 0 satır görür.

## 11. Kodlama ve mimari
Ortak kurallar: [00](../00-ai-working-rules.md), [03](../03-technical-architecture.md).
`TeamRepository`, `InviteRepository`; `membershipsProvider`, `activeTeamProvider`, `permissionsProvider`; ekranlar `lib/screens/team/`.
