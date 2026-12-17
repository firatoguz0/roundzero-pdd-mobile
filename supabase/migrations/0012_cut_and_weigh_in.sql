-- Son kesme dönemi ve resmi tartı (adım 7-0; BR-12, BR-13).
-- Kampın bitiş tarihi resmi tartı günüdür.
begin;

-- ── Son kesme: isteğe bağlı, iki alan birlikte boş ya da dolu ──────────
alter table public.fight_camps
  add column cut_start_date date,
  add column cut_start_kg numeric(5,2),
  add constraint fight_camps_cut_pair check ((cut_start_date is null) = (cut_start_kg is null)),
  add constraint fight_camps_cut_date check (cut_start_date >= start_date and cut_start_date < end_date),
  add constraint fight_camps_cut_kg check (cut_start_kg between target_weight_kg and start_weight_kg);

-- ── Resmi tartı: tartı tablosunda üçüncü dönem ─────────────────────────
-- Tartı tablosunda durduğu için branş antrenörü görmez (SEC-07 kuralı).
alter table public.weight_logs drop constraint weight_logs_period_check;
alter table public.weight_logs add constraint weight_logs_period_check
  check (period in ('morning','evening','weigh_in'));

-- Yalnız Baş Antrenör yazar, düzeltir, siler. Dövüşçü okur ama değiştiremez.
-- "restrictive": mevcut izinlere ek olarak bu koşul da sağlanmalı.
create policy wl_weighin_ins on public.weight_logs as restrictive for insert to authenticated
  with check (period <> 'weigh_in' or public.my_role(team_id) = 'head_coach');
create policy wl_weighin_upd on public.weight_logs as restrictive for update to authenticated
  using (period <> 'weigh_in' or public.my_role(team_id) = 'head_coach')
  with check (period <> 'weigh_in' or public.my_role(team_id) = 'head_coach');
create policy wl_weighin_del on public.weight_logs as restrictive for delete to authenticated
  using (period <> 'weigh_in' or public.my_role(team_id) = 'head_coach');

-- ── Kamp fonksiyonları: kesme alanları eklendi ─────────────────────────
-- Eski imzalar kaldırılır; yeni parametreler varsayılanlı olduğu için eski
-- çağrılar (kesmesiz) aynen çalışır.
drop function public.create_camp(uuid,uuid,uuid,int,text,date,int,date,date,numeric,numeric,jsonb);
drop function public.update_camp(uuid,int,date,date,numeric,text,jsonb);

create function public.create_camp(
  p_team uuid, p_fighter uuid, p_opponent uuid, p_weight_class int, p_event text,
  p_fight_date date, p_rounds int, p_start date, p_end date,
  p_start_kg numeric, p_target_kg numeric, p_targets jsonb default '[]',
  p_cut_start date default null, p_cut_kg numeric default null)
returns uuid language plpgsql security invoker set search_path = '' as $$
declare v_fight uuid; v_camp uuid;
begin
  insert into public.fights (team_id, fighter_id, opponent_id, weight_class_id, event_name, fight_date, scheduled_rounds)
  values (p_team, p_fighter, p_opponent, p_weight_class, p_event, p_fight_date, p_rounds)
  returning id into v_fight;

  -- Hedef kilo verilmezse sıklet limiti
  insert into public.fight_camps (fight_id, team_id, fighter_id, start_date, end_date,
                                  start_weight_kg, target_weight_kg, cut_start_date, cut_start_kg)
  values (v_fight, p_team, p_fighter, p_start, p_end, p_start_kg,
          coalesce(p_target_kg, (select limit_kg from public.weight_classes where id = p_weight_class)),
          p_cut_start, p_cut_kg)
  returning id into v_camp;

  insert into public.weight_targets (camp_id, target_date, target_kg)
  select v_camp, x.target_date, x.target_kg
  from jsonb_to_recordset(coalesce(p_targets, '[]'::jsonb)) as x(target_date date, target_kg numeric);

  return v_camp;
end $$;

create function public.update_camp(
  p_camp uuid, p_version int, p_start date, p_end date,
  p_target_kg numeric, p_notes text, p_targets jsonb,
  p_cut_start date default null, p_cut_kg numeric default null)
returns void language plpgsql security invoker set search_path = '' as $$
declare v public.fight_camps;
begin
  select * into v from public.fight_camps where id = p_camp for update;
  if not found then
    raise exception 'yetkisiz' using errcode = '42501';
  end if;
  if v.status not in ('planned','active') then
    raise exception 'kapanmış kamp değiştirilemez' using errcode = '23514';
  end if;
  update public.fight_camps
  set start_date = p_start, end_date = p_end, target_weight_kg = p_target_kg,
      cut_start_date = p_cut_start, cut_start_kg = p_cut_kg,
      notes = p_notes, version = p_version
  where id = p_camp;

  delete from public.weight_targets where camp_id = p_camp;
  insert into public.weight_targets (camp_id, target_date, target_kg)
  select p_camp, x.target_date, x.target_kg
  from jsonb_to_recordset(coalesce(p_targets, '[]'::jsonb)) as x(target_date date, target_kg numeric);
end $$;

revoke execute on function public.create_camp(uuid,uuid,uuid,int,text,date,int,date,date,numeric,numeric,jsonb,date,numeric) from public, anon;
grant execute on function public.create_camp(uuid,uuid,uuid,int,text,date,int,date,date,numeric,numeric,jsonb,date,numeric) to authenticated;
revoke execute on function public.update_camp(uuid,int,date,date,numeric,text,jsonb,date,numeric) from public, anon;
grant execute on function public.update_camp(uuid,int,date,date,numeric,text,jsonb,date,numeric) to authenticated;

-- ── Kilo bildirimi: kesme döneminde susar (BR-07, BR-12) ───────────────
create or replace function public.notify_weight()
returns trigger language plpgsql security definer set search_path = '' as $$
declare v_camp uuid; v_cut date; v_target numeric;
begin
  if new.period <> 'morning' then
    return new;
  end if;
  select id, cut_start_date into v_camp, v_cut from public.fight_camps
  where team_id = new.team_id and fighter_id = new.fighter_id and status = 'active';
  if v_cut is not null and new.log_date >= v_cut then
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
