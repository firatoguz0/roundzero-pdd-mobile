# 06 — Kimlik Doğrulama ve Yetkilendirme

## Kimlik doğrulama ve takıma giriş
- Supabase Auth, e-posta + şifre (en az 8 karakter, en az bir harf ve bir rakam; yaygın şifreler uygulamada reddedilir). Kayıtta sağlık verisi için açık rıza onayı alınır.
- Kayıt sırasında rol seçilmez. Takımsız kullanıcı S05'te iki yoldan birini seçer:
  - **Takım kur** → `create_team` → Baş Antrenör olur.
  - **Koda katıl** → `join_team` → rol, davet kodunun rolüdür.
- Takımı olan kullanıcı takım seçiciden "Takım ekle" ile başka takım kurabilir veya katılabilir.
- Davet kodu: 10 karakter, süreli, kullanım sınırlı, iptal edilebilir. Baş Antrenör kodu üretilemez; başka bir üyeyi Baş Antrenör yapmak üye yönetiminden olur.
- Platform sabitlerini (sıklet, sakatlık bölgesi, rol, izin) sistem sahibi Supabase panelinden yönetir; uygulamada bunun için rol yoktur.

## Yetkilendirme katmanları
| Katman | Görev | Güvenlik sayılır mı |
|---|---|---|
| Menü/buton gizleme | Kullanıcı deneyimi | Hayır |
| `go_router` yönlendirme | Ekran erişimi | Hayır |
| PostgreSQL RLS + grant + RPC | Gerçek kontrol | **Evet** |

Her istekte üç soru: **Takım** (bu kaydın takımında üye miyim?), **izin** (o takımdaki rolüm bu işlemi yapabilir mi?), **sahiplik** (dövüşçüysem kayıt benim mi?).

Uygulamadaki takım seçici yalnız görünümdür; veritabanı her satırda üyeliği ayrıca denetler.

**Kendi geçmişi:** Dövüşçü, takımdan ayrılsa da kendi kayıtlarını okur (yazamaz). Yayınlanmamış analiz yine görünmez.

## Rol–izin matrisi (C R U D, – = erişim yok)
| Modül | Baş Antrenör | Branş Antrenörü | Fizyoterapist | Dövüşçü |
|---|---|---|---|---|
| team | RU | R | R | R |
| members | RUD | R | R | R (yalnız ekip) |
| invites | CRUD | – | – | – |
| fighters | RU | R | R | RU (kendi) |
| opponents | CRUD | CRU | – | R (kendi maçı) |
| fights | CRUD | R | R | R |
| camps (hedefler dahil) | CRUD | R | R | R |
| weight | CRUD | – | R | CRUD |
| checkins | CRUD | – | R | CRU |
| pain | RU | – | RU | CR |
| injuries | R | – | CRU | R |
| restrictions (bayrak) | CRU | R | CRU | R |
| training | CRUD | CRU (yalnız kendi branşı) | R | RU (durum, RPE, not) |
| sparring | CRUD | CRUD | – | R |
| analyses | CRUD | CRU | – | R (yayınlanmış) |
| reports | R | R | R | R |

Rapor bölümleri alttaki tabloların iznine uyar (Branş Antrenörü raporda kilo göremez).

## İzin seed'i
```sql
insert into public.permissions (module, action)
select m, a
from unnest(array['team','members','invites','fighters','opponents','fights','camps','weight',
  'checkins','pain','injuries','restrictions','training','sparring','analyses','reports']) m
cross join unnest(array['create','read','update','delete']) a;

with matrix(role_code, module, actions) as (values
  ('head_coach','team','RU'), ('head_coach','members','RUD'), ('head_coach','invites','CRUD'),
  ('head_coach','fighters','RU'), ('head_coach','opponents','CRUD'), ('head_coach','fights','CRUD'),
  ('head_coach','camps','CRUD'), ('head_coach','weight','CRUD'), ('head_coach','checkins','CRUD'),
  ('head_coach','pain','RU'), ('head_coach','injuries','R'), ('head_coach','restrictions','CRU'),
  ('head_coach','training','CRUD'), ('head_coach','sparring','CRUD'), ('head_coach','analyses','CRUD'),
  ('head_coach','reports','R'),
  ('assistant_coach','team','R'), ('assistant_coach','members','R'), ('assistant_coach','fighters','R'),
  ('assistant_coach','opponents','CRU'), ('assistant_coach','fights','R'), ('assistant_coach','camps','R'),
  ('assistant_coach','restrictions','R'), ('assistant_coach','training','CRU'),
  ('assistant_coach','sparring','CRUD'), ('assistant_coach','analyses','CRU'), ('assistant_coach','reports','R'),
  ('physio_sc','team','R'), ('physio_sc','members','R'), ('physio_sc','fighters','R'),
  ('physio_sc','fights','R'), ('physio_sc','camps','R'), ('physio_sc','weight','R'),
  ('physio_sc','checkins','R'), ('physio_sc','pain','RU'), ('physio_sc','injuries','CRU'),
  ('physio_sc','restrictions','CRU'), ('physio_sc','training','R'), ('physio_sc','reports','R'),
  ('fighter','team','R'), ('fighter','members','R'), ('fighter','fighters','RU'),
  ('fighter','opponents','R'), ('fighter','fights','R'), ('fighter','camps','R'),
  ('fighter','weight','CRUD'), ('fighter','checkins','CRU'), ('fighter','pain','CR'),
  ('fighter','injuries','R'), ('fighter','restrictions','R'), ('fighter','training','RU'),
  ('fighter','sparring','R'), ('fighter','analyses','R'), ('fighter','reports','R')
)
insert into public.role_permissions (role_id, permission_id)
select r.id, p.id
from matrix x
join public.roles r on r.code = x.role_code
join public.permissions p on p.module = x.module
 and position(upper(left(p.action,1)) in x.actions) > 0;
```

