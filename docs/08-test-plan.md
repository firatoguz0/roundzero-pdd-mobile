# 08 — Test Planı

## Test verisi
Takım A: baş, branş, fizyo, dövüşçü1, dövüşçü2. Takım B: baş, dövüşçü3; A'nın fizyosu B'de branş antrenörü olarak ikinci üyelikte. Şifreler yalnız yerel test ayarında.

## Senaryolar
| ID | Senaryo | Beklenen |
|---|---|---|
| T-01 | Kayıt | Takım seçme ekranı |
| T-02 | Yanlış şifre | Hata, oturum yok |
| T-03 | Kapat-aç | Oturum korunur |
| T-04 | Profil güncelle | Kalıcı |
| T-05 | Takım kur, davet üret | Kuran Baş Antrenör |
| T-06 | Kodla katıl; süresi dolmuş kod | Doğru rol; ret |
| T-07 | Rol değiştir, üye çıkar | Etkili; son Baş Antrenör korunur |
| T-08 | Hesap sil | Kişisel veri silinir |
| T-09 | Kamp aç | Maç + kamp + hedef birlikte |
| T-10 | İkinci aktif kamp | Ret |
| T-11 | Sabah iki kez giriş | Tek satır |
| T-12 | Hedef üstü sabah kilosu | Uyarı ve bildirim |
| T-13 | Ağrı bildir | Baş Antrenör ve Fizyo alır |
| T-14 | Sparring Yasak koy | Sparring kaydı reddedilir |
| T-15 | RPE gir | Yük hesaplanır |
| T-16 | Yinelenen raunt no | Ret |
| T-17 | Taslak analiz | Dövüşçü göremez |
| T-18 | Bildirim oku | Sayaç azalır |
| T-19 | Maçı olan rakibi sil | Ret |
| T-20 | Ana sayfa ve rapor (4 rol) | Role uygun |
| T-21 | Tema, çıkış | Çalışır |
| T-22 | Takım değiştir | Veri ve alt menü değişir, karışma yok |
| T-23 | Dövüşçü takımdan ayrılır | Kendi geçmişini okur |
| T-24 | Kesmeli kamp aç (kesme kilosu, varsayılan bitişten 3 gün önce) | Hedefler kesme kilosuna iner, kesme günlerinde ara hedef yok |
| T-25 | Kesme dönemindeki hedef üstü sabah kilosu | Uyarı ve bildirim yok |
| T-26 | Resmi tartı gir (hedef altı / üstü) | "Tartıdan geçti" / "Kilo kaçırıldı: +x kg" |
| T-27 | Aynı dövüşçünün biten ve aktif kampının detayına gir | Her kampta yalnız kendi tarihlerindeki antrenman ve sparring; biten kampta ekleme düğmesi yok |
| T-28 | Dört rolle ve takımsız dövüşçüyle S32'de "PDF indir" | Uyarı çıkar; seçilen yere kaydedilir ve açılır; dosyada yalnız rolün gördüğü bölümler var; Türkçe harfler doğru |
| T-29 | Dövüşçü ileri tarihli, bitmiş ve geçen günün antrenmanını açar | İleri tarihlide form yok, ne zaman değerlendireceği yazar; diğer ikisi işaretlenir; işaretlenmeyen eski antrenman "İşaretlenmedi" görünür |
| T-30 | Baş Antrenör yeni antrenman formunda ve eski bir antrenmanı düzenlerken tarih seçer | Geçmiş günler seçilemez; eski antrenman kendi günüyle kaydedilir |
| T-31 | Baş Antrenör "Tamamlandı" işaretli antrenmanı açar | Plan formu ve iptal düğmesi yok, değiştirilemeyeceği yazar |
| T-32 | Aynı durum farklı ekranlarda açılır (hafif temas, kilo uyarısı, kaçırılan antrenman; iki tema) | Renk her yerde aynı anlamda, yazısı okunur (`05` "Renk dili") |
| T-33 | Baş ve Branş Antrenörü "Antrenman planla" formunu açar | "Tür" listesinde Sparring yok |
| T-34 | Antrenör yarına sparring ekler ve açar; rauntlu bir sparringin tarihini değiştirir | "Raunt ekle" yok, rauntların sparring günü girileceği yazar, kayıt düzenlenir; rauntlu kayıtta ileri günler seçilemez |
| T-35 | Ayarlar'dan şifre değiştir: önce yanlış, sonra doğru mevcut şifre; çıkıp yeni şifreyle gir | "Mevcut şifre hatalı"; değişti bildirimi; giriş başarılı |
| T-36 | Dört rolde dövüşçü detayı, kamp detayı ve ana sayfadaki düğmelerle sayfa açılır, geri okuna basılır | Her sayfada ok var ve gelinen sayfaya döner; kaydettikten sonra geri basınca forma dönülmez |
| T-37 | `01` örnek senaryosu baştan sona, dört hesapla gerçek sunucuda (`integration_test/scenario_test.dart`) | Her adım geçer; sonunda hesaplar ve takım silinir |

