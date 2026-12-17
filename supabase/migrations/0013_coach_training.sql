-- RoundZero 0013: branş antrenörü kendi branşının antrenmanını planlar.
-- Striking → vuruş, sparring. Güreş veya BJJ → güreş, BJJ, sparring.
-- Branş seçilmemişse dördü de.
begin;

insert into public.role_permissions (role_id, permission_id)
select r.id, p.id
from public.roles r
cross join public.permissions p
where r.code = 'assistant_coach' and p.module = 'training' and p.action in ('create', 'update')
on conflict do nothing;

-- Oturumdaki antrenör bu takımda bu türü planlayabilir mi?
create or replace function public.coach_can_plan(p_team uuid, p_type text)
returns boolean language sql stable security definer set search_path = '' as $$
  select coalesce((
    select case
      when m.discipline = 'striking' then p_type in ('striking', 'sparring')
      when m.discipline in ('wrestling', 'bjj') then p_type in ('wrestling', 'bjj', 'sparring')
      else p_type in ('striking', 'wrestling', 'bjj', 'sparring')
    end
    from public.team_members m
    where m.team_id = p_team and m.user_id = auth.uid() and m.status = 'active'
  ), false);
$$;
revoke execute on function public.coach_can_plan(uuid, text) from public, anon;
grant execute on function public.coach_can_plan(uuid, text) to authenticated, service_role;

create policy ts_coach_ins on public.training_sessions as restrictive for insert to authenticated
  with check (public.my_role(team_id) <> 'assistant_coach' or public.coach_can_plan(team_id, type));
create policy ts_coach_upd on public.training_sessions as restrictive for update to authenticated
  using (public.my_role(team_id) <> 'assistant_coach' or public.coach_can_plan(team_id, type))
  with check (public.my_role(team_id) <> 'assistant_coach' or public.coach_can_plan(team_id, type));

commit;
