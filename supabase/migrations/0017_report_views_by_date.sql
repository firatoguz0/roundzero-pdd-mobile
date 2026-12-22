-- RoundZero 0017: rapor view'ları camp_id yerine kampın tarih aralığına göre sayar.
-- Kamp açılmadan önce girilen antrenman ve sparringde camp_id boştur; kamp detayı
-- gibi rapor da tarih aralığını esas alır (karar 19.12.2026).
-- security_invoker: view'ı sorgulayanın RLS'i geçerlidir (fight_camps dahil).
begin;

create or replace view public.v_training_summary with (security_invoker = true) as
select c.id as camp_id, t.team_id, t.fighter_id,
       date_trunc('week', t.scheduled_at at time zone 'Europe/Istanbul')::date as week_start,
       count(*) filter (where t.status = 'completed') as completed,
       count(*) filter (where t.status = 'missed') as missed,
       coalesce(sum(t.rpe * t.duration_min) filter (where t.status = 'completed'), 0) as weekly_load
from public.fight_camps c
join public.training_sessions t
  on t.team_id = c.team_id and t.fighter_id = c.fighter_id
 and (t.scheduled_at at time zone 'Europe/Istanbul')::date between c.start_date and c.end_date
group by c.id, t.team_id, t.fighter_id, 4;

-- Kamp başına bir satır. Fark = vurulan − yenilen
create or replace view public.v_sparring_summary with (security_invoker = true) as
select c.id as camp_id, s.team_id, s.fighter_id,
       count(r.id) as round_count,
       round(avg(r.rating), 1) as avg_rating,
       coalesce(sum(r.strikes_landed - r.strikes_absorbed), 0) as strike_diff
from public.fight_camps c
join public.sparring_sessions s
  on s.team_id = c.team_id and s.fighter_id = c.fighter_id
 and s.session_date between c.start_date and c.end_date
left join public.sparring_rounds r on r.sparring_id = s.id
group by c.id, s.team_id, s.fighter_id;

commit;
