-- Telefon aynı takımın aktif üyelerine görünür (karar 16.12.2026).
-- Sütun yine tablodan okunamaz (0006): tablo izni verilseydi ayrılmış ve
-- çıkarılmış üyelerin numaraları da görünürdü. Yalnız bu fonksiyon döndürür.
begin;

create or replace function public.team_phones(p_team uuid)
returns table (user_id uuid, phone text)
language sql stable security definer set search_path = '' as $$
  select m.user_id, p.phone
  from public.team_members m
  join public.profiles p on p.id = m.user_id
  where m.team_id = p_team and m.status = 'active' and p.phone is not null
    and public.my_role(p_team) is not null                 -- çağıran aktif üye
    and (public.my_role(p_team) <> 'fighter'               -- dövüşçü, diğer
         or not m.is_fighter or m.user_id = auth.uid());   -- dövüşçüleri görmez
$$;

revoke execute on function public.team_phones(uuid) from public, anon;
grant execute on function public.team_phones(uuid) to authenticated;

commit;
