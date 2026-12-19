-- RoundZero 0016: aynı dövüşçüde, kesişen tarihlerde aynı seviyede ikinci bir
-- kısıtlama bayrağı açılamaz (karar 19.12.2026). Baş Antrenör ve Fizyo aynı yasağı
-- ayrı ayrı koyarsa biri bitirilse de diğeri açık kalıyordu. Farklı seviyeler
-- ("Sparring Yasak" ve "Hafif Temas") birlikte olabilir.
--
-- Eski çakışan bayraklara dokunulmaz: tarih aralığı daralıyorsa (bayrak
-- bitiriliyorsa) denetlenmez.
--
-- AFTER tetikleyici: RLS denetiminden sonra çalışır; yetkisi olmayan kullanıcı
-- "bu bayrak var" bilgisini hata kodundan öğrenemez.
begin;

create or replace function public.check_restriction_overlap()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  if tg_op = 'UPDATE'
     and new.team_id = old.team_id and new.fighter_id = old.fighter_id
     and new.level = old.level
     and new.starts_on >= old.starts_on
     and coalesce(new.ends_on, 'infinity'::date) <= coalesce(old.ends_on, 'infinity'::date) then
    return null;
  end if;
  -- İki kişi aynı anda kaydederse biri diğerini beklesin.
  perform pg_advisory_xact_lock(
    hashtextextended(new.team_id::text || new.fighter_id::text || new.level, 0));
  if exists (
    select 1 from public.training_restrictions t
    where t.team_id = new.team_id and t.fighter_id = new.fighter_id
      and t.level = new.level and t.id <> new.id
      and t.starts_on <= coalesce(new.ends_on, 'infinity'::date)
      and new.starts_on <= coalesce(t.ends_on, 'infinity'::date)
  ) then
    raise exception 'bu tarihlerde aynı bayrak zaten var' using errcode = '23P01';
  end if;
  return null;
end $$;
revoke execute on function public.check_restriction_overlap() from public, anon, authenticated;

drop trigger if exists restriction_no_overlap on public.training_restrictions;
create trigger restriction_no_overlap
  after insert or update of team_id, fighter_id, level, starts_on, ends_on
  on public.training_restrictions
  for each row execute function public.check_restriction_overlap();

commit;