## RLS (`supabase/migrations/0002_rls.sql`)

### Yardımcı fonksiyonlar
```sql
create or replace function public.my_role(p_team uuid)
returns text language sql stable security definer set search_path = '' as $$
  select r.code from public.team_members m join public.roles r on r.id = m.role_id
  where m.user_id = auth.uid() and m.team_id = p_team and m.status = 'active';
$$;

create or replace function public.has_permission(p_team uuid, p_module text, p_action text)
returns boolean language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.team_members m
    join public.role_permissions rp on rp.role_id = m.role_id
    join public.permissions pe on pe.id = rp.permission_id
    where m.user_id = auth.uid() and m.team_id = p_team and m.status = 'active'
      and pe.module = p_module and pe.action = p_action);
$$;

create or replace function public.is_team_fighter(p_team uuid, p_user uuid)
returns boolean language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.team_members m join public.roles r on r.id = m.role_id
    where m.team_id = p_team and m.user_id = p_user and m.status = 'active' and r.code = 'fighter');
$$;

create or replace function public.can_access(p_team uuid, p_fighter uuid)
returns boolean language sql stable security definer set search_path = '' as $$
  select coalesce(
    public.my_role(p_team) is not null
    and public.is_team_fighter(p_team, p_fighter)
    and (public.my_role(p_team) <> 'fighter' or p_fighter = auth.uid()),
    false);
$$;
```

### RLS'i her tabloda aç
```sql
do $$
declare t text;
begin
  for t in select tablename from pg_tables where schemaname = 'public' loop
    execute format('alter table public.%I enable row level security', t);
    execute format('revoke all on public.%I from anon', t);
  end loop;
end $$;
```

### Sistem, hesap ve takım tabloları
```sql
create policy roles_read on public.roles for select to authenticated using (true);
create policy perms_read on public.permissions for select to authenticated using (true);
create policy rp_read on public.role_permissions for select to authenticated using (true);
create policy wc_read on public.weight_classes for select to authenticated using (true);
create policy ic_read on public.injury_categories for select to authenticated using (true);

create policy tm_sel on public.team_members for select to authenticated using (
  user_id = auth.uid()
  or (public.my_role(team_id) is not null and (
        public.my_role(team_id) <> 'fighter' or not is_fighter)));
revoke insert, update, delete on public.team_members from authenticated;  -- yalnız RPC

-- Alt sorgu team_members RLS'inden geçer
create policy profiles_sel on public.profiles for select to authenticated using (
  id = auth.uid() or exists (select 1 from public.team_members m where m.user_id = profiles.id));
create policy profiles_upd on public.profiles for update to authenticated
  using (id = auth.uid()) with check (id = auth.uid());
revoke insert, update, delete on public.profiles from authenticated;
grant update (full_name, phone, avatar_url) on public.profiles to authenticated;

create policy fp_sel on public.fighter_profiles for select to authenticated using (
  user_id = auth.uid()
  or exists (select 1 from public.team_members m
             where m.user_id = fighter_profiles.user_id and m.status = 'active' and m.is_fighter
               and public.my_role(m.team_id) <> 'fighter'
               and public.has_permission(m.team_id,'fighters','read')));
create policy fp_upd on public.fighter_profiles for update to authenticated using (
  user_id = auth.uid()
  or exists (select 1 from public.team_members m
             where m.user_id = fighter_profiles.user_id and m.status = 'active' and m.is_fighter
               and public.my_role(m.team_id) <> 'fighter'
               and public.has_permission(m.team_id,'fighters','update')));
revoke insert, delete on public.fighter_profiles from authenticated;

-- Eski üyeler de takım adını görür (geçmiş kayıtlar için)
create policy teams_sel on public.teams for select to authenticated using (
  exists (select 1 from public.team_members m where m.team_id = teams.id and m.user_id = auth.uid()));
create policy teams_upd on public.teams for update to authenticated
  using (public.has_permission(id,'team','update'))
  with check (public.has_permission(id,'team','update'));
revoke insert, update, delete on public.teams from authenticated;
grant update (name) on public.teams to authenticated;

create policy inv_sel on public.team_invites for select to authenticated
  using (public.has_permission(team_id,'invites','read'));
revoke insert, update, delete on public.team_invites from authenticated;  -- yalnız RPC
```

