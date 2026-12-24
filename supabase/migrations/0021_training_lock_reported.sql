-- RoundZero 0021: işaretlenmiş antrenman antrenöre kilitlenir (BR-16) ve
-- dövüşçü antrenmanı ancak bitince (başlangıç + süre) işaretler (BR-14).
-- Mevcut kayıtlara dokunulmaz.
begin;

-- 0019'daki gün kontrolünün yerine bitiş saati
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
     and old.scheduled_at + make_interval(mins => old.duration_min) > now() then
    raise exception 'antrenman bitmedi' using errcode = 'PT422';
  end if;
  return new;
end $$;

-- "Tamamlandı" veya "kaçırıldı" kaydı geçmiştir: antrenör değiştiremez, iptal edemez, silemez.
-- Dövüşçü kendi alanlarını düzeltebilir (sınırı guard_training_update koyar).
-- Yalnız uygulama kullanıcısı sınırlanır; hesap ve takım silme işlemleri etkilenmez.
create or replace function public.guard_training_locked()
returns trigger language plpgsql set search_path = '' as $$
begin
  if current_user = 'authenticated' and old.status in ('completed', 'missed')
     and public.my_role(old.team_id) is distinct from 'fighter' then
    raise exception 'işaretlenen antrenman değiştirilemez' using errcode = 'PT423';
  end if;
  if tg_op = 'DELETE' then return old; end if;
  return new;
end $$;

drop trigger if exists training_locked on public.training_sessions;
create trigger training_locked before update or delete on public.training_sessions
  for each row execute function public.guard_training_locked();

commit;
