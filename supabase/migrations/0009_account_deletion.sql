-- Hesap silme kuralları (karar 16.12.2026, docs/06 "Hesap silme").
-- Kural tetikleyicide: silme nereden gelirse gelsin, aynı işlem içinde denetlenir.
begin;

-- Kişinin, başka üyeler varken tek Baş Antrenör olduğu bir takımın adı; yoksa null.
create or replace function public.blocking_team(p_user uuid)
returns text language sql stable security definer set search_path = '' as $$
  select t.name
  from public.team_members m
  join public.teams t on t.id = m.team_id
  where m.user_id = p_user and m.status = 'active' and m.is_head_coach
    and not exists (select 1 from public.team_members o          -- başka Baş Antrenör yok
                    where o.team_id = m.team_id and o.status = 'active'
                      and o.is_head_coach and o.user_id <> p_user)
    and exists (select 1 from public.team_members o             -- ama başka üye var
                where o.team_id = m.team_id and o.status = 'active' and o.user_id <> p_user)
  limit 1;
$$;
revoke execute on function public.blocking_team(uuid) from public, anon, authenticated;

-- Çağıran yalnız kendisi için sorar.
create or replace function public.account_deletion_blocker()
returns text language sql stable security definer set search_path = '' as $$
  select public.blocking_team(auth.uid());
$$;
revoke execute on function public.account_deletion_blocker() from public, anon;
grant execute on function public.account_deletion_blocker() to authenticated;

create or replace function public.guard_profile_delete()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  -- leave_team ve manage_member ile aynı kilit: kontrol ile silme arasına giremezler.
  perform 1 from public.teams t
  where t.id in (select team_id from public.team_members where user_id = old.id and status = 'active')
  order by t.id for update;

  if public.blocking_team(old.id) is not null then
    raise exception 'önce başka bir baş antrenör ata' using errcode = '23514';
  end if;

  -- Üyesiz kalacak takımın davet kodları iptal edilir (başka veri silinmez).
  update public.team_invites i set revoked_at = now()
  where i.revoked_at is null
    and i.team_id in (select m.team_id from public.team_members m
                      where m.user_id = old.id and m.status = 'active'
                        and not exists (select 1 from public.team_members o
                                        where o.team_id = m.team_id and o.status = 'active'
                                          and o.user_id <> old.id));
  return old;
end $$;

create trigger profile_delete_guard before delete on public.profiles
  for each row execute function public.guard_profile_delete();

commit;
