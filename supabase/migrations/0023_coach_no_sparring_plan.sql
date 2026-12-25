-- RoundZero 0023: Branş Antrenörü takvime sparring planlayamaz (karar 25.12.2026).
-- Sparring gününü Baş Antrenör planlar. Sparring sonucunu (sparring_sessions)
-- Branş Antrenörü yine girer; o izin değişmez. Mevcut kayıtlara dokunulmaz.
begin;

-- Oturumdaki antrenör bu takımda bu türü planlayabilir mi?
create or replace function public.coach_can_plan(p_team uuid, p_type text)
returns boolean language sql stable security definer set search_path = '' as $$
  select coalesce((
    select case
      when m.discipline = 'striking' then p_type = 'striking'
      when m.discipline in ('wrestling', 'bjj') then p_type in ('wrestling', 'bjj')
      else p_type in ('striking', 'wrestling', 'bjj')
    end
    from public.team_members m
    where m.team_id = p_team and m.user_id = auth.uid() and m.status = 'active'
  ), false);
$$;

commit;
