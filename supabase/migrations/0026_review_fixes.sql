-- RoundZero 0026: bağımsız inceleme düzeltmeleri (karar 26.12.2026).
-- 1. Takımdan ayrılan veya çıkarılan kişi, ayrılmadan önce üretilmiş kodla geri dönemez (BR-03, BR-09).
-- 2. Yasak konunca, tarihi değişmeyen sparring kaydı yine düzenlenebilir (BR-08, BR-17).
-- 3. Takım dışındaki kişi yasağın ve kampın tarihini hata kodundan öğrenemez.
-- 4. Tartı gününden sonraki tartı kilo bildirimi üretmez (BR-07).
begin;

-- ── 1. Davet kodu ──────────────────────────────────────────────────────
alter table public.team_invites add column created_at timestamptz not null default now();
-- Eski kodların üretildiği an bilinmiyor: en uzun süre 30 gün olduğundan olabilecek
-- en erken an yazılır. Böylece daha önce çıkarılan kişi eski kodla dönemez.
update public.team_invites set created_at = expires_at - interval '30 days';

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
  -- Kod, kişinin takımdan son ayrılışından önce üretilmişse de geçersizdir;
  -- hata verince kodun kullanım sayısı geri alınır.
  if not found or exists (
    select 1 from public.team_members m
    where m.team_id = v_inv.team_id and m.user_id = auth.uid()
      and m.status <> 'active' and m.left_at >= v_inv.created_at
  ) then
    raise exception 'kod geçersiz veya süresi dolmuş' using errcode = 'P0002';
  end if;
  -- Aynı takıma ikinci üyelik veya ikinci dövüşçü üyeliği benzersiz indekse takılır (23505),
  -- kod kullanım sayısı da geri alınır
  if v_inv.role_id = (select id from public.roles where code = 'fighter') then
    insert into public.fighter_profiles (user_id) values (auth.uid()) on conflict do nothing;
  end if;
  insert into public.team_members (team_id, user_id, role_id) values (v_inv.team_id, auth.uid(), v_inv.role_id);
  return v_inv.team_id;
end $$;

-- ── 2 ve 3. Sparring yasağı ────────────────────────────────────────────
create or replace function public.guard_sparring()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  -- Uygulama tarihi her kayıtta gönderir; değişmediyse denetlenmez.
  if tg_op = 'UPDATE' and new.session_date = old.session_date
     and new.fighter_id = old.fighter_id and new.team_id = old.team_id then
    return new;
  end if;
  -- Erişimi olmayan kişiyi RLS reddeder (42501); yasağı buradan öğrenemez.
  if auth.uid() is not null and not public.can_access(new.team_id, new.fighter_id) then
    return new;
  end if;
  if exists (select 1 from public.training_restrictions t
             where t.team_id = new.team_id and t.fighter_id = new.fighter_id and t.level = 'no_sparring'
               and new.session_date >= t.starts_on
               and (t.ends_on is null or new.session_date <= t.ends_on)) then
    raise exception 'dövüşçüde sparring yasağı var' using errcode = '23514';
  end if;
  return new;
end $$;

-- ── 3. Kamp çakışması ──────────────────────────────────────────────────
create or replace function public.check_camp_overlap()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  if new.status = 'cancelled' then
    return new;
  end if;
  if tg_op = 'UPDATE'
     and new.start_date = old.start_date and new.end_date = old.end_date
     and old.status <> 'cancelled' then
    return new;
  end if;
  -- Takım dışındaki kişiyi RLS reddeder (42501); kamp tarihini buradan öğrenemez.
  if auth.uid() is not null and tg_op = 'INSERT'
     and not public.can_access(new.team_id, new.fighter_id) then
    return new;
  end if;
  if exists (
    select 1 from public.fight_camps c
    where c.team_id = new.team_id and c.fighter_id = new.fighter_id
      and c.id <> new.id and c.status <> 'cancelled'
      and c.start_date <= new.end_date and new.start_date <= c.end_date
  ) then
    raise exception 'bu tarihlerde dövüşçünün başka kampı var' using errcode = '23P01';
  end if;
  return new;
end $$;

-- ── 4. Kilo bildirimi ──────────────────────────────────────────────────
create or replace function public.notify_weight()
returns trigger language plpgsql security definer set search_path = '' as $$
declare v_camp uuid; v_cut date; v_end date; v_target numeric;
begin
  if new.period <> 'morning' then
    return new;
  end if;
  select id, cut_start_date, end_date into v_camp, v_cut, v_end from public.fight_camps
  where team_id = new.team_id and fighter_id = new.fighter_id and status = 'active';
  -- Kesme döneminde (BR-12) ve tartı gününden sonra susar.
  if new.log_date >= v_cut or new.log_date > v_end then
    return new;
  end if;
  -- Günün hedefi: bugün veya sonraki ilk hedef; hepsi geçmişse sonuncusu
  select target_kg into v_target from public.weight_targets where camp_id = v_camp
  order by (target_date < new.log_date),
           case when target_date >= new.log_date then target_date - new.log_date
                else new.log_date - target_date end
  limit 1;
  if v_target is not null and new.weight_kg > v_target * 1.02
     and not exists (select 1 from public.notifications where type = 'weight' and related_id = new.id) then
    perform public.notify_roles(new.team_id, array['head_coach','physio_sc'], 'weight', 'Kilo uyarısı',
      'Sabah tartısı: ' || new.weight_kg || ' kg, hedef: ' || v_target || ' kg', new.id);
  end if;
  return new;
end $$;

commit;