### Dövüşçüye bağlı tablolar (ortak kalıp)
```sql
do $$
declare m record;
begin
  for m in select * from (values
    ('fights','fights'), ('fight_camps','camps'), ('weight_logs','weight'),
    ('daily_checkins','checkins'), ('pain_reports','pain'), ('injuries','injuries'),
    ('training_restrictions','restrictions'), ('training_sessions','training'),
    ('sparring_sessions','sparring')
  ) as v(tbl, module)
  loop
    execute format($f$create policy %1$s_sel on public.%1$I for select to authenticated
      using (public.has_permission(team_id,%2$L,'read') and public.can_access(team_id, fighter_id))$f$, m.tbl, m.module);
    execute format($f$create policy %1$s_ins on public.%1$I for insert to authenticated
      with check (public.has_permission(team_id,%2$L,'create') and public.can_access(team_id, fighter_id))$f$, m.tbl, m.module);
    execute format($f$create policy %1$s_upd on public.%1$I for update to authenticated
      using (public.has_permission(team_id,%2$L,'update') and public.can_access(team_id, fighter_id))
      with check (public.has_permission(team_id,%2$L,'update') and public.can_access(team_id, fighter_id))$f$, m.tbl, m.module);
    execute format($f$create policy %1$s_del on public.%1$I for delete to authenticated
      using (public.has_permission(team_id,%2$L,'delete') and public.can_access(team_id, fighter_id))$f$, m.tbl, m.module);
    -- kendi geçmişi: takımdan ayrılsa da okur
    execute format($f$create policy %1$s_own on public.%1$I for select to authenticated
      using (fighter_id = auth.uid())$f$, m.tbl);
  end loop;
end $$;

-- Fizyoterapistin antrenmanda yazma izni yoktur, yalnız okur (0018).
-- Branş antrenörü yalnız kendi branşının antrenmanını yazar (0013).
-- coach_can_plan'in geçerli hali: supabase/migrations/0023_coach_no_sparring_plan.sql
create policy ts_coach_ins on public.training_sessions as restrictive for insert to authenticated
  with check (public.my_role(team_id) <> 'assistant_coach' or public.coach_can_plan(team_id, type));
create policy ts_coach_upd on public.training_sessions as restrictive for update to authenticated
  using (public.my_role(team_id) <> 'assistant_coach' or public.coach_can_plan(team_id, type))
  with check (public.my_role(team_id) <> 'assistant_coach' or public.coach_can_plan(team_id, type));

-- Resmi tartıyı yalnız Baş Antrenör yazar, düzeltir, siler (0012, BR-13).
-- Dövüşçü kendi resmi tartısını okur ama değiştiremez.
create policy wl_weighin_ins on public.weight_logs as restrictive for insert to authenticated
  with check (period <> 'weigh_in' or public.my_role(team_id) = 'head_coach');
create policy wl_weighin_upd on public.weight_logs as restrictive for update to authenticated
  using (period <> 'weigh_in' or public.my_role(team_id) = 'head_coach')
  with check (period <> 'weigh_in' or public.my_role(team_id) = 'head_coach');
create policy wl_weighin_del on public.weight_logs as restrictive for delete to authenticated
  using (period <> 'weigh_in' or public.my_role(team_id) = 'head_coach');
```

