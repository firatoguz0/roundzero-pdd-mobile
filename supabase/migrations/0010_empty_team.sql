-- Son kişi ayrılınca veya hesabını silince takım ne olur (karar 16.12.2026):
--   başka kimse hiç üye olmadıysa  → takım ve tüm kayıtları silinir ('delete')
--   eski üyeler varsa              → takım kalır, davet kodları iptal ('close')
--   başka aktif üye varsa          → yalnız kişi ayrılır ('leave')
-- Eski üyelerin kaydı korunur: ayrılan dövüşçü kendi geçmişini okur (FR-35).
begin;

create or replace function public.team_outcome(p_team uuid, p_user uuid)
returns text language sql stable security definer set search_path = '' as $$
  select case
    when exists (select 1 from public.team_members
                 where team_id = p_team and status = 'active' and user_id <> p_user) then 'leave'
    when exists (select 1 from public.team_members
                 where team_id = p_team and user_id <> p_user) then 'close'
    else 'delete' end;
$$;
revoke execute on function public.team_outcome(uuid, uuid) from public, anon, authenticated;

-- Uygulama onay penceresinde doğru uyarıyı göstermek için sorar; üye değilse null.
create or replace function public.leave_outcome(p_team uuid)
returns text language sql stable security definer set search_path = '' as $$
  select case when public.my_role(p_team) is not null
              then public.team_outcome(p_team, auth.uid()) end;
$$;
revoke execute on function public.leave_outcome(uuid) from public, anon;
grant execute on function public.leave_outcome(uuid) to authenticated;

create or replace function public.leave_team(p_team uuid)
returns void language plpgsql security definer set search_path = '' as $$
declare v_outcome text;
begin
  perform 1 from public.teams where id = p_team for update;
  if public.my_role(p_team) is null then
    return;
  end if;
  if public.my_role(p_team) = 'head_coach'
     and (select count(*) from public.team_members m join public.roles r on r.id = m.role_id
          where m.team_id = p_team and m.status = 'active' and r.code = 'head_coach') <= 1
     and (select count(*) from public.team_members where team_id = p_team and status = 'active') > 1 then
    raise exception 'önce başka bir baş antrenör ata' using errcode = '23514';
  end if;

  v_outcome := public.team_outcome(p_team, auth.uid());
  if v_outcome = 'delete' then
    delete from public.teams where id = p_team;  -- bağlı kayıtlar zincirleme silinir
    return;
  end if;
  if v_outcome = 'close' then
    update public.team_invites set revoked_at = now() where team_id = p_team and revoked_at is null;
  end if;
  update public.team_members set status = 'left', left_at = now()
  where user_id = auth.uid() and team_id = p_team and status = 'active';
end $$;

-- Hesap silmede aynı kural (0009'daki tetikleyicinin yerine geçer).
create or replace function public.guard_profile_delete()
returns trigger language plpgsql security definer set search_path = '' as $$
declare v_team uuid;
begin
  perform 1 from public.teams t
  where t.id in (select team_id from public.team_members where user_id = old.id and status = 'active')
  order by t.id for update;

  if public.blocking_team(old.id) is not null then
    raise exception 'önce başka bir baş antrenör ata' using errcode = '23514';
  end if;

  for v_team in select team_id from public.team_members where user_id = old.id and status = 'active' loop
    case public.team_outcome(v_team, old.id)
      when 'delete' then delete from public.teams where id = v_team;
      when 'close' then update public.team_invites set revoked_at = now()
                        where team_id = v_team and revoked_at is null;
      else null;
    end case;
  end loop;
  return old;
end $$;

commit;
