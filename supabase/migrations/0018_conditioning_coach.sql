-- RoundZero 0018: Fizyoterapist ve kondisyoner ayrılır.
-- Fizyoterapist (rol kodu physio_sc aynı kalır) antrenmanı yalnız okur.
-- Kondisyoner, branşı "Kondisyon" olan Branş Antrenörüdür: kondisyon, kuvvet, toparlanma planlar.
-- Eski antrenman kayıtlarına dokunulmaz.
begin;

update public.roles set name = 'Fizyoterapist' where code = 'physio_sc';

-- Fizyoterapistin antrenman yazma izni kalkar (okuma kalır)
delete from public.role_permissions rp
using public.roles r, public.permissions p
where rp.role_id = r.id and rp.permission_id = p.id
  and r.code = 'physio_sc' and p.module = 'training' and p.action in ('create', 'update');

-- Yazma izni olmadığı için tür kısıtları da gereksiz
drop policy if exists ts_physio_ins on public.training_sessions;
drop policy if exists ts_physio_upd on public.training_sessions;

-- Dördüncü branş: conditioning
alter table public.team_members drop constraint if exists team_members_discipline_check;
alter table public.team_members add constraint team_members_discipline_check
  check (discipline in ('striking', 'wrestling', 'bjj', 'conditioning'));

-- Oturumdaki antrenör bu takımda bu türü planlayabilir mi?
create or replace function public.coach_can_plan(p_team uuid, p_type text)
returns boolean language sql stable security definer set search_path = '' as $$
  select coalesce((
    select case
      when m.discipline = 'striking' then p_type in ('striking', 'sparring')
      when m.discipline in ('wrestling', 'bjj') then p_type in ('wrestling', 'bjj', 'sparring')
      when m.discipline = 'conditioning' then p_type in ('conditioning', 'strength', 'recovery')
      else p_type in ('striking', 'wrestling', 'bjj', 'sparring')
    end
    from public.team_members m
    where m.team_id = p_team and m.user_id = auth.uid() and m.status = 'active'
  ), false);
$$;

commit;