### Rakip, alt tablolar, bildirim
```sql
create policy opp_sel on public.opponents for select to authenticated using (
  (public.has_permission(team_id,'opponents','read') and public.my_role(team_id) <> 'fighter')
  or exists (select 1 from public.fights f where f.opponent_id = opponents.id and f.fighter_id = auth.uid()));
create policy opp_ins on public.opponents for insert to authenticated
  with check (public.has_permission(team_id,'opponents','create'));
create policy opp_upd on public.opponents for update to authenticated
  using (public.has_permission(team_id,'opponents','update'))
  with check (public.has_permission(team_id,'opponents','update'));
create policy opp_del on public.opponents for delete to authenticated
  using (public.has_permission(team_id,'opponents','delete'));

-- Alt tablolar: izin, üst kaydın takımından gelir
create policy wt_sel on public.weight_targets for select to authenticated
  using (exists (select 1 from public.fight_camps c where c.id = camp_id
         and (c.fighter_id = auth.uid() or public.has_permission(c.team_id,'camps','read'))));
create policy wt_write on public.weight_targets for all to authenticated
  using (exists (select 1 from public.fight_camps c where c.id = camp_id
         and public.has_permission(c.team_id,'camps','update')))
  with check (exists (select 1 from public.fight_camps c where c.id = camp_id
         and public.has_permission(c.team_id,'camps','update')));

create policy sr_sel on public.sparring_rounds for select to authenticated
  using (exists (select 1 from public.sparring_sessions s where s.id = sparring_id
         and (s.fighter_id = auth.uid() or public.has_permission(s.team_id,'sparring','read'))));
create policy sr_write on public.sparring_rounds for all to authenticated
  using (exists (select 1 from public.sparring_sessions s where s.id = sparring_id
         and public.has_permission(s.team_id,'sparring','update')))
  with check (exists (select 1 from public.sparring_sessions s where s.id = sparring_id
         and public.has_permission(s.team_id,'sparring','update')));

create policy iu_sel on public.injury_updates for select to authenticated
  using (exists (select 1 from public.injuries i where i.id = injury_id
         and (i.fighter_id = auth.uid() or public.has_permission(i.team_id,'injuries','read'))));
create policy iu_ins on public.injury_updates for insert to authenticated
  with check (author_id = auth.uid()
         and exists (select 1 from public.injuries i where i.id = injury_id
         and public.has_permission(i.team_id,'injuries','update')));

create policy oa_sel on public.opponent_analyses for select to authenticated
  using (exists (select 1 from public.fights f where f.id = fight_id and (
           (f.fighter_id = auth.uid() and is_published)
           or (public.my_role(f.team_id) <> 'fighter' and public.has_permission(f.team_id,'analyses','read')))));
create policy oa_ins on public.opponent_analyses for insert to authenticated
  with check (exists (select 1 from public.fights f where f.id = fight_id
         and public.has_permission(f.team_id,'analyses','create')));
create policy oa_upd on public.opponent_analyses for update to authenticated
  using (exists (select 1 from public.fights f where f.id = fight_id
         and public.has_permission(f.team_id,'analyses','update')))
  with check (exists (select 1 from public.fights f where f.id = fight_id
         and public.has_permission(f.team_id,'analyses','update')));
create policy oa_del on public.opponent_analyses for delete to authenticated
  using (exists (select 1 from public.fights f where f.id = fight_id
         and public.has_permission(f.team_id,'analyses','delete')));

create policy ra_sel on public.round_analyses for select to authenticated
  using (exists (select 1 from public.opponent_analyses a where a.id = analysis_id));
create policy ra_write on public.round_analyses for all to authenticated
  using (exists (select 1 from public.opponent_analyses a join public.fights f on f.id = a.fight_id
         where a.id = analysis_id and public.has_permission(f.team_id,'analyses','update')))
  with check (exists (select 1 from public.opponent_analyses a join public.fights f on f.id = a.fight_id
         where a.id = analysis_id and public.has_permission(f.team_id,'analyses','update')));

create policy nt_sel on public.notifications for select to authenticated using (user_id = auth.uid());
create policy nt_upd on public.notifications for update to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());
revoke insert, update, delete on public.notifications from authenticated;
grant update (read_at) on public.notifications to authenticated;
```

