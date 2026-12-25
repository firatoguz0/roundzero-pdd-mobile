-- RoundZero 0022: "Kondisyon" branşı kaldırılır (karar 25.12.2026).
-- Kondisyon, kuvvet ve toparlanmayı yalnız Baş Antrenör planlar.
-- Bu branştaki üyeler takımda kalır, branşları boşalır. Antrenman kayıtlarına dokunulmaz.
begin;

update public.team_members set discipline = null where discipline = 'conditioning';

alter table public.team_members drop constraint if exists team_members_discipline_check;
alter table public.team_members add constraint team_members_discipline_check
  check (discipline in ('striking', 'wrestling', 'bjj'));

-- Oturumdaki antrenör bu takımda bu türü planlayabilir mi?
create or replace function public.coach_can_plan(p_team uuid, p_type text)
returns boolean language sql stable security definer set search_path = '' as $$
  select coalesce((
    select case
      when m.discipline = 'striking' then p_type in ('striking', 'sparring')
      when m.discipline in ('wrestling', 'bjj') then p_type in ('wrestling', 'bjj', 'sparring')
      else p_type in ('striking', 'wrestling', 'bjj', 'sparring')
    end
    from public.team_members m
    where m.team_id = p_team and m.user_id = auth.uid() and m.status = 'active'
  ), false);
$$;

commit;
