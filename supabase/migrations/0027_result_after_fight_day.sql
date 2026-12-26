-- RoundZero 0027: maç sonucu maç gününden önce girilemez (BR-18, karar 26.12.2026).
-- Uygulama düğmeyi göstermez; asıl kuralı burası uygular. Tetikleyici olduğu için
-- complete_fight dışında tabloya doğrudan yazmayı da kapsar.
-- Yalnız maç "bitti"ye geçerken bakar; önceden bitmiş maçlara dokunmaz.
begin;

create or replace function public.guard_fight_result()
returns trigger language plpgsql set search_path = '' as $$
begin
  if new.status = 'completed'
     and (tg_op = 'INSERT' or old.status <> 'completed')
     and new.fight_date > (now() at time zone 'Europe/Istanbul')::date then
    raise exception 'maç günü gelmeden sonuç girilemez' using errcode = '23514';
  end if;
  return new;
end $$;

create trigger fight_result_guard before insert or update on public.fights
for each row execute function public.guard_fight_result();

commit;
