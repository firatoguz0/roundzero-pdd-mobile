# Modül: Bildirim

## 1. Amaç ve kapsam
Önemli olayları ilgili role uygulama içinde iletmek. (FR-30)
**Kapsam dışı:** push bildirimi, e-posta/SMS, bildirim tercihleri.

## 2. Veri modelleri
`AppNotification`: id, userId, teamId?, type, title, body?, relatedId?, readAt?, createdAt
(Flutter'ın `Notification` sınıfıyla karışmasın diye bu ad kullanılır.)

## 3. Veritabanı tabloları
`notifications`

## 4. Ekranlar (S09 + zil sayacı)
Yeniden eskiye liste, 20'şer; okunmamış vurgulu; her satırda takım adı; "Tümünü okundu yap".
Yükleniyor iskeleti; "Bildirim yok"; hata + Tekrar dene.
Sonraki 20 "Daha fazla göster" ile gelir; aşağı çekince liste yenilenir. Zil Ana Sayfa'nın üst çubuğundadır.

## 5. Kullanıcı işlemleri ve iş kuralları
- Satıra dokununca `read_at` yazılır, bildirimin takımı aktif yapılır ve ilgili ekran açılır.
- İşlemi yapan kişiye bildirim gitmez.
- Alt menüdeki bir ekrana gidilirse geri tuşu o bölümün listesine, bayrak (S28) ve analiz (S31) ekranlarında bildirim listesine döner.
- Kilo uyarısı o tartının kampındaki S19'u açar.

| Olay | Alıcı | Tür | Açılan ekran |
|---|---|---|---|
| Takıma yeni üye | Baş Antrenör | `team` | S10 |
| Kamp açıldı | Dövüşçü | `camp` | S17 |
| Antrenman eklendi | Dövüşçü | `training` | S23 |
| Sabah tartısı hedefin %2 üstünde | Baş Antrenör, Fizyo | `weight` | S19 |
| Ağrı bildirimi | Baş Antrenör, Fizyo | `pain` | S26 |
| Sakatlık kaydı | Baş Antrenör, Fizyo | `injury` | S27 |
| Kısıtlama bayrağı | Dövüşçü, Baş ve Branş Antrenörü | `restriction` | S28 |
| Analiz yayınlandı | Dövüşçü | `analysis` | S31 |

## 6. Backend iletişimi
İstemci bildirim ekleyemez; `security definer` tetikleyiciler üretir. Aşağıda örnek verilmiştir; diğer olayların tetikleyicileri adım 2'de aynı kalıpla yazılır.

```sql
create or replace function public.notify_roles(
  p_team uuid, p_roles text[], p_type text, p_title text, p_body text, p_related uuid)
returns void language sql security definer set search_path = '' as $$
  insert into public.notifications (user_id, team_id, type, title, body, related_id)
  select m.user_id, p_team, p_type, p_title, p_body, p_related
  from public.team_members m join public.roles r on r.id = m.role_id
  where m.team_id = p_team and m.status = 'active' and r.code = any(p_roles)
    and m.user_id is distinct from auth.uid();
$$;
revoke execute on function public.notify_roles(uuid,text[],text,text,text,uuid)
  from public, anon, authenticated;

create or replace function public.notify_pain()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  perform public.notify_roles(new.team_id, array['head_coach','physio_sc'],
    'pain', 'Yeni ağrı bildirimi', 'Ağrı: ' || new.pain_level || '/10', new.id);
  return new;
end $$;
create trigger pain_notify after insert on public.pain_reports
  for each row execute function public.notify_pain();
```
Canlı güncelleme: `alter publication supabase_realtime add table public.notifications;`

Canlı güncelleme: `alter publication supabase_realtime add table public.notifications;`

| İşlem | Çağrı |
|---|---|
| Liste | `from('notifications').select().order('created_at', ascending: false).range(...)` |
| Sayaç | `stream(primaryKey: ['id'])` (Realtime); en yeni 100 kayıttaki okunmamışlar, 100 ve üstü "99+" |
| Okundu | `update({read_at})` |

## 7. Kimlik ve yetki
Herkes yalnız kendi bildirimini okur; takım bildirimi yalnız o takımda aktif üyeyken görünür (`nt_sel`) ve yalnız `read_at` alanını değiştirir (`nt_upd`). `notify_roles` istemciden çağrılamaz.

## 8. Validasyon ve hata yönetimi
Kullanıcı girişi yoktur. İlgili kayıt silinmiş veya artık erişilemiyorsa (rol değiştiği için dahil) "Bu kayıt artık görüntülenemiyor" gösterilir; takım değiştirilmez. Realtime bağlantısı koparsa ekran açılınca liste yeniden çekilir.

## 9. Diğer modüllerle ilişki
`role-management`, `fight-camp`, `training-sparring`, `weight-cut`, `injury`, `opponent-analysis`, `dashboard`.

## 10. Test senaryoları
- Her olay doğru rollere gider; Branş Antrenörü ağrı bildirimi almaz.
- Kullanıcı yalnız kendi bildirimlerini görür.
- `notify_roles` istemciden çağrılamaz.
- Başlık ve metin başka kullanıcı tarafından değiştirilemez.

## 11. Kodlama ve mimari
Ortak kurallar: [00](../00-ai-working-rules.md), [03](../03-technical-architecture.md).
`NotificationRepository`; `notificationsProvider`, `unreadCountProvider`; ekranlar `lib/screens/notifications/`.
