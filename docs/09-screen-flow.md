# 09 — Flutter Ekran Akışı

Ekran numaraları ve yetkiler [05 dokümanındadır](05-ui-ux-guidelines.md).

## 1. Açılış ve giriş
```mermaid
flowchart TD
  S01[S01 Splash] --> Q1{Oturum var mı?}
  Q1 -- Hayır --> S02[S02 Giriş]
  S02 --> S03[S03 Kayıt]
  S02 --> S04[S04 Şifre sıfırlama]
  S02 --> Q2
  S03 --> Q2
  Q1 -- Evet --> Q2{En az bir takımın var mı?}
  Q2 -- Hayır --> S05[S05 Takım kur / Koda katıl]
  Q2 -- Evet --> S06[S06 Ana sayfa, role göre]
  S05 --> S06
```

## 2. Alt menü
| Rol | 1 | 2 | 3 | 4 | 5 |
|---|---|---|---|---|---|
| Baş Antrenör | Ana `/home` | Dövüşçüler `/fighters` | Kamplar `/camps` | Takım `/team` | Profil `/profile` |
| Branş Antrenörü | Ana | Dövüşçüler | Sparring `/sparring` | Rakipler `/opponents` | Profil |
| Fizyoterapist | Ana | Dövüşçüler | Sağlık `/health` | Antrenman `/training` | Profil |
| Dövüşçü | Ana | Kilo `/weight` | Antrenman `/training` | Kamp `/camps` | Profil |

Alt menü aktif takımdaki role göre kurulur. Takım seçiciden takım değiştirilir; "Takım ekle" S05'i açar. Takımı kalmayan dövüşçü S05'ten "Geçmiş kayıtlarım" ile S32'yi açabilir.

Bildirim (S09) her rolde üst çubuktaki zilden, Ayarlar (S08) profilden açılır; takımsız kullanıcıda S05'teki "Ayarlar" bağlantısından (karar 20.12.2026).

## 3. Rol akışları

### Baş Antrenör
```mermaid
flowchart LR
  H[Ana sayfa] --> F[S14 Dövüşçüler] --> FD[S15 Detay] --> C[S17 Kamp]
  H --> CL[S16 Kamplar] --> CF[S18 Yeni kamp]
  CL --> C
  H -->|Rakipler düğmesi| OP[S29 Rakipler] --> OD[S30 Rakip detayı]
  H --> T[S10 Takım] --> INV[S12 Davet kodu]
  T --> M[S11 Üye / rol]
  C --> W[S19 Kilo]
  C --> TR[S22 Antrenman]
  FD -->|Antrenmanlar düğmesi| TR
  C --> SP[S24 Sparring]
  FD -->|Sparring düğmesi| SP
  C --> HE[S26 Sağlık]
  C --> AN[S31 Analiz]
  C --> R[S32 Rapor]
```

### Branş Antrenörü
```mermaid
flowchart LR
  H[Ana sayfa] --> B[S28 Bayraklar]
  H --> SP[S24 Sparring] --> SD[S25 Rauntlar]
  H --> OP[S29 Rakipler] --> OD[S30 Rakip detayı]
  H --> F[S14 Dövüşçüler] --> FD[S15 Detay] --> C[S17 Kamp] --> AN[S31 Raunt analizi]
```

### Fizyoterapist
```mermaid
flowchart LR
  H[Ana sayfa] --> HE[S26 Sağlık] --> ID[S27 Sakatlık] --> B[S28 Bayrak koy]
  H --> TR[S22 Antrenman] --> TD[S23 Detay, salt okunur]
  H --> F[S14 Dövüşçüler] --> FD[S15 Detay] --> C[S17 Kamp] --> W[S19 Kilo, salt okunur]
```

### Dövüşçü
```mermaid
flowchart LR
  H[Ana sayfa] --> D[S20 Günlük giriş]
  H --> PA[S21 Ağrı bildir]
  H --> HE[S26 Sağlığım]
  W[S19 Kilo sekmesi] --> D
  TR[S22 Antrenman] --> TD[S23 Tamamla + RPE]
  CL[S16 Kamp] --> C[S17 Detay]
  C --> SP[S24 Sparring, okur]
  C --> AN[S31 Analiz, okur]
  C --> OD[S30 Rakip, okur]
```

## 4. Olaydan olaya akış
```mermaid
sequenceDiagram
  participant D as Dövüşçü
  participant F as Fizyo
  participant A as Branş Antrenörü
  D->>F: S21 Ağrı bildirimi
  F->>F: S27 Sakatlık kaydı
  F->>A: S28 "Sparring Yasak" bayrağı
  F->>D: Bildirim
  A->>A: S25 Sparring açmayı dener, reddedilir
```

## 5. Flutter (go_router) yapısı
```
/                      S01
/login  /register  /forgot
/onboarding            S05
StatefulShellRoute     (role göre alt menü)
├── /home
├── /fighters → :id
├── /camps → edit, :id → :id/weight
├── /weight            (dövüşçü: aktif kamp; kamp yoksa tüm tartılar)
├── /training → :id
├── /sparring → :id
├── /health → injuries/:id, restrictions
├── /opponents → :id
├── /team → members/:id, invites
└── /profile
Alt menüsüz tam ekran: /daily, /pain/new, /notifications, /settings, /settings/password,
/reports, /fights/:id/analysis
```

Sayfa açan düğme `push`, sekme değiştiren `go` kullanır (`lib/core/router/back_navigation.dart`; `05` "Geri dönüş"). Alt menünün dışındaki ekranlardan sekmelerdeki ekranlara `push` yapılmaz: ikinci bir alt menü kurulur, uygulama çöker.

### Yönlendirme kuralları (sırayla)
1. Oturum yok → `/login` (kayıt ve şifre ekranları serbest).
2. Oturum var, takım yok → `/onboarding` (`/reports`, `/settings` ve `/settings/password` serbest).
3. Takım var ve giriş ekranındaysa → `/home`.
4. Rolün erişemediği rota → `/home`.

Notlar: `/camps/edit`, `/camps/:id`'den **önce** tanımlanır. Yönlendirme yalnız kullanıcı deneyimi içindir; güvenlik RLS'tedir.