### Fonksiyon ve tetikleyiciler (`0003_functions.sql`)
```sql
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  insert into public.profiles (id, full_name, health_consent_at)
  values (new.id,
          coalesce(nullif(trim(new.raw_user_meta_data->>'full_name'),''), 'Yeni Kullanıcı'),
          case when new.raw_user_meta_data->>'health_consent' = 'true' then now() end);
  return new;
end $$;
create trigger on_auth_user_created after insert on auth.users
  for each row execute function public.handle_new_user();

create or replace function public.create_team(p_name text)
returns uuid language plpgsql security definer set search_path = '' as $$
declare v_team uuid;
begin
  if auth.uid() is null then
    raise exception 'takım kurulamaz' using errcode = '42501';
  end if;
  insert into public.teams (name, created_by) values (trim(p_name), auth.uid()) returning id into v_team;
  insert into public.team_members (team_id, user_id, role_id)
  values (v_team, auth.uid(), (select id from public.roles where code = 'head_coach'));
  return v_team;
end $$;

create or replace function public.create_invite(p_team uuid, p_role text, p_days int default 7, p_max_uses int default 1)
returns text language plpgsql security definer set search_path = '' as $$
declare v_code text := upper(substr(replace(gen_random_uuid()::text, '-', ''), 1, 10));
begin
  if not public.has_permission(p_team,'invites','create')
     or p_role not in ('assistant_coach','physio_sc','fighter')
     or p_days not between 1 and 30 then
    raise exception 'davet üretilemez' using errcode = '42501';
  end if;
  insert into public.team_invites (team_id, role_id, code, expires_at, max_uses, created_by)
  values (p_team, (select id from public.roles where code = p_role), v_code,
          now() + make_interval(days => p_days), p_max_uses, auth.uid());
  return v_code;
end $$;

create or replace function public.revoke_invite(p_invite uuid)
returns void language plpgsql security definer set search_path = '' as $$
begin
  update public.team_invites set revoked_at = now()
  where id = p_invite and public.has_permission(team_id,'invites','update');
  if not found then
    raise exception 'yetkisiz' using errcode = '42501';
  end if;
end $$;

create or replace function public.join_team(p_code text)
returns uuid language plpgsql security definer set search_path = '' as $$
declare v_inv public.team_invites;
begin
  if auth.uid() is null then
    raise exception 'oturum gerekli' using errcode = '42501';
  end if;
  update public.team_invites set used_count = used_count + 1
  where code = upper(trim(p_code)) and revoked_at is null
    and expires_at > now() and used_count < max_uses
  returning * into v_inv;
  if not found then
    raise exception 'kod geçersiz veya süresi dolmuş' using errcode = 'P0002';
  end if;
  -- Aynı takıma ikinci üyelik veya ikinci dövüşçü üyeliği benzersiz indekse takılır (23505),
  -- kod kullanım sayısı da geri alınır
  insert into public.team_members (team_id, user_id, role_id) values (v_inv.team_id, auth.uid(), v_inv.role_id);
  if v_inv.role_id = (select id from public.roles where code = 'fighter') then
    insert into public.fighter_profiles (user_id) values (auth.uid()) on conflict do nothing;
  end if;
  return v_inv.team_id;
end $$;

-- Ekip rolleri arasında değişiklik veya üyeyi çıkarma.
-- Dövüşçü ↔ ekip dönüşümü yoktur: çıkarılır, yeni kodla katılır.
create or replace function public.manage_member(p_member uuid, p_role text, p_discipline text, p_remove boolean)
returns void language plpgsql security definer set search_path = '' as $$
declare v_old text; v_team uuid;
begin
  select r.code, m.team_id into v_old, v_team
  from public.team_members m join public.roles r on r.id = m.role_id
  where m.id = p_member and m.status = 'active';
  if not found or p_remove is null or not public.has_permission(v_team,'members','update') then
    raise exception 'yetkisiz' using errcode = '42501';
  end if;
  if not p_remove and (p_role is null or p_role not in ('head_coach','assistant_coach','physio_sc','fighter')
                       or (v_old = 'fighter') <> (p_role = 'fighter')) then
    raise exception 'geçersiz rol değişimi' using errcode = '23514';
  end if;
  if v_old = 'head_coach' and (p_remove or p_role <> 'head_coach')
     and (select count(*) from public.team_members m join public.roles r on r.id = m.role_id
          where m.team_id = v_team and m.status = 'active' and r.code = 'head_coach') <= 1 then
    raise exception 'takımda en az bir baş antrenör kalmalı' using errcode = '23514';
  end if;
  if p_remove then
    update public.team_members set status = 'removed', left_at = now() where id = p_member;
  else
    update public.team_members
    set role_id = (select id from public.roles where code = p_role), discipline = p_discipline
    where id = p_member;
  end if;
end $$;

create or replace function public.leave_team(p_team uuid)
returns void language plpgsql security definer set search_path = '' as $$
begin
  if public.my_role(p_team) = 'head_coach'
     and (select count(*) from public.team_members m join public.roles r on r.id = m.role_id
          where m.team_id = p_team and m.status = 'active' and r.code = 'head_coach') <= 1
     and (select count(*) from public.team_members where team_id = p_team and status = 'active') > 1 then
    raise exception 'önce başka bir baş antrenör ata' using errcode = '23514';
  end if;
  update public.team_members set status = 'left', left_at = now()
  where user_id = auth.uid() and team_id = p_team and status = 'active';
end $$;

do $$
declare f text;
begin
  foreach f in array array['create_team(text)','create_invite(uuid,text,int,int)','revoke_invite(uuid)',
    'join_team(text)','manage_member(uuid,text,text,boolean)','leave_team(uuid)'] loop
    execute format('revoke execute on function public.%s from public, anon', f);
    execute format('grant execute on function public.%s to authenticated', f);
  end loop;
end $$;

-- Dövüşçü antrenmanda yalnız durum, RPE ve kendi notunu değiştirir
create or replace function public.guard_training_update()
returns trigger language plpgsql set search_path = '' as $$
begin
  if public.my_role(old.team_id) = 'fighter' and (
       (to_jsonb(new) - array['status','rpe','fighter_note','version'])
       is distinct from (to_jsonb(old) - array['status','rpe','fighter_note','version'])
       or new.status = 'cancelled' or old.status = 'cancelled') then
    raise exception 'yetkisiz alan' using errcode = '42501';
  end if;
  -- Bitmemiş antrenman işaretlenemez (0019, 0021, BR-14)
  if public.my_role(old.team_id) = 'fighter' and new.status in ('completed', 'missed')
     and old.scheduled_at + make_interval(mins => old.duration_min) > now() then
    raise exception 'antrenman bitmedi' using errcode = 'PT422';
  end if;
  return new;
end $$;
create trigger training_guard before update on public.training_sessions
  for each row execute function public.guard_training_update();

-- "Sparring Yasak" bayrağı varken sparring kaydı açılamaz
create or replace function public.guard_sparring()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  if exists (select 1 from public.training_restrictions t
             where t.team_id = new.team_id and t.fighter_id = new.fighter_id and t.level = 'no_sparring'
               and new.session_date >= t.starts_on
               and (t.ends_on is null or new.session_date <= t.ends_on)) then
    raise exception 'dövüşçüde sparring yasağı var' using errcode = '23514';
  end if;
  return new;
end $$;
create trigger sparring_guard before insert or update of session_date, fighter_id on public.sparring_sessions
  for each row execute function public.guard_sparring();

create or replace function public.sync_injury_status()
returns trigger language plpgsql set search_path = '' as $$
begin
  update public.injuries set status = new.status where id = new.injury_id;
  return new;
end $$;
create trigger injury_status_sync after insert on public.injury_updates
  for each row execute function public.sync_injury_status();

create or replace function public.set_is_fighter()
returns trigger language plpgsql set search_path = '' as $$
begin
  new.is_fighter := exists (select 1 from public.roles where id = new.role_id and code = 'fighter');
  return new;
end $$;
create trigger member_is_fighter before insert or update on public.team_members
  for each row execute function public.set_is_fighter();

-- Uygulama okuduğu version değerini geri gönderir; eskiyse reddedilir (HTTP 409)
create or replace function public.check_version()
returns trigger language plpgsql set search_path = '' as $$
begin
  if new.version is distinct from old.version then
    raise exception 'kayıt başkası tarafından değiştirildi' using errcode = 'PT409';
  end if;
  new.version := old.version + 1;
  return new;
end $$;

create or replace function public.lock_team_id()
returns trigger language plpgsql set search_path = '' as $$
begin
  if new.team_id is distinct from old.team_id then
    raise exception 'takım değiştirilemez' using errcode = '42501';
  end if;
  return new;
end $$;

do $$
declare t text;
begin
  foreach t in array array['opponents','fight_camps','training_sessions','sparring_sessions',
    'sparring_rounds','injuries','opponent_analyses','round_analyses'] loop
    execute format('create trigger version_check before update on public.%I
      for each row execute function public.check_version()', t);
  end loop;
  foreach t in array array['opponents','fights','fight_camps','weight_logs','daily_checkins','injuries',
    'pain_reports','training_restrictions','training_sessions','sparring_sessions'] loop
    execute format('create trigger team_lock before update on public.%I
      for each row execute function public.lock_team_id()', t);
  end loop;
end $$;
```
Bildirim tetikleyicileri: [notification modülü](modules/notification.md).

