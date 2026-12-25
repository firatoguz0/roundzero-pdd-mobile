# Modül: Kimlik ve Profil

## 1. Amaç ve kapsam
Kayıt, giriş, oturum, profil ve hesap silme. (FR-01…04, FR-10, FR-33)
**Kapsam dışı:** sosyal medya ile giriş, telefonla giriş, profil fotoğrafı yükleme.

## 2. Veri modelleri (`lib/models/`)
| Model | Alanlar |
|---|---|
| `Profile` | id, fullName, phone?, avatarUrl?, healthConsentAt?, createdAt |
| `FighterProfile` | userId, nickname?, weightClassId?, heightCm?, reachCm?, stance?, wins, losses, draws |
| `WeightClass` | id, name, limitKg |

## 3. Veritabanı tabloları
`profiles`, `fighter_profiles`, `weight_classes` (+ Supabase `auth.users`)

## 4. Ekranlar
| Ekran | Davranış | Durumlar |
|---|---|---|
| S01 Açılış | Koyu zeminde logo. Oturum → profil → üyelik; takım yoksa S05 | Yükleniyor göstergesi; ağ hatasında "Tekrar dene" |
| S02 Giriş | Üstte logo; e-posta, şifre; "Giriş yap", "Kayıt ol", "Şifremi unuttum" | Gönderirken buton kilitli |
| S03 Kayıt | Ad soyad, e-posta, şifre (2 kez), açık rıza kutusu (işaretsiz gelir, zorunlu) | Hatalar alanın altında |
| S04 Şifre sıfırlama | E-posta gir; bağlantı gelince yeni şifre belirle | Her durumda aynı "E-posta gönderildi" mesajı |
| S07 Profil | Ad, telefon; dövüşçüde sıklet, boy, reach, duruş, rekor | İskelet, hata, kaydedildi bildirimi |
| S08 Ayarlar | Tema, şifre değiştir (mevcut şifre, yeni şifre 2 kez), çıkış, takımdan ayrıl, hesabı sil (iki adımlı onay) | İşlem sürerken butonlar kilitli |

## 5. Kullanıcı işlemleri ve iş kuralları
- Kayıtta açık rıza zorunlu; zamanı `health_consent_at` alanına yazılır. Zorunluluk yalnız arayüzde değil veritabanındadır: `handle_new_user` rıza `true` değilse hesabı oluşturmaz (migration `0005`).
- Profil satırını `handle_new_user` tetikleyicisi oluşturur; istemci ekleyemez.
- Kullanıcı yalnız kendi `full_name`, `phone`, `avatar_url` alanlarını değiştirir.
- Rıza zamanını yalnız kişinin kendisi görür. Telefon isteğe bağlıdır; yazılırsa aynı takımın aktif üyeleri görür (`team_phones`, migration `0008`).
- Üyesi olan bir takımın tek Baş Antrenörü hesabını silemez.
- Şifre değiştirirken mevcut şifre sorulur: açık kalan telefonu eline alan biri hesabı ele geçiremesin. Mevcut şifre yeniden girişle doğrulanır, Supabase değişiklikten sonra diğer cihazların oturumlarını kapatır (karar 25.12.2026).
- Çıkışta tüm provider önbelleği temizlenir.
- Tema seçimi cihazda saklanır.

## 6. Backend iletişimi
| İşlem | Çağrı |
|---|---|
| Kayıt | `auth.signUp(email, password, data: {full_name, health_consent: true})` |
| Giriş / çıkış | `auth.signInWithPassword` / `auth.signOut` |
| Şifre sıfırlama | `auth.resetPasswordForEmail(email, redirectTo: 'roundzero://reset')`, sonra `auth.updateUser` |
| Şifre değiştirme | `auth.signInWithPassword` (mevcut şifre), sonra `auth.updateUser(password, currentPassword)` |
| Kendi profilini okuma | `rpc('my_profile')` (telefon ve rıza zamanı yalnız buradan gelir) |
| Profil güncelleme | `from('profiles').update().eq('id', uid)` |
| Dövüşçü bilgisi | `from('fighter_profiles').select/update().eq('user_id', uid)` |
| Sıklet listesi | `from('weight_classes').select()` |
| Hesap silme | `functions.invoke('delete-account')` |

Oturum `supabase_flutter` için özel depolama sınıfıyla `flutter_secure_storage` içinde tutulur (NFR-05).

## 7. Kimlik ve yetki
Supabase Auth (e-posta/şifre, JWT). RLS: `profiles_sel`, `profiles_upd`, `fp_sel`, `fp_upd`. `delete-account` kullanıcıyı JWT'den belirler; `service_role` yalnız sunucuda durur.

## 8. Validasyon ve hata yönetimi
| Alan / durum | Kural veya mesaj |
|---|---|
| E-posta | Biçim kontrolü |
| Şifre | En az 8 karakter, en az bir harf (a–z) ve bir rakam, yaygın şifre olamaz; iki alan eşleşmeli. Harf/rakam kuralı Supabase panelinde de açıktır; yaygın şifre listesi yalnız uygulamadadır |
| Ad soyad | 2–80 karakter |
| Telefon | İsteğe bağlı; yazılırsa 10–15 rakam (başta `+`, arada boşluk olabilir) |
| Boy / reach | 120–230 cm / 120–250 cm |
| Yanlış giriş | "E-posta veya şifre hatalı" (hesabın varlığı belli edilmez) |
| Şifre değiştirirken mevcut şifre yanlış | "Mevcut şifre hatalı." (şifre değişmez, oturum açık kalır) |
| Yeni şifre eskisiyle aynı | "Yeni şifre eskisinden farklı olmalı." |
| Ağ yok | "Bağlantı yok" + Tekrar dene; form korunur |
| Oturum süresi doldu | S02'ye yönlendirilir |

## 9. Diğer modüllerle ilişki
`role-management` (üyelik ve rol), `fight-camp` (sportif bilgiler), tüm modüller (kimlik).

## 10. Test senaryoları
- Rıza işaretlenmeden kayıt olunmaz.
- Mevcut şifre yanlışsa şifre değişmez; doğruysa yeni şifreyle girilir (T-35).
- Uygulama yeniden açılınca oturum korunur.
- Hesap silinince kişisel kayıtlar kalmaz.
- Üyeli takımın tek Baş Antrenörü hesabını silemez.
- Kullanıcı başkasının profilini güncelleyemez.

## 11. Kodlama ve mimari
Ortak kurallar: [00](../00-ai-working-rules.md), [03](../03-technical-architecture.md).
`AuthRepository`, `ProfileRepository`; `authStateProvider`, `currentProfileProvider`; ekranlar `lib/screens/auth/`, `lib/screens/profile/`.
