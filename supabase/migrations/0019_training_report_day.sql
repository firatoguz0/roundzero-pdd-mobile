-- RoundZero 0019: dövüşçü, günü gelmemiş antrenmanı işaretleyemez (BR-14).
-- Antrenman günü ve sonrasında işaretlemek serbesttir. Gün, Türkiye saatine göredir.
-- Mevcut kayıtlara dokunulmaz; tetikleyici (training_guard, 0003) aynı kalır.
begin;

create or replace function public.guard_training_update()
returns trigger language plpgsql set search_path = '' as $$
begin
  if public.my_role(old.team_id) = 'fighter' and (
       (to_jsonb(new) - array['status','rpe','fighter_note','version'])
       is distinct from (to_jsonb(old) - array['status','rpe','fighter_note','version'])
       or new.status = 'cancelled' or old.status = 'cancelled') then
    raise exception 'yetkisiz alan' using errcode = '42501';
  end if;
  if public.my_role(old.team_id) = 'fighter' and new.status in ('completed', 'missed')
     and (old.scheduled_at at time zone 'Europe/Istanbul')::date > (now() at time zone 'Europe/Istanbul')::date then
    raise exception 'antrenman günü gelmedi' using errcode = 'PT422';
  end if;
  return new;
end $$;

commit;
