-- RoundZero 0004: rapor view'ları
-- security_invoker: view'ı sorgulayanın RLS'i geçerlidir
begin;

-- Kamp ve hafta başına bir satır. Uyum = completed / (completed + missed)
create view public.v_training_summary with (security_invoker = true) as
select camp_id, team_id, fighter_id,
       date_trunc('week', scheduled_at at time zone 'Europe/Istanbul')::date as week_start,
       count(*) filter (where status = 'completed') as completed,
       count(*) filter (where status = 'missed') as missed,
       coalesce(sum(rpe * duration_min) filter (where status = 'completed'), 0) as weekly_load
from public.training_sessions
where camp_id is not null
group by 1, 2, 3, 4;

-- Kamp başına bir satır. Fark = vurulan − yenilen
create view public.v_sparring_summary with (security_invoker = true) as
select s.camp_id, s.team_id, s.fighter_id,
       count(r.id) as round_count,
       round(avg(r.rating), 1) as avg_rating,
       coalesce(sum(r.strikes_landed - r.strikes_absorbed), 0) as strike_diff
from public.sparring_sessions s
left join public.sparring_rounds r on r.sparring_id = s.id
where s.camp_id is not null
group by 1, 2, 3;

revoke all on public.v_training_summary, public.v_sparring_summary from anon, authenticated;
grant select on public.v_training_summary, public.v_sparring_summary to authenticated, service_role;

commit;