## Adım 2 düzeltmeleri
Güncel ve geçerli SQL `supabase/migrations/` altındadır; yukarıdaki bloklardan şu noktalarda ayrılır.

| # | Sorun | Düzeltme |
|---|---|---|
| 1 | Yeni Supabase projelerinde tablolara izin otomatik verilmeyebilir; verildiğinde de `truncate` gibi fazla yetki içerir | `0002` önce `anon` ve `authenticated` yetkilerini sıfırlar, gerekenleri açıkça verir |
| 2 | Fonksiyonlar varsayılan olarak herkese (oturumsuz dahil) çalıştırılabilir | Tüm fonksiyonlarda `execute` geri alınır, yalnız gerekenlere `authenticated` verilir |
| 3 | `is_team_fighter` takımda olmayan birine de cevap veriyordu | Çağıranın o takımda üye olması şartı eklendi |
| 4 | İki Baş Antrenör aynı anda birbirinin rolünü düşürürse takım Baş Antrenörsüz kalabiliyordu | `manage_member` ve `leave_team` takım satırını kilitler |
| 5 | 1 harfli veya 80'den uzun adla kayıt hata veriyordu | `handle_new_user` adı kırpar, kısaysa varsayılan ad yazar |
| 6 | Analiz başkasının adına oluşturulabiliyordu | `oa_ins`: `author_id = auth.uid()` |
| 7 | Takımdan çıkarılan üye eski bildirimlerden takım verisi okuyordu (BR-09) | Takım bildirimi yalnız aktif üyeye görünür |
| 8 | Ağrı bildiriminin içeriği ekip tarafından değiştirilebiliyor, `reviewed` olarak eklenebiliyordu | Güncellemede yalnız `status`; ekleme yalnız `new` |
| 9 | `fighter_profiles.user_id` güncellenebiliyordu | Güncelleme izni yalnız sportif alanlarda |

## Adım 3 düzeltmeleri
Bağımsız inceleme sonrası (`supabase/migrations/0005_require_consent.sql`).

