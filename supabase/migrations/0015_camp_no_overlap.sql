-- RoundZero 0015: bir dövüşçünün kampları zamanda çakışmaz (BR-04, karar 19.12.2026).
-- Kampın içeriği (antrenman, sparring, kilo) tarih aralığından geldiği için bir gün
-- en fazla bir kampa ait olmalı. İptal edilen kamp sayılmaz.
-- Kısıt (exclude) yerine tetikleyici: veritabanında zaten çakışan eski kamplar varsa
-- migration hata vermesin ve onlara dokunulmasın. Yalnız yeni kamp açılırken veya
-- tarihler değişirken denetlenir (eski çakışan kamp yine sonuçlandırılabilir).
begin;

create or replace function public.check_camp_overlap()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  if new.status = 'cancelled' then
    return new;
  end if;
  if tg_op = 'UPDATE'
     and new.start_date = old.start_date and new.end_date = old.end_date
     and old.status <> 'cancelled' then
    return new;
  end if;
  if exists (
    select 1 from public.fight_camps c
    where c.team_id = new.team_id and c.fighter_id = new.fighter_id
      and c.id <> new.id and c.status <> 'cancelled'
      and c.start_date <= new.end_date and new.start_date <= c.end_date
  ) then
    raise exception 'bu tarihlerde dövüşçünün başka kampı var' using errcode = '23P01';
  end if;
  return new;
end $$;
revoke execute on function public.check_camp_overlap() from public, anon, authenticated;

create trigger camp_no_overlap before insert or update of start_date, end_date, status
  on public.fight_camps for each row execute function public.check_camp_overlap();

commit;
