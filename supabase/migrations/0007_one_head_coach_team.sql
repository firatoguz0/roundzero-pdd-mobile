-- Bir kişi yalnız bir takımda Baş Antrenör olabilir (BR-01, karar 16.12.2026).
-- Başka takımlarda branş antrenörü veya fizyo olabilir.
begin;

-- Kuralı bozan kayıt varsa anlaşılır bir mesajla dur; hiçbir veri silinmez.
do $$
declare v_list text;
begin
  select string_agg(x.teams, '; ') into v_list
  from (
    select string_agg(t.name, ' + ' order by t.name) as teams
    from public.team_members m
    join public.roles r on r.id = m.role_id
    join public.teams t on t.id = m.team_id
    where m.status = 'active' and r.code = 'head_coach'
    group by m.user_id
    having count(*) > 1
  ) x;
  if v_list is not null then
    raise exception 'Aynı kişi birden fazla takımda Baş Antrenör: %. Önce uygulamadan birinden ayrıl, sonra bu dosyayı tekrar çalıştır.', v_list;
  end if;
end $$;

alter table public.team_members
  add column is_head_coach boolean not null default false;  -- tetikleyici doldurur

create or replace function public.set_is_fighter()
returns trigger language plpgsql set search_path = '' as $$
begin
  new.is_fighter := exists (select 1 from public.roles where id = new.role_id and code = 'fighter');
  new.is_head_coach := exists (select 1 from public.roles where id = new.role_id and code = 'head_coach');
  return new;
end $$;

-- Mevcut satırlar için tetikleyiciyi çalıştır.
update public.team_members set role_id = role_id;

-- Benzersiz indeks: aynı anda iki istek gelse de yalnız biri geçer.
create unique index team_members_one_head_coach
  on public.team_members (user_id) where status = 'active' and is_head_coach;

commit;
