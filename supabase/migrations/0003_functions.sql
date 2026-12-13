-- RoundZero 0003: RPC'ler ve tetikleyiciler
begin;

-- ── Kayıt: profil satırı ───────────────────────────────────────────────
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = '' as $$
declare v_name text := trim(left(trim(coalesce(new.raw_user_meta_data->>'full_name','')), 80));
begin
  insert into public.profiles (id, full_name, health_consent_at)
  values (new.id,
          case when char_length(v_name) >= 2 then v_name else 'Yeni Kullanıcı' end,
          case when new.raw_user_meta_data->>'health_consent' = 'true' then now() end);
  return new;
end $$;
create trigger on_auth_user_created after insert on auth.users
  for each row execute function public.handle_new_user();

-- ── Takım ve davet ─────────────────────────────────────────────────────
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
  if v_inv.role_id = (select id from public.roles where code = 'fighter') then
    insert into public.fighter_profiles (user_id) values (auth.uid()) on conflict do nothing;
  end if;
  insert into public.team_members (team_id, user_id, role_id) values (v_inv.team_id, auth.uid(), v_inv.role_id);
  return v_inv.team_id;
end $$;

-- Ekip rolleri arasında değişiklik veya üyeyi çıkarma.
-- Dövüşçü ↔ ekip dönüşümü yoktur: çıkarılır, yeni kodla katılır.
create or replace function public.manage_member(p_member uuid, p_role text, p_discipline text, p_remove boolean)
returns void language plpgsql security definer set search_path = '' as $$
declare v_old text; v_team uuid;
begin
  select team_id into v_team from public.team_members where id = p_member;
  if v_team is null or p_remove is null or not public.has_permission(v_team,'members','update') then
    raise exception 'yetkisiz' using errcode = '42501';
  end if;
  -- Aynı takımdaki rol değişiklikleri sıraya girsin (son Baş Antrenör korunsun)
  perform 1 from public.teams where id = v_team for update;
  select r.code into v_old
  from public.team_members m join public.roles r on r.id = m.role_id
  where m.id = p_member and m.status = 'active';
  -- Kilidi beklerken çağıranın yetkisi alınmış olabilir
  if v_old is null or not public.has_permission(v_team,'members','update') then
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
  perform 1 from public.teams where id = p_team for update;
  if public.my_role(p_team) = 'head_coach'
     and (select count(*) from public.team_members m join public.roles r on r.id = m.role_id
          where m.team_id = p_team and m.status = 'active' and r.code = 'head_coach') <= 1
     and (select count(*) from public.team_members where team_id = p_team and status = 'active') > 1 then
    raise exception 'önce başka bir baş antrenör ata' using errcode = '23514';
  end if;
  update public.team_members set status = 'left', left_at = now()
  where user_id = auth.uid() and team_id = p_team and status = 'active';
end $$;

-- ── Maç ve kamp (security invoker: RLS geçerli kalır) ──────────────────
create or replace function public.create_camp(
  p_team uuid, p_fighter uuid, p_opponent uuid, p_weight_class int, p_event text,
  p_fight_date date, p_rounds int, p_start date, p_end date,
  p_start_kg numeric, p_target_kg numeric, p_targets jsonb default '[]')
returns uuid language plpgsql security invoker set search_path = '' as $$
declare v_fight uuid; v_camp uuid;
begin
  insert into public.fights (team_id, fighter_id, opponent_id, weight_class_id, event_name, fight_date, scheduled_rounds)
  values (p_team, p_fighter, p_opponent, p_weight_class, p_event, p_fight_date, p_rounds)
  returning id into v_fight;

  -- Hedef kilo verilmezse sıklet limiti
  insert into public.fight_camps (fight_id, team_id, fighter_id, start_date, end_date, start_weight_kg, target_weight_kg)
  values (v_fight, p_team, p_fighter, p_start, p_end, p_start_kg,
          coalesce(p_target_kg, (select limit_kg from public.weight_classes where id = p_weight_class)))
  returning id into v_camp;

  insert into public.weight_targets (camp_id, target_date, target_kg)
  select v_camp, x.target_date, x.target_kg
  from jsonb_to_recordset(coalesce(p_targets, '[]'::jsonb)) as x(target_date date, target_kg numeric);

  return v_camp;
end $$;

create or replace function public.complete_fight(p_fight uuid, p_result text, p_method text)
returns void language plpgsql security invoker set search_path = '' as $$
declare v public.fights;
begin
  -- "for update" güncelleme yetkisi olmayana satır döndürmez
  select * into v from public.fights where id = p_fight for update;
  if not found then
    raise exception 'yetkisiz' using errcode = '42501';
  end if;
  if v.status <> 'scheduled' or p_result is null then
    raise exception 'sonuç girilemez' using errcode = '23514';
  end if;
  update public.fights set status = 'completed', result = p_result, method = p_method where id = p_fight;
  update public.fight_camps set status = 'completed' where fight_id = p_fight and status <> 'cancelled';
  update public.fighter_profiles set
    wins   = wins   + (p_result = 'win')::int,
    losses = losses + (p_result = 'loss')::int,
    draws  = draws  + (p_result = 'draw')::int
  where user_id = v.fighter_id;
  if not found then
    raise exception 'yetkisiz' using errcode = '42501';
  end if;
end $$;

-- ── Kural tetikleyicileri ──────────────────────────────────────────────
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

-- ── Bildirimler (işlemi yapan kişiye gitmez) ───────────────────────────
create or replace function public.notify_roles(
  p_team uuid, p_roles text[], p_type text, p_title text, p_body text, p_related uuid)
