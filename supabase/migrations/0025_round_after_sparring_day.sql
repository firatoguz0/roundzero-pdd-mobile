-- RoundZero 0025: raunt, sparring günü gelmeden girilemez (karar 25.12.2026, BR-17).
-- Raundu girilmiş sparring ileri bir güne taşınamaz. Gün, Türkiye saatine göredir; bugün serbesttir.
-- Partner, yoğunluk, not ve raundu olmayan kaydın tarihi her zaman değiştirilebilir.
-- Mevcut kayıtlara dokunulmaz. Yalnız uygulama kullanıcısı (authenticated) sınırlanır.
begin;

create or replace function public.guard_round_day()
returns trigger language plpgsql set search_path = '' as $$
declare
  v_date date;
begin
  if current_user = 'authenticated' then
    -- Kaydı yazamayan kullanıcı satırı bulamaz (RLS) ve 42501 alır; tarihi öğrenemez.
    -- "for share": raunt eklenirken kayıt aynı anda ileri tarihe taşınamasın.
    select s.session_date into v_date from public.sparring_sessions s
    where s.id = new.sparring_id for share;
    if v_date > (now() at time zone 'Europe/Istanbul')::date then
      raise exception 'sparring günü gelmedi' using errcode = 'PT422';
    end if;
  end if;
  return new;
end $$;

drop trigger if exists round_after_day on public.sparring_rounds;
create trigger round_after_day before insert or update on public.sparring_rounds
  for each row execute function public.guard_round_day();

create or replace function public.guard_sparring_move()
returns trigger language plpgsql set search_path = '' as $$
begin
  if current_user = 'authenticated'
     and new.session_date is distinct from old.session_date
     and new.session_date > (now() at time zone 'Europe/Istanbul')::date
     and exists (select 1 from public.sparring_rounds r where r.sparring_id = old.id) then
    raise exception 'raundu girilmiş sparring ileri tarihe taşınamaz' using errcode = 'PT423';
  end if;
  return new;
end $$;

drop trigger if exists sparring_no_future_move on public.sparring_sessions;
create trigger sparring_no_future_move before update of session_date on public.sparring_sessions
  for each row execute function public.guard_sparring_move();

commit;
