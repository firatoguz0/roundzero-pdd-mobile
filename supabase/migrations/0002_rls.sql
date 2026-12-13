-- RoundZero 0002: yetkiler ve RLS (docs/06-authentication-authorization.md)
begin;

-- ── Yardımcı fonksiyonlar ──────────────────────────────────────────────
-- security definer: team_members RLS'ine takılmadan üyeliğe bakar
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
  select public.my_role(p_team) is not null and exists (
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

revoke execute on function public.my_role(uuid), public.has_permission(uuid,text,text),
  public.is_team_fighter(uuid,uuid), public.can_access(uuid,uuid) from public, anon;
grant execute on function public.my_role(uuid), public.has_permission(uuid,text,text),
  public.is_team_fighter(uuid,uuid), public.can_access(uuid,uuid) to authenticated, service_role;

-- ── RLS ve tablo yetkileri ─────────────────────────────────────────────
do $$
declare t text;
begin
  for t in select tablename from pg_tables where schemaname = 'public' loop
    execute format('alter table public.%I enable row level security', t);
    -- Projenin varsayılan ayarından bağımsız olsun: önce sıfırla, sonra açıkça ver
    execute format('revoke all on public.%I from anon, authenticated', t);
    execute format('grant select, insert, update, delete on public.%I to authenticated', t);
    execute format('grant all on public.%I to service_role', t);
  end loop;
end $$;
grant usage on schema public to anon, authenticated, service_role;

-- ── Sistem, hesap ve takım tabloları ───────────────────────────────────
revoke insert, update, delete on public.roles, public.permissions, public.role_permissions,
  public.weight_classes, public.injury_categories from authenticated;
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
revoke insert, update, delete on public.fighter_profiles from authenticated;
grant update (nickname, weight_class_id, height_cm, reach_cm, stance, wins, losses, draws)
  on public.fighter_profiles to authenticated;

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

-- ── Dövüşçüye bağlı tablolar (ortak kalıp) ─────────────────────────────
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

-- Fizyo/kondisyoner yalnız kendi alanındaki antrenmanı yazar
create policy ts_physio_ins on public.training_sessions as restrictive for insert to authenticated
  with check (public.my_role(team_id) <> 'physio_sc' or type in ('conditioning','strength','recovery'));
create policy ts_physio_upd on public.training_sessions as restrictive for update to authenticated
  using (public.my_role(team_id) <> 'physio_sc' or type in ('conditioning','strength','recovery'))
  with check (public.my_role(team_id) <> 'physio_sc' or type in ('conditioning','strength','recovery'));

-- Ağrı bildirimi "yeni" olarak açılır; sonradan yalnız durumu değişir
create policy pain_new on public.pain_reports as restrictive for insert to authenticated
  with check (status = 'new');
revoke update on public.pain_reports from authenticated;
grant update (status) on public.pain_reports to authenticated;

-- ── Rakip, alt tablolar, bildirim ──────────────────────────────────────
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

-- Alt tablolar: izin, üst kaydın takımından gelir (alt sorgu üst tablonun RLS'inden de geçer)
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
  with check (author_id = auth.uid()
         and exists (select 1 from public.fights f where f.id = fight_id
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

-- Takım bildirimi yalnız o takımda aktif üyeyken görünür (BR-09)
create policy nt_sel on public.notifications for select to authenticated
  using (user_id = auth.uid() and (team_id is null or public.my_role(team_id) is not null));
create policy nt_upd on public.notifications for update to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());
revoke insert, update, delete on public.notifications from authenticated;
grant update (read_at) on public.notifications to authenticated;

commit;