| # | Sorun | Düzeltme |
|---|---|---|
| 10 | Rıza yalnız arayüzde zorunluydu; uygulamanın anahtarıyla doğrudan `signup` isteği rızasız hesap açabiliyordu ve sonradan rıza verme yolu yoktu | `handle_new_user`, `health_consent` değeri `true` değilse `23514` ile hata verir; hesap açılmaz. Hesabı panelden elle eklemek için `user_metadata` içinde `health_consent: true` verilmelidir |
| 11 | `roundzero://reset#access_token=...` gibi bir derin bağlantı, kurbanın oturumunu saldırganın hesabıyla değiştirebiliyordu | Yalnız `roundzero://reset?code=...` kabul edilir (`isPasswordResetLink`); `code` yalnız bu telefondaki PKCE doğrulayıcısıyla işe yarar |
| 12 | Çıkış yapıp tekrar girince, ağ hatasında eski oturumun üyelik listesi kullanılıyor ve kullanıcı yanlışlıkla S05'e düşüyordu | Üyelik, profil, aktif takım ve izin provider'ları kullanıcıya göre ayrı örnek (`family`) ve oturum kapanınca silinir (`autoDispose`) |
| 13 | Güvenli depo (Keystore) bozulursa uygulama açılışta çökebilirdi; çevrimdışı çıkışta yanlış "Bağlantı yok" hatası çıkıyordu | Depo hataları "kayıt yok" sayılır, başlatma hatasında bozuk oturum silinip açıklayıcı ekran gösterilir; çıkış, yerel oturum silindiyse her zaman başarılıdır |

## Adım 4 düzeltmeleri
`supabase/migrations/0006_hide_phone.sql`.

| # | Sorun | Düzeltme |
|---|---|---|
| 14 | Takım üyeleri birbirinin profil satırının tamamını (telefon, rıza zamanı) okuyabiliyordu (inceleme bulgusu 11) | `authenticated` yalnız `id, full_name, avatar_url, created_at` sütunlarını okur. Kişi kendi satırının tamamını `my_profile()` fonksiyonuyla alır |
| 15 | Telefon hiç kimseye görünmediği için işlevsizdi | `0008_team_phones.sql`: aynı takımın aktif üyeleri `team_phones(takım)` ile görür (dövüşçü yine diğer dövüşçüleri görmez). Rıza zamanı gizli kalır |

## Adım 9 ve sonrası
`supabase/migrations/0014_injury_physio_only.sql`, `0015_camp_no_overlap.sql`, `0016_restriction_no_overlap.sql`, `0018_conditioning_coach.sql`, `0019_training_report_day.sql`, `0020_training_no_past_plan.sql`, `0021_training_lock_reported.sql`, `0022_remove_conditioning.sql`, `0023_coach_no_sparring_plan.sql`, `0024_sparring_not_training.sql`, `0025_round_after_sparring_day.sql`, `0026_review_fixes.sql`, `0027_result_after_fight_day.sql`.

