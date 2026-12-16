-- Telefon ve rıza zamanı takım üyelerine görünmesin (docs/06, "Adım 4 düzeltmeleri").
-- RLS yalnız satırı seçebilir; sütunu gizlemek için sütun bazlı izin gerekir.

revoke select on public.profiles from authenticated;
grant select (id, full_name, avatar_url, created_at) on public.profiles to authenticated;

-- Kişi kendi satırının tamamını yalnız buradan okur.
create or replace function public.my_profile()
returns setof public.profiles
language sql stable security definer set search_path = '' as $$
  select * from public.profiles where id = auth.uid();
$$;

revoke execute on function public.my_profile() from public, anon;
grant execute on function public.my_profile() to authenticated;