returns void language sql security definer set search_path = '' as $$
  insert into public.notifications (user_id, team_id, type, title, body, related_id)
  select m.user_id, p_team, p_type, p_title, p_body, p_related
  from public.team_members m join public.roles r on r.id = m.role_id
  where m.team_id = p_team and m.status = 'active' and r.code = any(p_roles)
    and m.user_id is distinct from auth.uid();
$$;

create or replace function public.notify_user(
  p_team uuid, p_user uuid, p_type text, p_title text, p_body text, p_related uuid)
returns void language sql security definer set search_path = '' as $$
  insert into public.notifications (user_id, team_id, type, title, body, related_id)
  select m.user_id, p_team, p_type, p_title, p_body, p_related
  from public.team_members m
  where m.team_id = p_team and m.user_id = p_user and m.status = 'active'
    and m.user_id is distinct from auth.uid();
$$;

create or replace function public.notify_member()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  perform public.notify_roles(new.team_id, array['head_coach'], 'team', 'Takıma yeni üye',
    (select full_name from public.profiles where id = new.user_id), new.id);
  return new;
end $$;
create trigger member_notify after insert on public.team_members
  for each row execute function public.notify_member();

create or replace function public.notify_camp()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  perform public.notify_user(new.team_id, new.fighter_id, 'camp', 'Dövüş kampı açıldı',
    'Başlangıç: ' || to_char(new.start_date, 'DD.MM.YYYY'), new.id);
  return new;
end $$;
create trigger camp_notify after insert on public.fight_camps
  for each row execute function public.notify_camp();

create or replace function public.notify_training()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  perform public.notify_user(new.team_id, new.fighter_id, 'training', 'Yeni antrenman', new.title, new.id);
  return new;
end $$;
create trigger training_notify after insert on public.training_sessions
  for each row execute function public.notify_training();

-- Sabah tartısı günün hedefinin %2 üstünde (BR-07). Aynı kayıt için bir kez.
create or replace function public.notify_weight()
returns trigger language plpgsql security definer set search_path = '' as $$
declare v_camp uuid; v_target numeric;
begin
  if new.period <> 'morning' then
    return new;
  end if;
  select id into v_camp from public.fight_camps
  where team_id = new.team_id and fighter_id = new.fighter_id and status = 'active';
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
create trigger weight_notify after insert or update of weight_kg on public.weight_logs
  for each row execute function public.notify_weight();

create or replace function public.notify_pain()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  perform public.notify_roles(new.team_id, array['head_coach','physio_sc'],
    'pain', 'Yeni ağrı bildirimi', 'Ağrı: ' || new.pain_level || '/10', new.id);
  return new;
end $$;
create trigger pain_notify after insert on public.pain_reports
  for each row execute function public.notify_pain();

-- Metinde teşhis notu yok
create or replace function public.notify_injury()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  perform public.notify_roles(new.team_id, array['head_coach','physio_sc'],
    'injury', 'Yeni sakatlık kaydı', 'Şiddet: ' || new.severity || '/5', new.id);
  return new;
end $$;
create trigger injury_notify after insert on public.injuries
  for each row execute function public.notify_injury();

create or replace function public.notify_restriction()
returns trigger language plpgsql security definer set search_path = '' as $$
declare v_title text := case new.level when 'no_sparring' then 'Sparring Yasak' else 'Hafif Temas' end;
begin
  perform public.notify_roles(new.team_id, array['head_coach','assistant_coach'],
    'restriction', v_title, new.public_note, new.id);
  perform public.notify_user(new.team_id, new.fighter_id, 'restriction', v_title, new.public_note, new.id);
  return new;
end $$;
create trigger restriction_notify after insert on public.training_restrictions
  for each row execute function public.notify_restriction();

create or replace function public.notify_analysis()
returns trigger language plpgsql security definer set search_path = '' as $$
declare v public.fights;
begin
  if new.is_published and (tg_op = 'INSERT' or not old.is_published) then
    select * into v from public.fights where id = new.fight_id;
    perform public.notify_user(v.team_id, v.fighter_id, 'analysis', 'Maç planı yayınlandı', v.event_name, new.id);
  end if;
  return new;
end $$;
create trigger analysis_notify after insert or update of is_published on public.opponent_analyses
  for each row execute function public.notify_analysis();

alter publication supabase_realtime add table public.notifications;

-- ── Fonksiyon yetkileri ────────────────────────────────────────────────
-- Tetikleyici ve iç fonksiyonlar istemciden çağrılamaz
do $$
declare f text;
begin
  foreach f in array array['handle_new_user()','guard_training_update()','guard_sparring()',
    'sync_injury_status()','set_is_fighter()','check_version()','lock_team_id()',
    'notify_roles(uuid,text[],text,text,text,uuid)','notify_user(uuid,uuid,text,text,text,uuid)',
    'notify_member()','notify_camp()','notify_training()','notify_weight()','notify_pain()',
    'notify_injury()','notify_restriction()','notify_analysis()'] loop
    execute format('revoke execute on function public.%s from public, anon, authenticated', f);
  end loop;
  -- RPC'ler: yalnız oturum açmış kullanıcı
  foreach f in array array['create_team(text)','create_invite(uuid,text,int,int)','revoke_invite(uuid)',
    'join_team(text)','manage_member(uuid,text,text,boolean)','leave_team(uuid)',
    'create_camp(uuid,uuid,uuid,int,text,date,int,date,date,numeric,numeric,jsonb)',
    'complete_fight(uuid,text,text)'] loop
    execute format('revoke execute on function public.%s from public, anon', f);
    execute format('grant execute on function public.%s to authenticated', f);
  end loop;
end $$;

commit;
