-- Kamp düzenleme ve iptal (adım 6c). İkisi de birden fazla satırı değiştirdiği
-- için tek işlemde yapılır. `security invoker`: RLS geçerli kalır; yalnız
-- kampı güncelleyebilen (Baş Antrenör) satırı "for update" ile kilitleyebilir.
begin;

-- Tarihler, hedef kilo, not ve haftalık hedefler. Okunan sürüm geri gönderilir;
-- arada başkası kaydettiyse version_check tetikleyicisi reddeder (PT409).
create or replace function public.update_camp(
  p_camp uuid, p_version int, p_start date, p_end date,
  p_target_kg numeric, p_notes text, p_targets jsonb)
returns void language plpgsql security invoker set search_path = '' as $$
declare v public.fight_camps;
begin
  select * into v from public.fight_camps where id = p_camp for update;
  if not found then
    raise exception 'yetkisiz' using errcode = '42501';
  end if;
  if v.status not in ('planned','active') then
    raise exception 'kapanmış kamp değiştirilemez' using errcode = '23514';
  end if;
  update public.fight_camps
  set start_date = p_start, end_date = p_end, target_weight_kg = p_target_kg,
      notes = p_notes, version = p_version
  where id = p_camp;

  delete from public.weight_targets where camp_id = p_camp;
  insert into public.weight_targets (camp_id, target_date, target_kg)
  select p_camp, x.target_date, x.target_kg
  from jsonb_to_recordset(coalesce(p_targets, '[]'::jsonb)) as x(target_date date, target_kg numeric);
end $$;

-- Silme yerine iptal: maç ve kamp birlikte "cancelled" olur.
create or replace function public.cancel_camp(p_camp uuid)
returns void language plpgsql security invoker set search_path = '' as $$
declare v public.fight_camps;
begin
  select * into v from public.fight_camps where id = p_camp for update;
  if not found then
    raise exception 'yetkisiz' using errcode = '42501';
  end if;
  if v.status not in ('planned','active') then
    raise exception 'kamp zaten kapanmış' using errcode = '23514';
  end if;
  update public.fights set status = 'cancelled' where id = v.fight_id and status = 'scheduled';
  if not found then
    raise exception 'maç iptal edilemez' using errcode = '23514';
  end if;
  update public.fight_camps set status = 'cancelled' where id = p_camp;
end $$;

revoke execute on function public.update_camp(uuid, int, date, date, numeric, text, jsonb) from public, anon;
grant execute on function public.update_camp(uuid, int, date, date, numeric, text, jsonb) to authenticated;
revoke execute on function public.cancel_camp(uuid) from public, anon;
grant execute on function public.cancel_camp(uuid) to authenticated;

commit;
