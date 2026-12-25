-- RoundZero 0024: sparring bir antrenman türü değildir (karar 25.12.2026).
-- Baş ve Branş Antrenörü sparringi yalnız sparring kaydı olarak oluşturur (sparring_sessions).
-- Daha önce sparring türüyle planlanmış antrenmanlar kalır: görünür, işaretlenir, iptal edilir.
-- Yalnız uygulama kullanıcısı (authenticated) sınırlanır.
begin;

create or replace function public.guard_training_type()
returns trigger language plpgsql set search_path = '' as $$
begin
  if current_user = 'authenticated' and new.type = 'sparring'
     and (tg_op = 'INSERT' or old.type <> 'sparring') then
    raise exception 'sparring antrenman olarak planlanamaz' using errcode = '23514';
  end if;
  return new;
end $$;

drop trigger if exists training_no_sparring on public.training_sessions;
create trigger training_no_sparring before insert or update of type on public.training_sessions
  for each row execute function public.guard_training_type();

commit;