| # | Sorun / karar | Uygulama |
|---|---|---|
| 16 | Sakatlık tıbbi kayıttır; Baş Antrenör de yazabiliyordu | `0014`: Baş Antrenörün `injuries` izni yalnız R. Bayrak (`restrictions`) Baş Antrenörde kalır, fizyosuz takımda da sparring yasağı konabilsin diye |
| 17 | Biten kampla aynı tarihlerde yeni kamp açılabiliyor, iki kampta aynı kayıtlar görünüyordu | `0015`: `check_camp_overlap` tetikleyicisi (iptal edilen kamp sayılmaz) |
| 18 | Baş Antrenör ve Fizyo aynı yasağı ayrı ayrı koyabiliyor, biri bitirilse de diğeri açık kalıyordu | `0016`: `check_restriction_overlap` tetikleyicisi (aynı seviye, kesişen tarih). AFTER tetikleyici: yetkisiz kullanıcı bayrağın varlığını hata kodundan öğrenemez |
| 19 | Fizyoterapist ile kondisyoner aynı roldeydi; kondisyoner sakatlık yazabiliyor, fizyoterapist antrenman planlayabiliyordu (karar 24.12.2026) | `0018`: `physio_sc` yalnız fizyoterapisttir ve antrenmanı yalnız okur. Kondisyoner, branşı `conditioning` olan Branş Antrenörüdür; kondisyon, kuvvet ve toparlanma yazar, ağrı, sakatlık ve kiloyu göremez. Rol kodu `physio_sc` değişmedi. Kondisyon branşı `0022` ile kaldırıldı (satır 23) |
| 20 | Dövüşçü gelecekteki antrenmanı "tamamlandı" yapabiliyordu (karar 25.12.2026, BR-14) | `0019`: `guard_training_update` günü gelmemiş antrenmanda durumu `PT422` ile reddeder. Sonradan işaretlemek serbesttir |
| 21 | Antrenman 1 yıl geriye kadar planlanabiliyordu (karar 25.12.2026, BR-15) | `0020`: `guard_training_day` tetikleyicisi, uygulama kullanıcısının geçmiş güne eklemesini ve taşımasını `PT400` ile reddeder. Yönetim işlemleri (SQL Editor, test verisi) etkilenmez |
| 22 | İşaretlenmiş antrenman ileri tarihe taşınınca "tamamlandı" ve RPE üstünde kalıyordu; Baş Antrenör API ile silebiliyordu; dövüşçü aynı gün, saati gelmeden işaretleyebiliyordu (karar 25.12.2026, BR-14, BR-16) | `0021`: `guard_training_locked` işaretlenmiş kaydı antrenöre kapatır (`PT423`; dövüşçünün kendi alanları açık). `guard_training_update` artık antrenmanın bitişine bakar |
| 23 | Kondisyoner, Branş Antrenörü rolünü paylaştığı için sparring ve rakip analizi de yazabiliyordu (karar 25.12.2026) | `0022`: "Kondisyon" branşı kaldırıldı; bu türleri yalnız Baş Antrenör planlar. O branştaki üyelerin branşı boşalır, antrenman kayıtları kalır |
| 24 | Branş Antrenöründe sparring iki yerde çıkıyordu: antrenman planı ve sparring kaydı (karar 25.12.2026) | `0023`: takvime sparringi yalnız Baş Antrenör planlar (`coach_can_plan`). Branş Antrenörü sparring kaydını (`sparring_sessions`) yine yazar |
| 25 | Sparring bir antrenman türü gibi planlanabiliyordu; iki ayrı yerde oluşuyordu (karar 25.12.2026) | `0024`: `guard_training_type` tetikleyicisi uygulamadan sparring türünde yeni antrenmanı `23514` ile reddeder. Baş ve Branş Antrenörü sparringi yalnız `sparring_sessions` ile oluşturur |
| 26 | İleri tarihli sparringe günü gelmeden raunt ve vuruş girilebiliyordu (karar 25.12.2026, BR-17) | `0025`: `guard_round_day` raundu `PT422`, `guard_sparring_move` raundu olan kaydın ileri tarihe taşınmasını `PT423` ile reddeder. Kaydı yazamayan kullanıcı `42501` alır, tarihi hata kodundan öğrenemez |
| 27 | Çıkarılan üye, süresi dolmamış çok kullanımlık kodla geri girebiliyordu (inceleme 26.12.2026, BR-03) | `0026`: `team_invites.created_at`; `join_team`, kişinin son ayrılışından önce üretilmiş kodu `P0002` ile reddeder |
| 28 | Yasak konunca, tarihi değişmeyen sparring kaydı da düzenlenemiyordu (BR-08, BR-17) | `0026`: `guard_sparring` tarih, dövüşçü ve takım değişmediyse denetlemez |
| 29 | Takım dışındaki kişi, yasağın ve kampın tarihini hata kodundan öğrenebiliyordu | `0026`: `guard_sparring` ve `check_camp_overlap`, erişimi olmayan kişide denetlemez; RLS `42501` ile reddeder |
| 30 | Tartı gününden sonraki tartı kilo uyarısı üretiyordu (BR-07) | `0026`: `notify_weight` kamp bitişinden sonra susar |
| 31 | Maç gününden önce sonuç girilip rekor değiştirilebiliyordu (karar 26.12.2026, BR-18) | `0027`: `fight_result_guard` tetikleyicisi; doğrudan tabloya yazmayı da kapsar |

## Hesap silme
Mağaza kuralları gereği uygulama içinden yapılır (S08). `delete-account` Edge Function, çağıranın kimliğini doğrular ve yalnız o hesabı `service_role` ile siler (anahtar sunucuda kalır). Üyesi olduğu herhangi bir takımda başka üyeler varken tek Baş Antrenör ise silinemez; önce devretmelidir.

> Bu SQL henüz bir veritabanında çalıştırılmadı. [Test planındaki](08-test-plan.md) güvenlik testleriyle doğrulanmalıdır.

- Kural veritabanı tetikleyicisindedir (`0009_account_deletion.sql`); Edge Function yalnız anlaşılır mesaj için `account_deletion_blocker()` ile önden sorar.
- Kişiye ait kayıtlar zincirleme silinir; yazdığı analiz ve notlarda yazar alanı boşaltılır.
- Takımın tek aktif üyesiyse aynı kural uygulanır (bkz. "Son kişi ayrılınca").

## Son kişi ayrılınca
Takımın tek aktif üyesi ayrılırsa veya hesabını silerse (`0010_empty_team.sql`): takımda kendisinden başka kimse hiç üye olmadıysa takım ve tüm kayıtları silinir; eski üyeler varsa takım kalır ve davet kodları iptal edilir (eski üyelerin kayıtları korunur, FR-35). S08 onay penceresi sonucu `leave_outcome(takım)` ile önceden sorup uyarır.
