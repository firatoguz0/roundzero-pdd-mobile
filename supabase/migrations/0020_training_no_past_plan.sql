-- RoundZero 0020: antrenman geçmiş bir güne planlanamaz, taşınamaz (BR-15).
-- Gün, Türkiye saatine göredir; bugün serbesttir. Geçmiş antrenmanın başlığı, notu
-- ve saati (gün değişmeden) düzeltilebilir. Mevcut kayıtlara dokunulmaz.
-- Yalnız uygulama kullanıcısı (authenticated) sınırlanır: SQL Editor ve test verisi etkilenmez.
begin;

create or replace function public.guard_training_day()
returns trigger language plpgsql set search_path = '' as $$
declare
  v_today date := (now() at time zone 'Europe/Istanbul')::date;
  v_day date := (new.scheduled_at at time zone 'Europe/Istanbul')::date;
begin
  if current_user = 'authenticated' and v_day < v_today
     and (tg_op = 'INSERT' or v_day is distinct from (old.scheduled_at at time zone 'Europe/Istanbul')::date) then
    raise exception 'geçmiş güne antrenman planlanamaz' using errcode = 'PT400';
  end if;
  return new;
end $$;

-- Adı "training_guard"dan sonra gelir: dövüşçü saati değiştirmeye kalkarsa önce 42501 alır.
drop trigger if exists training_no_past on public.training_sessions;
create trigger training_no_past before insert or update of scheduled_at on public.training_sessions
  for each row execute function public.guard_training_day();

commit;