## Güvenlik testleri (zorunlu, arayüzsüz)
| ID | Deneme | Beklenen |
|---|---|---|
| SEC-01 | Oturumsuz select | Ret |
| SEC-02 | B takımı, A'nın kamp/kilo/rakip kayıtlarını okur | 0 satır |
| SEC-03 | A baş antrenörü, B dövüşçüsüne kamp açar | Ret |
| SEC-04 | dövüşçü1, dövüşçü2'nin tartısını okur/yazar | 0 satır / ret |
| SEC-05 | Dövüşçü `team_members` rolünü günceller | Ret |
| SEC-06 | Dövüşçü `create_invite` / `manage_member` çağırır | Ret |
| SEC-07 | Branş antrenörü injuries, pain, weight okur | 0 satır |
| SEC-08 | Branş antrenörü kamp günceller | 0 satır |
| SEC-09 | Fizyo tartı günceller | 0 satır |
| SEC-10 | Dövüşçü sparring veya sakatlık ekler | Ret |
| SEC-11 | Dövüşçü, takım arkadaşının `fighter_profiles` kaydını günceller | 0 satır |
| SEC-12 | Çıkarılan üye kamp okur | 0 satır |
| SEC-13 | İstemci bildirim ekler / `notify_roles` çağırır | Ret |
| SEC-24 | Fizyo, dövüşçü veya başka takımın Baş Antrenörü kampı değiştirir ya da iptal eder; eski sürümle kayıt | Ret |
| SEC-14 | İki takımlı kişi, A'da sahip olduğu yetkiyle B'de yetkisi olmayan işlemi dener | Ret |
| SEC-15 | Ayrılan dövüşçü eski kaydı günceller; taslak analizi okur | 0 satır |
| SEC-16 | Eski `version` ile güncelleme | PT409 |
| SEC-17 | İki takımlı antrenör kaydın `team_id` değerini değiştirir | Ret |
| SEC-18 | Sağlık verisi rızası olmadan (veya `false` ile) doğrudan hesap oluşturma | Ret (`23514`) |
| SEC-19 | Başkasının telefonu veya rıza zamanı `profiles` tablosundan okunur; `my_profile` çağrılır | Ret (`42501`); yalnız kendi satırı döner, oturumsuz ret |
| SEC-20 | Baş Antrenör ikinci takımda Baş Antrenör olur veya takım kurar; başka takımda branş antrenörü olur | Ret (`23505`); başarılı |
| SEC-21 | Telefonları Baş Antrenör, dövüşçü, başka takım ve çıkarılan üye okur | Baş Antrenör aktif üyeleri; dövüşçü ekibi ve kendini (diğer dövüşçüyü değil); 0 satır; 0 satır |
| SEC-22 | Hesap silinir: tek Baş Antrenör, verisi olan dövüşçü, takımın tek üyesi | Ret; dövüşçünün kayıtları da silinir; kimsenin olmadığı takım silinir, eski üyesi olan kalır ve kodu iptal olur |
| SEC-23 | Son kişi takımdan ayrılır | Eski üyesi olmayan takım silinir; olan kalır, davet kodu iptal olur |
| SEC-25 | Kesme kilosu başlangıçtan büyük, kesme tarihi kamp dışında veya yalnız biri dolu; kesme döneminde hedef üstü sabah tartısı | Ret (`23514`); bildirim yok (kesmeden önce var) |
| SEC-26 | Dövüşçü resmi tartı ekler/değiştirir/siler; branş antrenörü resmi tartıyı okur | Ret / 0 satır / 0 satır / 0 satır; Baş Antrenör ekler |
| SEC-27 | Fizyo antrenman ekler (her tür) veya değiştirir; antrenmanları okur; dövüşçü antrenmanın saatini değiştirir veya iptal eder | Ret / 0 satır; okur; ret |
| SEC-28 | Dövüşçü raunt değiştirir ya da sparring siler; fizyo sparring okur; yinelenen raunt no | 0 satır; ret |
| SEC-31 | Dövüşçünün biten kampıyla çakışan kamp açılır veya kamp tarihi çakışacak şekilde değiştirilir; iptal edilen kampla çakışan kamp açılır | Ret (`23P01`); başarılı |
| SEC-32 | Aynı dövüşçüde kesişen tarihlerde aynı seviyede ikinci bayrak açılır veya eskisi uzatılır; farklı seviye açılır; yetkisiz kullanıcı dener; eski çift bayrak bitirilir | Ret (`23P01`); başarılı; ret (`42501`); başarılı |
| SEC-33 | Branş antrenörü analizi düzenler ve yayınlar; eski sürümle kayıt, aynı raunt veya maça ikinci analiz; fizyo, başka takım ve başka dövüşçü okur; maçın dövüşçüsü taslağı ve yayını okur, yazmayı dener | Başarılı; ret (`PT409`, `23505`); 0 satır; taslak 0 satır, yayın görünür ve bildirim gider, yazma ret |
| SEC-34 | Sekiz bildirim olayı ayrı bir deneme takımında üretilir; kullanıcı başkasının bildirimini okur veya okundu yapar, başlığı değiştirir | Her olayda alıcı listesi tam tutar (işlemi yapana, başka dövüşçüye, çıkarılan üyeye gitmez; sakatlık metninde teşhis yok; taslak analizde bildirim yok); 0 satır; ret (`42501`) |
| SEC-35 | Kamp açılmadan girilen (`camp_id` boş) ve aralık dışındaki antrenman, sparring varken rapor view'ları okunur; fizyo, başka takım, oturumsuz | Yalnız aralıktakiler sayılır; fizyoda sparring 0 satır; 0 satır; ret (`42501`) |
| SEC-36 | Dövüşçü bitmemiş antrenmanı tamamlandı veya kaçırıldı yapar; yeni biten ve eski antrenmanı işaretler | Ret (`PT422`), kayıt değişmez; başarılı |
| SEC-37 | Baş ve Branş Antrenörü dünkü güne antrenman ekler veya planı geçmiş güne taşır; geçmiş antrenmanın başlığını ve aynı gün içinde saatini değiştirir; bugüne ekler | Ret (`PT400`); başarılı; başarılı |
| SEC-38 | Baş ve Branş Antrenörü işaretlenmiş antrenmanı değiştirir, iptal eder, siler; dövüşçü işaretini düzeltir; antrenör işaretlenmemiş eski antrenmanı yarına erteler | Ret (`PT423`); başarılı; başarılı |
| SEC-39 | Antrenör ileri tarihli sparringe raunt ekler veya raundunu değiştirir; dövüşçü aynısını dener; kaydı bugüne alıp raunt ekler; raundu olan kaydı yarına taşır, partnerini değiştirir | Ret (`PT422`); ret (`42501`); başarılı; ret (`PT423`); başarılı |
| SEC-40 | Süresi dolmuş, tükenmiş, iptal edilmiş veya olmayan kodla katılma; dövüşçü ikinci takıma katılır; geçerli kod | Ret (`P0002`); ret (`23505`), kod harcanmaz; başarılı |
| SEC-41 | Baş Antrenör rol değiştirir, üye çıkarır; tek Baş Antrenörün rolü değişir, çıkarılır veya ayrılır; dövüşçü ile ekip rolü arasında dönüşüm; ikinci Baş Antrenör atanınca ilkinin rolü değişir | Başarılı; ret (`23514`); ret (`23514`); başarılı, eski yetkisi biter |
| SEC-42 | Baş Antrenör maçı olan ve olmayan rakibi siler | Ret (`23503`); başarılı |
| SEC-43 | Fizyo sakatlığa "İyileşiyor" ve "İyileşti" güncellemesi yazar | Sakatlığın durumu değişir, öteki sakatlık değişmez |
| SEC-44 | Çıkarılan üye aynı kodla, sonra yeni üretilen kodla katılır | Ret (`P0002`), kod harcanmaz; başarılı |
| SEC-45 | Yasak konduktan sonra o günkü eski sparringin partneri değişir; başka kayıt yasaklı güne taşınır; yeni kayıt açılır | Başarılı; ret (`23514`); ret (`23514`) |
| SEC-46 | Takım dışındaki kişi yasaklı güne sparring, var olan kampla çakışan kamp eklemeyi dener | Yalnız yetki hatası (`42501`) |
| SEC-47 | Tartı günü ve ertesi günü hedef üstü sabah tartısı | Bildirim; bildirim yok |
| SEC-48 | Baş Antrenör ileri tarihli maça sonuç girer (fonksiyonla ve tabloya doğrudan); maç gününde girer | Reddedilir (23514); kaydedilir |
| SEC-30 | Baş Antrenör sakatlık kaydı açar, günceller veya güncelleme notu yazar; sakatlığı okur; bayrak koyar | Ret / 0 satır / ret; 1 satır; başarılı |
| SEC-29 | Güreş antrenörü vuruş, striking antrenörü güreş ve kuvvet antrenmanı planlar; Baş ve Branş Antrenörü sparring türünde antrenman planlar; Baş Antrenör kuvvet planlar; branşı "Kondisyon" yapmayı dener | Ret (kendi türünde kayıt açılır); ret (`23514`, eski sparring kaydı düzenlenir); başarılı; ret (`23514`) |

Örnek (SQL Editor):
```sql
begin;
set local role authenticated;
set local request.jwt.claims = '{"sub":"<dovuscu1-uuid>","role":"authenticated"}';
select count(*) from public.weight_logs where fighter_id = '<dovuscu2-uuid>'; -- 0
rollback;
```
