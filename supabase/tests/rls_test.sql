-- RoundZero güvenlik testleri (docs/08-test-plan.md, SEC-01…17), pgTAP
-- Supabase SQL Editor'de dosyanın tamamını çalıştır (migration'lar ve seed'den sonra).
-- SONUÇ KIRMIZI HATA KUTUSUNDA "SONUÇ: ... geçti, ... kaldı" DİYE GÖRÜNÜR. Bu bilerek böyle:
-- hata işlemi geri aldığı için test verisi veritabanında kalmaz.
begin;
create extension if not exists pgtap with schema extensions;
set local search_path = public, extensions;

do $$
begin
  if not exists (select 1 from public.roles) or not exists (select 1 from public.weight_classes) then
    raise exception 'Önce supabase/seed.sql dosyasını çalıştır (başlangıç verisi yok).';
  end if;
end $$;

create temp table tap (n int generated always as identity, line text);
grant all on tap to anon, authenticated;

-- p null ise oturumsuz (anon)
create function pg_temp.login(p uuid) returns void language plpgsql as $$
begin
  perform set_config('request.jwt.claims', json_build_object('sub', p)::text, true);
  perform set_config('role', case when p is null then 'anon' else 'authenticated' end, true);
end $$;

insert into tap (line) select * from no_plan();

-- ── Test verisi ────────────────────────────────────────────────────────
-- 01 A baş, 02 A branş, 03 A fizyo + B branş, 04 dövüşçü1, 05 dövüşçü2,
-- 06 B baş, 07 B dövüşçü3, 08 A'dan çıkarılan fizyo, 09 A'dan ayrılan dövüşçü4
insert into auth.users (id, email, raw_user_meta_data)
select ('00000000-0000-4000-8000-00000000000' || i)::uuid, 'sec' || i || '@example.test',
       json_build_object('full_name', 'Test ' || i, 'health_consent', true)::jsonb
from generate_series(1, 9) i;

insert into teams (id, name) values
  ('aaaaaaaa-0000-4000-8000-000000000001', 'Takım A'),
  ('bbbbbbbb-0000-4000-8000-000000000001', 'Takım B');

insert into fighter_profiles (user_id) values
  ('00000000-0000-4000-8000-000000000004'), ('00000000-0000-4000-8000-000000000005'),
  ('00000000-0000-4000-8000-000000000007'), ('00000000-0000-4000-8000-000000000009');

insert into team_members (team_id, user_id, role_id)
select (case v.team when 'a' then 'aaaaaaaa' else 'bbbbbbbb' end || '-0000-4000-8000-000000000001')::uuid,
       ('00000000-0000-4000-8000-00000000000' || v.u)::uuid, r.id
from (values ('a',1,'head_coach'), ('a',2,'assistant_coach'), ('a',3,'physio_sc'), ('a',4,'fighter'),
             ('a',5,'fighter'), ('b',6,'head_coach'), ('b',7,'fighter'), ('b',3,'assistant_coach'),
             ('a',8,'physio_sc'), ('a',9,'fighter')) v(team, u, role)
join roles r on r.code = v.role;

insert into opponents (id, team_id, full_name) values
  ('10000000-0000-4000-8000-000000000001', 'aaaaaaaa-0000-4000-8000-000000000001', 'Rakip A'),
  ('10000000-0000-4000-8000-000000000002', 'bbbbbbbb-0000-4000-8000-000000000001', 'Rakip B');

insert into fights (id, team_id, fighter_id, opponent_id, weight_class_id, event_name, fight_date)
select ('20000000-0000-4000-8000-00000000000' || v.u)::uuid,
       (v.team || '-0000-4000-8000-000000000001')::uuid,
       ('00000000-0000-4000-8000-00000000000' || v.u)::uuid,
       ('10000000-0000-4000-8000-00000000000' || v.opp)::uuid,
       (select min(id) from weight_classes), 'Gala', current_date + 30
from (values ('aaaaaaaa',4,1), ('aaaaaaaa',5,1), ('bbbbbbbb',7,2), ('aaaaaaaa',9,1)) v(team, u, opp);

insert into fight_camps (id, fight_id, team_id, fighter_id, start_date, end_date, start_weight_kg, target_weight_kg)
select ('30000000-0000-4000-8000-00000000000' || right(fighter_id::text, 1))::uuid,
       id, team_id, fighter_id, current_date - 7, current_date + 30, 80, 70
from fights
-- Yalnız test takımları: veritabanındaki gerçek kayıtlara dokunulmaz.
where team_id in ('aaaaaaaa-0000-4000-8000-000000000001', 'bbbbbbbb-0000-4000-8000-000000000001');

insert into weight_targets (camp_id, target_date, target_kg)
select id, current_date + 7, 75 from fight_camps
where team_id in ('aaaaaaaa-0000-4000-8000-000000000001', 'bbbbbbbb-0000-4000-8000-000000000001');

insert into weight_logs (team_id, fighter_id, camp_id, period, weight_kg)
select team_id, fighter_id, id, 'evening', 78 from fight_camps
where team_id in ('aaaaaaaa-0000-4000-8000-000000000001', 'bbbbbbbb-0000-4000-8000-000000000001');

insert into injuries (id, team_id, fighter_id, category_id, severity)
values ('40000000-0000-4000-8000-000000000001', 'aaaaaaaa-0000-4000-8000-000000000001',
        '00000000-0000-4000-8000-000000000004', (select min(id) from injury_categories), 2);

insert into pain_reports (team_id, fighter_id, category_id, pain_level)
values ('aaaaaaaa-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000004',
        (select min(id) from injury_categories), 6);

insert into training_restrictions (team_id, fighter_id, level)
values ('aaaaaaaa-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000005', 'no_sparring');

insert into opponent_analyses (fight_id, summary) values
  ('20000000-0000-4000-8000-000000000004', 'Taslak 1'),
  ('20000000-0000-4000-8000-000000000009', 'Taslak 4');

update team_members set status = 'removed' where user_id = '00000000-0000-4000-8000-000000000008';

-- ── SEC-18 Rızasız hesap açılamaz (0005) ───────────────────────────────
insert into tap (line) select throws_ok($q$
  insert into auth.users (id, email, raw_user_meta_data)
  values ('00000000-0000-4000-8000-0000000000a1', 'rizasiz1@example.test', '{"full_name":"Rızasız"}'::jsonb)
$q$, '23514', null, 'SEC-18 rıza bilgisi olmadan hesap açılamaz');
insert into tap (line) select throws_ok($q$
  insert into auth.users (id, email, raw_user_meta_data)
  values ('00000000-0000-4000-8000-0000000000a2', 'rizasiz2@example.test', '{"full_name":"Rızasız","health_consent":false}'::jsonb)
$q$, '23514', null, 'SEC-18 rıza false ise hesap açılamaz');
insert into tap (line) select is(
  (select count(*) from public.profiles where health_consent_at is null), 0::bigint,
  'SEC-18 rızasız profil yok; tüm profillerde rıza zamanı dolu');
update team_members set status = 'left' where user_id = '00000000-0000-4000-8000-000000000009';

-- ── SEC-01 Oturumsuz ───────────────────────────────────────────────────
select pg_temp.login(null);
insert into tap (line) select throws_ok('select * from public.weight_logs', '42501', null, 'SEC-01 oturumsuz tartı okuyamaz');
insert into tap (line) select throws_ok('select * from public.roles', '42501', null, 'SEC-01 oturumsuz sistem tablosu okuyamaz');
insert into tap (line) select throws_ok($q$select public.create_team('X takım')$q$, '42501', null, 'SEC-01 oturumsuz takım kuramaz');

-- ── Kontrol: yetkili kişi veriyi görüyor (aşağıdaki "0 satır"lar anlamlı olsun) ──
select pg_temp.login('00000000-0000-4000-8000-000000000001');
insert into tap (line) select is((select count(*) from fight_camps), 2::bigint, 'A baş antrenörü aktif dövüşçülerin 2 kampını görür');
insert into tap (line) select is((select count(*) from weight_logs), 2::bigint, 'A baş antrenörü 2 tartı görür');

-- ── SEC-02 / 03 Takımlar arası ─────────────────────────────────────────
select pg_temp.login('00000000-0000-4000-8000-000000000006');
insert into tap (line) select is((select count(*) from fight_camps where team_id = 'aaaaaaaa-0000-4000-8000-000000000001'), 0::bigint, 'SEC-02 B, A kamplarını görmez');
insert into tap (line) select is((select count(*) from weight_logs where team_id = 'aaaaaaaa-0000-4000-8000-000000000001'), 0::bigint, 'SEC-02 B, A tartılarını görmez');
insert into tap (line) select is((select count(*) from opponents where team_id = 'aaaaaaaa-0000-4000-8000-000000000001'), 0::bigint, 'SEC-02 B, A rakiplerini görmez');

select pg_temp.login('00000000-0000-4000-8000-000000000001');
insert into tap (line) select throws_ok($q$
  select public.create_camp('aaaaaaaa-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000007',
    '10000000-0000-4000-8000-000000000001', 1, 'Gala', current_date + 40, 3, current_date, current_date + 40, 80, 70)
$q$, '42501', null, 'SEC-03 A, B dövüşçüsüne kamp açamaz');

-- ── SEC-04 / 05 / 06 / 10 / 11 Dövüşçü ─────────────────────────────────
select pg_temp.login('00000000-0000-4000-8000-000000000004');
insert into tap (line) select is((select count(*) from weight_logs where fighter_id = '00000000-0000-4000-8000-000000000005'), 0::bigint, 'SEC-04 takım arkadaşının tartısını okuyamaz');
insert into tap (line) select is((select count(*) from weight_targets), 1::bigint, 'SEC-04 yalnız kendi kilo hedefini görür');
insert into tap (line) select throws_ok($q$
  insert into public.weight_logs (team_id, fighter_id, period, weight_kg)
  values ('aaaaaaaa-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000005', 'morning', 70)
$q$, '42501', null, 'SEC-04 takım arkadaşına tartı yazamaz');
insert into tap (line) select is_empty($q$
  update public.weight_logs set weight_kg = 90 where fighter_id = '00000000-0000-4000-8000-000000000005' returning 1
$q$, 'SEC-04 takım arkadaşının tartısını değiştiremez');
insert into tap (line) select throws_ok('update public.team_members set role_id = 1', '42501', null, 'SEC-05 rolünü değiştiremez');
insert into tap (line) select throws_ok($q$select public.create_invite('aaaaaaaa-0000-4000-8000-000000000001', 'fighter')$q$, '42501', null, 'SEC-06 davet üretemez');
insert into tap (line) select throws_ok($q$
  select public.manage_member((select id from public.team_members where user_id = auth.uid()), 'head_coach', null, false)
$q$, '42501', null, 'SEC-06 üye yönetemez');
insert into tap (line) select throws_ok($q$
  insert into public.sparring_sessions (team_id, fighter_id, partner_name, intensity)
  values ('aaaaaaaa-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000004', 'P', 'light')
$q$, '42501', null, 'SEC-10 sparring ekleyemez');
insert into tap (line) select throws_ok($q$
  insert into public.injuries (team_id, fighter_id, category_id, severity)
  values ('aaaaaaaa-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000004', 1, 1)
$q$, '42501', null, 'SEC-10 sakatlık ekleyemez');
insert into tap (line) select is_empty($q$
  update public.fighter_profiles set nickname = 'x' where user_id = '00000000-0000-4000-8000-000000000005' returning 1
$q$, 'SEC-11 arkadaşının profilini değiştiremez');
insert into tap (line) select is((select count(*) from opponent_analyses), 0::bigint, 'Taslak analizi dövüşçü görmez');

-- ── SEC-07 / 08 Branş antrenörü ────────────────────────────────────────
select pg_temp.login('00000000-0000-4000-8000-000000000002');
insert into tap (line) select is((select count(*) from injuries), 0::bigint, 'SEC-07 branş antrenörü sakatlık görmez');
insert into tap (line) select is((select count(*) from pain_reports), 0::bigint, 'SEC-07 branş antrenörü ağrı görmez');
insert into tap (line) select is((select count(*) from weight_logs), 0::bigint, 'SEC-07 branş antrenörü tartı görmez');
insert into tap (line) select is((select count(*) from training_restrictions), 1::bigint, 'Branş antrenörü bayrağı görür');
insert into tap (line) select is((select count(*) from notifications where type = 'pain'), 0::bigint, 'Branş antrenörüne ağrı bildirimi gitmez');
insert into tap (line) select is_empty($q$update public.fight_camps set notes = 'x' returning 1$q$, 'SEC-08 branş antrenörü kamp güncelleyemez');
insert into tap (line) select throws_ok($q$
  insert into public.sparring_sessions (team_id, fighter_id, partner_name, intensity)
  values ('aaaaaaaa-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000005', 'P', 'light')
$q$, '23514', null, 'Sparring yasağı varken kayıt açılamaz');

-- ── SEC-09 / 13 ────────────────────────────────────────────────────────
select pg_temp.login('00000000-0000-4000-8000-000000000003');
insert into tap (line) select is_empty($q$update public.weight_logs set weight_kg = 90 returning 1$q$, 'SEC-09 fizyo tartı güncelleyemez');
insert into tap (line) select is((select count(*) from notifications where type = 'pain'), 1::bigint, 'Fizyo ağrı bildirimini alır');
insert into tap (line) select throws_ok($q$
  insert into public.notifications (user_id, type, title) values (auth.uid(), 'team', 'x')
$q$, '42501', null, 'SEC-13 istemci bildirim ekleyemez');
insert into tap (line) select throws_ok($q$
  select public.notify_roles('aaaaaaaa-0000-4000-8000-000000000001', array['head_coach'], 'team', 'x', 'x', null)
$q$, '42501', null, 'SEC-13 notify_roles çağrılamaz');
insert into tap (line) select throws_ok($q$update public.pain_reports set pain_level = 1$q$, '42501', null, 'Ağrı bildiriminin içeriği değiştirilemez');

-- ── SEC-14 / 17 İki takımlı kişi ───────────────────────────────────────
insert into tap (line) select throws_ok($q$
  insert into public.injuries (team_id, fighter_id, category_id, severity)
  values ('bbbbbbbb-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000007', 1, 1)
$q$, '42501', null, 'SEC-14 A''daki fizyo yetkisi B''de geçmez');
insert into tap (line) select is((select count(*) from weight_logs where team_id = 'bbbbbbbb-0000-4000-8000-000000000001'), 0::bigint, 'SEC-14 B''de tartı görmez');
insert into tap (line) select throws_ok($q$
  update public.injuries set team_id = 'bbbbbbbb-0000-4000-8000-000000000001'
$q$, '42501', null, 'SEC-17 team_id değiştirilemez');

-- ── SEC-12 Çıkarılan üye ───────────────────────────────────────────────
select pg_temp.login('00000000-0000-4000-8000-000000000008');
insert into tap (line) select is((select count(*) from fight_camps), 0::bigint, 'SEC-12 çıkarılan üye kamp görmez');
insert into tap (line) select is((select count(*) from notifications), 0::bigint, 'SEC-12 çıkarılan üye eski takım bildirimini görmez');

-- ── SEC-15 Ayrılan dövüşçü ─────────────────────────────────────────────
select pg_temp.login('00000000-0000-4000-8000-000000000009');
insert into tap (line) select is((select count(*) from weight_logs), 1::bigint, 'Ayrılan dövüşçü kendi geçmişini okur');
insert into tap (line) select is_empty($q$update public.weight_logs set weight_kg = 90 returning 1$q$, 'SEC-15 ayrılan dövüşçü eski kaydı değiştiremez');
insert into tap (line) select is((select count(*) from opponent_analyses), 0::bigint, 'SEC-15 ayrılan dövüşçü taslak analizi görmez');

-- ── SEC-30 Baş Antrenör sakatlığı okur, yazamaz; bayrak koyabilir (0014) ──
select pg_temp.login('00000000-0000-4000-8000-000000000001');
insert into tap (line) select is((select count(*) from injuries), 1::bigint, 'SEC-30 baş antrenör sakatlığı okur');
insert into tap (line) select throws_ok($q$
  insert into public.injuries (team_id, fighter_id, category_id, severity)
  values ('aaaaaaaa-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000004', 1, 1)
$q$, '42501', null, 'SEC-30 baş antrenör sakatlık açamaz');
insert into tap (line) select is_empty($q$
  update public.injuries set severity = 5 returning 1
$q$, 'SEC-30 baş antrenör sakatlık güncelleyemez');
insert into tap (line) select throws_ok($q$
  insert into public.injury_updates (injury_id, author_id, status, note)
  values ('40000000-0000-4000-8000-000000000001', auth.uid(), 'healed', 'x')
$q$, '42501', null, 'SEC-30 baş antrenör rehabilitasyon notu yazamaz');
insert into tap (line) select lives_ok($q$
  insert into public.training_restrictions (team_id, fighter_id, level)
  values ('aaaaaaaa-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000004', 'light_contact')
$q$, 'SEC-30 baş antrenör bayrak koyabilir');
select pg_temp.login('00000000-0000-4000-8000-000000000003');
insert into tap (line) select lives_ok($q$
  insert into public.injury_updates (injury_id, author_id, status, note)
  values ('40000000-0000-4000-8000-000000000001', auth.uid(), 'recovering', 'x')
$q$, 'SEC-30 fizyo rehabilitasyon notu yazabilir');

-- ── SEC-16 Sürüm kontrolü ──────────────────────────────────────────────
select pg_temp.login('00000000-0000-4000-8000-000000000001');
insert into tap (line) select throws_ok($q$
  update public.fight_camps set notes = 'x', version = 99 where id = '30000000-0000-4000-8000-000000000004'
$q$, 'PT409', null, 'SEC-16 eski sürümle güncelleme reddedilir');

-- ── SEC-19 Telefon ve rıza zamanı gizli (0006) ─────────────────────────
select pg_temp.login('00000000-0000-4000-8000-000000000001');
insert into tap (line) select throws_ok('select phone from public.profiles', '42501', null, 'SEC-19 başkasının telefonu okunamaz');
insert into tap (line) select throws_ok('select health_consent_at from public.profiles', '42501', null, 'SEC-19 rıza zamanı okunamaz');
insert into tap (line) select is(
  (select full_name from public.profiles where id = '00000000-0000-4000-8000-000000000004'), 'Test 4',
  'SEC-19 takım üyesinin adı okunur');
insert into tap (line) select is(
  (select id from public.my_profile()), '00000000-0000-4000-8000-000000000001'::uuid,
  'SEC-19 my_profile yalnız kendi satırını döndürür');
select pg_temp.login(null);
insert into tap (line) select throws_ok('select * from public.my_profile()', '42501', null, 'SEC-19 oturumsuz my_profile çağıramaz');

-- ── SEC-21 Telefon yalnız aktif takım arkadaşlarına (0008) ─────────────
reset role;
update public.profiles set phone = '555000000' || right(id::text, 1);
select pg_temp.login('00000000-0000-4000-8000-000000000001');
insert into tap (line) select is((select count(*) from public.team_phones('aaaaaaaa-0000-4000-8000-000000000001')), 5::bigint,
  'SEC-21 Baş Antrenör 5 aktif üyenin telefonunu görür (ayrılan ve çıkarılan yok)');
select pg_temp.login('00000000-0000-4000-8000-000000000004');
insert into tap (line) select is((select count(*) from public.team_phones('aaaaaaaa-0000-4000-8000-000000000001')), 4::bigint,
  'SEC-21 dövüşçü ekibi ve kendini görür, diğer dövüşçüyü görmez');
select pg_temp.login('00000000-0000-4000-8000-000000000006');
insert into tap (line) select is((select count(*) from public.team_phones('aaaaaaaa-0000-4000-8000-000000000001')), 0::bigint,
  'SEC-21 başka takım telefon göremez');
select pg_temp.login('00000000-0000-4000-8000-000000000008');
insert into tap (line) select is((select count(*) from public.team_phones('aaaaaaaa-0000-4000-8000-000000000001')), 0::bigint,
  'SEC-21 çıkarılan üye telefon göremez');

-- ── SEC-20 Tek takımda Baş Antrenörlük (0007) ──────────────────────────
reset role;
insert into tap (line) select throws_ok($q$
  insert into public.team_members (team_id, user_id, role_id)
  select 'bbbbbbbb-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000001', id
  from public.roles where code = 'head_coach'
$q$, '23505', null, 'SEC-20 ikinci takımda Baş Antrenör olunamaz');
insert into tap (line) select lives_ok($q$
  insert into public.team_members (team_id, user_id, role_id)
  select 'aaaaaaaa-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000006', id
  from public.roles where code = 'assistant_coach'
$q$, 'SEC-20 Baş Antrenör başka takımda branş antrenörü olabilir');
select pg_temp.login('00000000-0000-4000-8000-000000000001');
insert into tap (line) select throws_ok($q$select public.create_team('İkinci takım')$q$, '23505', null,
  'SEC-20 Baş Antrenör ikinci takım kuramaz');

-- ── SEC-33 Rakip analizi: ortak düzenleme, taslak ve yayın ─────────────
select pg_temp.login('00000000-0000-4000-8000-000000000002'); -- branş antrenörü
insert into tap (line) select lives_ok($q$
  update public.opponent_analyses set summary = 'Ortak', version = 1 where fight_id = '20000000-0000-4000-8000-000000000004'
$q$, 'SEC-33 branş antrenörü analizi düzenler');
insert into tap (line) select is((select count(*) from public.opponent_analyses where summary = 'Ortak'), 1::bigint,
  'SEC-33 düzenleme kaydedildi');
insert into tap (line) select throws_ok($q$
  update public.opponent_analyses set summary = 'Eski', version = 1 where fight_id = '20000000-0000-4000-8000-000000000004'
$q$, 'PT409', null, 'SEC-33 eski sürümle analiz ezilmez');
insert into tap (line) select lives_ok($q$
  insert into public.round_analyses (analysis_id, round_no, plan)
  values ((select id from public.opponent_analyses where fight_id = '20000000-0000-4000-8000-000000000004'), 1, 'Mesafe')
$q$, 'SEC-33 raunt eklenir');
insert into tap (line) select throws_ok($q$
  insert into public.round_analyses (analysis_id, round_no) values ((select id from public.opponent_analyses where fight_id = '20000000-0000-4000-8000-000000000004'), 1)
$q$, '23505', null, 'SEC-33 aynı raunt ikinci kez eklenemez');
insert into tap (line) select throws_ok($q$
  update public.round_analyses set plan = 'Eski', version = 9 where analysis_id = (select id from public.opponent_analyses where fight_id = '20000000-0000-4000-8000-000000000004')
$q$, 'PT409', null, 'SEC-33 eski sürümle raunt ezilmez');
insert into tap (line) select throws_ok($q$
  insert into public.opponent_analyses (fight_id, summary) values ('20000000-0000-4000-8000-000000000004', 'İkinci')
$q$, '23505', null, 'SEC-33 maça ikinci analiz açılamaz');
select pg_temp.login('00000000-0000-4000-8000-000000000003'); -- A takımında fizyo
insert into tap (line) select is((select count(*) from public.opponent_analyses where fight_id = '20000000-0000-4000-8000-000000000004'), 0::bigint,
  'SEC-33 fizyo analizi görmez');
select pg_temp.login('00000000-0000-4000-8000-000000000007'); -- B takımının dövüşçüsü (A ile bağı yok)
insert into tap (line) select is((select count(*) from public.opponent_analyses where fight_id = '20000000-0000-4000-8000-000000000004'), 0::bigint,
  'SEC-33 başka takım görmez');
select pg_temp.login('00000000-0000-4000-8000-000000000004'); -- maçın dövüşçüsü
insert into tap (line) select is((select count(*) from public.round_analyses), 0::bigint,
  'SEC-33 dövüşçü taslak rauntu görmez');
select pg_temp.login('00000000-0000-4000-8000-000000000002');
insert into tap (line) select lives_ok($q$
  update public.opponent_analyses set is_published = true, version = 2 where fight_id = '20000000-0000-4000-8000-000000000004'
$q$, 'SEC-33 branş antrenörü yayınlar');
select pg_temp.login('00000000-0000-4000-8000-000000000004');
insert into tap (line) select is((select count(*) from public.opponent_analyses), 1::bigint,
  'SEC-33 yayınlanan planı dövüşçü görür');
insert into tap (line) select is((select count(*) from public.round_analyses), 1::bigint,
  'SEC-33 dövüşçü yayınlanan rauntu görür');
insert into tap (line) select is((select count(*) from public.notifications where type = 'analysis'), 1::bigint,
  'SEC-33 dövüşçüye bildirim gider');
insert into tap (line) select is_empty($q$
  update public.opponent_analyses set summary = 'x' returning 1
$q$, 'SEC-33 dövüşçü analizi değiştiremez');
insert into tap (line) select is_empty($q$
  update public.round_analyses set plan = 'x' returning 1
$q$, 'SEC-33 dövüşçü rauntu değiştiremez');
insert into tap (line) select is_empty($q$
  delete from public.round_analyses returning 1
$q$, 'SEC-33 dövüşçü raunt silemez');
insert into tap (line) select throws_ok($q$
  insert into public.round_analyses (analysis_id, round_no) values ((select id from public.opponent_analyses where fight_id = '20000000-0000-4000-8000-000000000004'), 2)
$q$, '42501', null, 'SEC-33 dövüşçü raunt ekleyemez');
select pg_temp.login('00000000-0000-4000-8000-000000000005'); -- başka dövüşçü
insert into tap (line) select is((select count(*) from public.opponent_analyses), 0::bigint,
  'SEC-33 başka dövüşçü yayınlanmış planı görmez');

-- ── SEC-22 Hesap silme (0009) ──────────────────────────────────────────
select pg_temp.login('00000000-0000-4000-8000-000000000001');
insert into tap (line) select is(public.account_deletion_blocker(), 'Takım A', 'SEC-22 tek Baş Antrenöre engel bildirilir');
select pg_temp.login('00000000-0000-4000-8000-000000000004');
insert into tap (line) select is(public.account_deletion_blocker(), null, 'SEC-22 dövüşçüye engel yok');
insert into tap (line) select throws_ok($q$select public.blocking_team('00000000-0000-4000-8000-000000000001')$q$, '42501', null,
  'SEC-22 başkası için sorulamaz');
reset role;
select set_config('request.jwt.claims', '{}', true);
insert into tap (line) select throws_ok($q$delete from auth.users where id = '00000000-0000-4000-8000-000000000001'$q$, '23514', null,
  'SEC-22 tek Baş Antrenör silinemez');
insert into tap (line) select lives_ok($q$delete from auth.users where id = '00000000-0000-4000-8000-000000000004'$q$,
  'SEC-22 verisi olan dövüşçü silinir');
insert into tap (line) select is((select count(*) from public.fighter_profiles where user_id = '00000000-0000-4000-8000-000000000004')
  + (select count(*) from public.fights where fighter_id = '00000000-0000-4000-8000-000000000004'), 0::bigint,
  'SEC-22 dövüşçünün kayıtları kalmaz');
-- 02, C'nin tek aktif üyesi ama C'de eski üye (09) var; C2'de hiç başkası olmadı
insert into public.teams (id, name) values ('cccccccc-0000-4000-8000-000000000001', 'Takım C'), ('cccccccc-0000-4000-8000-000000000002', 'Takım C2');
insert into public.team_members (team_id, user_id, role_id, status) values
  ('cccccccc-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000002', (select id from public.roles where code = 'head_coach'), 'active'), ('cccccccc-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000009', (select id from public.roles where code = 'fighter'), 'left'),
  ('cccccccc-0000-4000-8000-000000000002', '00000000-0000-4000-8000-000000000002', (select id from public.roles where code = 'physio_sc'), 'active');
insert into public.team_invites (team_id, role_id, code, expires_at, max_uses)
  select 'cccccccc-0000-4000-8000-000000000001', id, 'SEC22CODE1', now() + interval '1 day', 1 from public.roles where code = 'fighter';
insert into tap (line) select lives_ok($q$delete from auth.users where id = '00000000-0000-4000-8000-000000000002'$q$,
  'SEC-22 takımda tek üye olan silinir');
insert into tap (line) select is((select count(*) from public.team_invites
  where code = 'SEC22CODE1' and revoked_at is not null), 1::bigint, 'SEC-22 eski üyeli takım kalır, kodu iptal');
insert into tap (line) select is((select count(*) from public.teams where id = 'cccccccc-0000-4000-8000-000000000002'), 0::bigint,
  'SEC-22 kimsenin olmadığı takım silinir');

-- ── SEC-23 Son kişi ayrılınca takım (0010) ─────────────────────────────
-- D: yalnız 03 vardı. E: 03 aktif, 08 eskiden üye.
insert into public.teams (id, name) values ('dddddddd-0000-4000-8000-000000000001', 'Takım D'), ('eeeeeeee-0000-4000-8000-000000000001', 'Takım E');
insert into public.team_members (team_id, user_id, role_id, status) values
  ('dddddddd-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000003', (select id from public.roles where code = 'physio_sc'), 'active'),
  ('eeeeeeee-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000003', (select id from public.roles where code = 'physio_sc'), 'active'), ('eeeeeeee-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000008', (select id from public.roles where code = 'physio_sc'), 'left');
insert into public.team_invites (team_id, role_id, code, expires_at, max_uses)
  select 'eeeeeeee-0000-4000-8000-000000000001', id, 'SEC23CODE1', now() + interval '1 day', 1 from public.roles where code = 'fighter';
select pg_temp.login('00000000-0000-4000-8000-000000000003');
insert into tap (line) select is(public.leave_outcome('dddddddd-0000-4000-8000-000000000001'), 'delete', 'SEC-23 tek kişilik takımda uyarı: silinecek');
insert into tap (line) select is(public.leave_outcome('eeeeeeee-0000-4000-8000-000000000001'), 'close', 'SEC-23 eski üyeli takımda uyarı: kapanacak');
insert into tap (line) select is(public.leave_outcome('aaaaaaaa-0000-4000-8000-000000000001'), 'leave', 'SEC-23 dolu takımda normal ayrılma');
insert into tap (line) select lives_ok($q$select public.leave_team('dddddddd-0000-4000-8000-000000000001')$q$, 'SEC-23 son kişi ayrılır');
insert into tap (line) select lives_ok($q$select public.leave_team('eeeeeeee-0000-4000-8000-000000000001')$q$, 'SEC-23 eski üyeli takımdan son kişi ayrılır');
select pg_temp.login('00000000-0000-4000-8000-000000000006');
insert into tap (line) select is(public.leave_outcome('dddddddd-0000-4000-8000-000000000001'), null, 'SEC-23 üye olmayana sonuç verilmez');
reset role;
insert into tap (line) select is((select count(*) from public.teams where id = 'dddddddd-0000-4000-8000-000000000001'), 0::bigint, 'SEC-23 kimsenin olmadığı takım silindi');
insert into tap (line) select is((select count(*) from public.teams where id = 'eeeeeeee-0000-4000-8000-000000000001'), 1::bigint, 'SEC-23 eski üyeli takım kaldı');
insert into tap (line) select is((select count(*) from public.team_invites where code = 'SEC23CODE1' and revoked_at is null),
  0::bigint, 'SEC-23 kalan takımın kodu iptal');

-- ── SEC-24 Kamp düzenleme ve iptal (0011) ──────────────────────────────
select pg_temp.login('00000000-0000-4000-8000-000000000003');
insert into tap (line) select throws_ok($q$select public.update_camp('30000000-0000-4000-8000-000000000005', 1, current_date - 7, current_date + 30, 71, 'not', '[{"target_date":"2030-01-01","target_kg":72}]'::jsonb)$q$, '42501', null, 'SEC-24 fizyo kampı değiştiremez');
insert into tap (line) select throws_ok($q$select public.cancel_camp('30000000-0000-4000-8000-000000000005')$q$, '42501', null, 'SEC-24 fizyo iptal edemez');
select pg_temp.login('00000000-0000-4000-8000-000000000005');
insert into tap (line) select throws_ok($q$select public.update_camp('30000000-0000-4000-8000-000000000005', 1, current_date - 7, current_date + 30, 71, 'not', '[{"target_date":"2030-01-01","target_kg":72}]'::jsonb)$q$, '42501', null, 'SEC-24 dövüşçü kampı değiştiremez');
insert into tap (line) select throws_ok($q$select public.cancel_camp('30000000-0000-4000-8000-000000000005')$q$, '42501', null, 'SEC-24 dövüşçü iptal edemez');
select pg_temp.login('00000000-0000-4000-8000-000000000006');
insert into tap (line) select throws_ok($q$select public.update_camp('30000000-0000-4000-8000-000000000005', 1, current_date - 7, current_date + 30, 71, 'not', '[{"target_date":"2030-01-01","target_kg":72}]'::jsonb)$q$, '42501', null, 'SEC-24 başka takımın Baş Antrenörü kampı değiştiremez');
insert into tap (line) select throws_ok($q$select public.cancel_camp('30000000-0000-4000-8000-000000000005')$q$, '42501', null, 'SEC-24 başka takımın Baş Antrenörü iptal edemez');
select pg_temp.login('00000000-0000-4000-8000-000000000001');
insert into tap (line) select lives_ok($q$select public.update_camp('30000000-0000-4000-8000-000000000005', 1, current_date - 7, current_date + 30, 71, 'not', '[{"target_date":"2030-01-01","target_kg":72}]'::jsonb)$q$, 'SEC-24 Baş Antrenör kampı günceller');
insert into tap (line) select is((select count(*) from public.weight_targets where camp_id = '30000000-0000-4000-8000-000000000005'), 1::bigint, 'SEC-24 hedefler yenisiyle değişir');
insert into tap (line) select throws_ok($q$select public.update_camp('30000000-0000-4000-8000-000000000005', 1, current_date - 7, current_date + 30, 71, 'not', '[{"target_date":"2030-01-01","target_kg":72}]'::jsonb)$q$, 'PT409', null, 'SEC-24 eski sürümle kayıt reddedilir');
insert into tap (line) select lives_ok($q$select public.cancel_camp('30000000-0000-4000-8000-000000000005')$q$, 'SEC-24 Baş Antrenör iptal eder');
insert into tap (line) select is((select f.status || '/' || c.status from public.fight_camps c join public.fights f on f.id = c.fight_id where c.id = '30000000-0000-4000-8000-000000000005'), 'cancelled/cancelled', 'SEC-24 maç ve kamp birlikte iptal');
insert into tap (line) select throws_ok($q$select public.cancel_camp('30000000-0000-4000-8000-000000000005')$q$, '23514', null, 'SEC-24 iptal edilen kamp yeniden iptal edilemez');
insert into tap (line) select throws_ok($q$select public.update_camp('30000000-0000-4000-8000-000000000005', 1, current_date - 7, current_date + 30, 71, 'not', '[{"target_date":"2030-01-01","target_kg":72}]'::jsonb)$q$, '23514', null, 'SEC-24 iptal edilen kamp değiştirilemez');

-- ── SEC-25 Son kesme (0012) ────────────────────────────────────────────
-- B kampı: başlangıç 80 kg, hedef 70 kg, bitiş (tartı günü) bugün + 30
select pg_temp.login('00000000-0000-4000-8000-000000000006');
insert into tap (line) select throws_ok($q$select public.update_camp('30000000-0000-4000-8000-000000000007', 1, current_date - 7, current_date + 30, 70, null, '[]'::jsonb, current_date + 27, 85)$q$, '23514', null, 'SEC-25 kesme kilosu başlangıç kilosundan büyük olamaz');
insert into tap (line) select throws_ok($q$select public.update_camp('30000000-0000-4000-8000-000000000007', 1, current_date - 7, current_date + 30, 70, null, '[]'::jsonb, current_date + 30, 72)$q$, '23514', null, 'SEC-25 kesme tartı gününde başlayamaz');
insert into tap (line) select throws_ok($q$select public.update_camp('30000000-0000-4000-8000-000000000007', 1, current_date - 7, current_date + 30, 70, null, '[]'::jsonb, current_date + 27, null)$q$, '23514', null, 'SEC-25 kesme tarihi kilosuz girilemez');
insert into tap (line) select lives_ok($q$select public.update_camp('30000000-0000-4000-8000-000000000007', 1, current_date - 7, current_date + 30, 70, null,
  jsonb_build_array(jsonb_build_object('target_date', current_date + 27, 'target_kg', 72),
                    jsonb_build_object('target_date', current_date + 30, 'target_kg', 70)),
  current_date + 27, 72)$q$, 'SEC-25 Baş Antrenör kesmeli plan kaydeder');
select pg_temp.login('00000000-0000-4000-8000-000000000007');
-- İkisi de günün hedefinin (72) %2'sinden fazla üstünde; ikincisi kesme döneminde
insert into weight_logs (id, team_id, fighter_id, log_date, period, weight_kg) values
  ('50000000-0000-4000-8000-000000000001', 'bbbbbbbb-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000007', current_date, 'morning', 80),
  ('50000000-0000-4000-8000-000000000002', 'bbbbbbbb-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000007', current_date + 28, 'morning', 80);
reset role;
insert into tap (line) select is((select count(*) from public.notifications where type = 'weight' and related_id = '50000000-0000-4000-8000-000000000001'), 1::bigint, 'SEC-25 kesmeden önce hedef üstü tartı bildirim üretir');
insert into tap (line) select is((select count(*) from public.notifications where type = 'weight' and related_id = '50000000-0000-4000-8000-000000000002'), 0::bigint, 'SEC-25 kesme döneminde bildirim yok');

-- ── SEC-26 Resmi tartı (0012) ──────────────────────────────────────────
select pg_temp.login('00000000-0000-4000-8000-000000000007');
insert into tap (line) select throws_ok($q$
  insert into public.weight_logs (team_id, fighter_id, log_date, period, weight_kg)
  values ('bbbbbbbb-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000007', current_date + 30, 'weigh_in', 70)
$q$, '42501', null, 'SEC-26 dövüşçü resmi tartı giremez');
select pg_temp.login('00000000-0000-4000-8000-000000000006');
insert into tap (line) select lives_ok($q$
  insert into public.weight_logs (team_id, fighter_id, camp_id, log_date, period, weight_kg)
  values ('bbbbbbbb-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000007',
          '30000000-0000-4000-8000-000000000007', current_date + 30, 'weigh_in', 70.5)
$q$, 'SEC-26 Baş Antrenör resmi tartı girer');
select pg_temp.login('00000000-0000-4000-8000-000000000007');
insert into tap (line) select is((select count(*) from weight_logs where period = 'weigh_in'), 1::bigint, 'SEC-26 dövüşçü kendi resmi tartısını görür');
insert into tap (line) select is_empty($q$update public.weight_logs set weight_kg = 69 where period = 'weigh_in' returning 1$q$, 'SEC-26 dövüşçü resmi tartıyı değiştiremez');
insert into tap (line) select is_empty($q$delete from public.weight_logs where period = 'weigh_in' returning 1$q$, 'SEC-26 dövüşçü resmi tartıyı silemez');
select pg_temp.login('00000000-0000-4000-8000-000000000003');
insert into tap (line) select is((select count(*) from weight_logs where period = 'weigh_in'), 0::bigint, 'SEC-26 branş antrenörü resmi tartıyı görmez');

-- ── SEC-27 Antrenman (adım 8a) ─────────────────────────────────────────
-- Buraya gelindiğinde 02 ve 04 silindi; A'da Baş Antrenör 01, fizyo 03,
-- branş antrenörü 06 (SEC-20), dövüşçü 05.
select pg_temp.login('00000000-0000-4000-8000-000000000001');
insert into tap (line) select lives_ok($q$
  insert into public.training_sessions (id, team_id, fighter_id, type, title, scheduled_at, duration_min)
  values ('60000000-0000-4000-8000-000000000001', 'aaaaaaaa-0000-4000-8000-000000000001',
          '00000000-0000-4000-8000-000000000005', 'wrestling', 'Güreş', now(), 60)
$q$, 'SEC-27 Baş Antrenör güreş antrenmanı planlar');
insert into tap (line) select throws_ok($q$
  insert into public.training_sessions (team_id, fighter_id, type, title, scheduled_at, duration_min)
  values ('aaaaaaaa-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000005', 'striking', 'X', now(), 5)
$q$, '23514', null, 'SEC-27 süre 10–300 dışı reddedilir');
insert into tap (line) select lives_ok($q$
  insert into public.training_sessions (id, team_id, fighter_id, type, title, scheduled_at, duration_min)
  values ('60000000-0000-4000-8000-000000000002', 'aaaaaaaa-0000-4000-8000-000000000001',
          '00000000-0000-4000-8000-000000000005', 'conditioning', 'Koşu', now(), 45)
$q$, 'SEC-27 Baş Antrenör kondisyon antrenmanı planlar');
select pg_temp.login('00000000-0000-4000-8000-000000000003');
insert into tap (line) select throws_ok($q$
  insert into public.training_sessions (team_id, fighter_id, type, title, scheduled_at, duration_min)
  values ('aaaaaaaa-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000005', 'wrestling', 'X', now(), 60)
$q$, '42501', null, 'SEC-27 fizyo güreş antrenmanı oluşturamaz');
insert into tap (line) select throws_ok($q$
  insert into public.training_sessions (team_id, fighter_id, type, title, scheduled_at, duration_min)
  values ('aaaaaaaa-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000005', 'conditioning', 'X', now(), 60)
$q$, '42501', null, 'SEC-27 fizyo kondisyon antrenmanı oluşturamaz (0018)');
insert into tap (line) select throws_ok($q$
  insert into public.training_sessions (team_id, fighter_id, type, title, scheduled_at, duration_min)
  values ('aaaaaaaa-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000005', 'recovery', 'X', now(), 60)
$q$, '42501', null, 'SEC-27 fizyo toparlanma antrenmanı oluşturamaz (0018)');
insert into tap (line) select is_empty($q$
  update public.training_sessions set title = 'x' where team_id = 'aaaaaaaa-0000-4000-8000-000000000001' returning 1
$q$, 'SEC-27 fizyo hiçbir antrenmanı değiştiremez');
insert into tap (line) select is((select count(*) from training_sessions where team_id = 'aaaaaaaa-0000-4000-8000-000000000001'), 2::bigint, 'SEC-27 fizyo antrenmanları okur');
select pg_temp.login('00000000-0000-4000-8000-000000000006');
insert into tap (line) select is((select count(*) from training_sessions where team_id = 'aaaaaaaa-0000-4000-8000-000000000001'), 2::bigint, 'SEC-27 branş antrenörü antrenmanları okur');
-- ── SEC-29 Branş antrenörü yalnız kendi branşını planlar (0013) ────────
reset role;
update public.team_members set discipline = 'wrestling'
where user_id = '00000000-0000-4000-8000-000000000006' and team_id = 'aaaaaaaa-0000-4000-8000-000000000001';
select pg_temp.login('00000000-0000-4000-8000-000000000006');
insert into tap (line) select throws_ok($q$
  insert into public.training_sessions (team_id, fighter_id, type, title, scheduled_at, duration_min)
  values ('aaaaaaaa-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000005', 'striking', 'X', now(), 60)
$q$, '42501', null, 'SEC-29 güreş antrenörü vuruş antrenmanı ekleyemez');
insert into tap (line) select lives_ok($q$
  insert into public.training_sessions (team_id, fighter_id, type, title, scheduled_at, duration_min)
  values ('aaaaaaaa-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000005', 'bjj', 'Yer', now(), 60)
$q$, 'SEC-29 güreş antrenörü BJJ antrenmanı ekler');
insert into tap (line) select throws_ok($q$
  insert into public.training_sessions (team_id, fighter_id, type, title, scheduled_at, duration_min)
  values ('aaaaaaaa-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000005', 'sparring', 'X', now(), 60)
$q$, '23514', null, 'SEC-29 güreş antrenörü sparring antrenmanı planlayamaz');
insert into tap (line) select is_empty($q$
  update public.training_sessions set title = 'x' where type = 'conditioning' returning 1
$q$, 'SEC-29 güreş antrenörü kondisyon antrenmanını değiştiremez');
reset role;
update public.team_members set discipline = 'striking'
where user_id = '00000000-0000-4000-8000-000000000006' and team_id = 'aaaaaaaa-0000-4000-8000-000000000001';
select pg_temp.login('00000000-0000-4000-8000-000000000006');
insert into tap (line) select is_empty($q$
  update public.training_sessions set title = 'x' where id = '60000000-0000-4000-8000-000000000001' returning 1
$q$, 'SEC-29 striking antrenörü güreş antrenmanını değiştiremez');
insert into tap (line) select lives_ok($q$
  insert into public.training_sessions (team_id, fighter_id, type, title, scheduled_at, duration_min)
  values ('aaaaaaaa-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000005', 'striking', 'Pad', now(), 60)
$q$, 'SEC-29 striking antrenörü vuruş antrenmanı ekler');
insert into tap (line) select throws_ok($q$
  insert into public.training_sessions (team_id, fighter_id, type, title, scheduled_at, duration_min)
  values ('aaaaaaaa-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000005', 'strength', 'X', now(), 60)
$q$, '42501', null, 'SEC-29 striking antrenörü kuvvet antrenmanı ekleyemez');
insert into tap (line) select throws_ok($q$
  insert into public.training_sessions (team_id, fighter_id, type, title, scheduled_at, duration_min)
  values ('aaaaaaaa-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000005', 'sparring', 'X', now(), 60)
$q$, '23514', null, 'SEC-29 striking antrenörü sparring antrenmanı planlayamaz');
insert into tap (line) select is(
  (select count(*) from injuries where team_id = 'aaaaaaaa-0000-4000-8000-000000000001') + (select count(*) from pain_reports where team_id = 'aaaaaaaa-0000-4000-8000-000000000001')
  + (select count(*) from weight_logs where team_id = 'aaaaaaaa-0000-4000-8000-000000000001')
  + (select count(*) from daily_checkins where team_id = 'aaaaaaaa-0000-4000-8000-000000000001'), 0::bigint,
  'SEC-29 branş antrenörü sakatlık, ağrı, kilo ve günlük durum görmez');
-- "Kondisyon" branşı yok (0022): bu türleri Baş Antrenör planlar
select pg_temp.login('00000000-0000-4000-8000-000000000001');
insert into tap (line) select throws_ok($q$
  select public.manage_member(
    (select id from public.team_members where user_id = '00000000-0000-4000-8000-000000000006'
       and team_id = 'aaaaaaaa-0000-4000-8000-000000000001' and status = 'active'), 'assistant_coach', 'conditioning', false)
$q$, '23514', null, 'SEC-29 branş "Kondisyon" yapılamaz');
insert into tap (line) select lives_ok($q$
  insert into public.training_sessions (team_id, fighter_id, type, title, scheduled_at, duration_min)
  values ('aaaaaaaa-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000005', 'strength', 'Ağırlık', now(), 60)
$q$, 'SEC-29 Baş Antrenör kuvvet antrenmanı planlar');
-- Sparring antrenman türü değil (0024); eski kayıtlar düzenlenebilir
insert into tap (line) select throws_ok($q$
  insert into public.training_sessions (team_id, fighter_id, type, title, scheduled_at, duration_min)
  values ('aaaaaaaa-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000005', 'sparring', 'X', now(), 60)
$q$, '23514', null, 'SEC-29 Baş Antrenör sparring antrenmanı planlayamaz (0024)');
insert into tap (line) select throws_ok($q$
  update public.training_sessions set type = 'sparring' where id = '60000000-0000-4000-8000-000000000002'
$q$, '23514', null, 'SEC-29 var olan antrenman sparringe çevrilemez (0024)');
reset role;
insert into public.training_sessions (id, team_id, fighter_id, type, title, scheduled_at, duration_min)
values ('60000000-0000-4000-8000-0000000000c1', 'aaaaaaaa-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000005', 'sparring', 'Eski', now(), 60);
select pg_temp.login('00000000-0000-4000-8000-000000000001');
insert into tap (line) select isnt_empty($q$
  update public.training_sessions set type = 'sparring', status = 'cancelled' where id = '60000000-0000-4000-8000-0000000000c1' returning 1
$q$, 'SEC-29 Baş Antrenör eski sparring planını iptal eder');
reset role;
delete from public.training_sessions where id = '60000000-0000-4000-8000-0000000000c1';
select pg_temp.login('00000000-0000-4000-8000-000000000005');
insert into tap (line) select throws_ok($q$
  insert into public.training_sessions (team_id, fighter_id, type, title, scheduled_at, duration_min)
  values ('aaaaaaaa-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000005', 'striking', 'X', now(), 60)
$q$, '42501', null, 'SEC-27 dövüşçü antrenman ekleyemez');
insert into tap (line) select throws_ok($q$
  update public.training_sessions set scheduled_at = now() + interval '2 days' where id = '60000000-0000-4000-8000-000000000001'
$q$, '42501', null, 'SEC-27 dövüşçü antrenman saatini değiştiremez');
insert into tap (line) select throws_ok($q$
  update public.training_sessions set status = 'cancelled' where id = '60000000-0000-4000-8000-000000000001'
$q$, '42501', null, 'SEC-27 dövüşçü antrenmanı iptal edemez');
-- İşaretlenebilmesi için antrenman bitmiş olmalı (0021): saati yönetici geri alır.
select pg_temp.login('00000000-0000-4000-8000-000000000001');
reset role;
update public.training_sessions set scheduled_at = now() - interval '2 hours' where id = '60000000-0000-4000-8000-000000000001';
select pg_temp.login('00000000-0000-4000-8000-000000000005');
insert into tap (line) select throws_ok($q$
  update public.training_sessions set status = 'completed', rpe = 11 where id = '60000000-0000-4000-8000-000000000001'
$q$, '23514', null, 'SEC-27 RPE 1–10 dışı reddedilir');
insert into tap (line) select lives_ok($q$
  update public.training_sessions set status = 'completed', rpe = 7, fighter_note = 'iyi' where id = '60000000-0000-4000-8000-000000000001'
$q$, 'SEC-27 dövüşçü durum, RPE ve not girer');
insert into tap (line) select is((select version from training_sessions where id = '60000000-0000-4000-8000-000000000001'), 3,
  'SEC-27 güncelleme sürümü artırır');

-- ── SEC-36 İşaretleme zamanı (0019, 0021, BR-14) ───────────────────────
-- Sınır antrenmanın bitişidir: biri 1 dakika sonra bitecek, biri şimdi bitti, biri eski.
reset role;
insert into public.training_sessions (id, team_id, fighter_id, type, title, scheduled_at, duration_min)
select v.id::uuid, 'aaaaaaaa-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000005', 'striking', v.title,
       now() - v.ago, 60
from (values ('60000000-0000-4000-8000-0000000000f1', 'Sürüyor', interval '59 minutes'),
             ('60000000-0000-4000-8000-0000000000f2', 'Bitti', interval '60 minutes'),
             ('60000000-0000-4000-8000-0000000000f3', 'Eski', interval '3 days')) v(id, title, ago);
select pg_temp.login('00000000-0000-4000-8000-000000000005');
insert into tap (line) select throws_ok($q$
  update public.training_sessions set status = 'completed', rpe = 5 where id = '60000000-0000-4000-8000-0000000000f1'
$q$, 'PT422', null, 'SEC-36 dövüşçü bitmemiş antrenmanı tamamlandı yapamaz');
insert into tap (line) select throws_ok($q$
  update public.training_sessions set status = 'missed' where id = '60000000-0000-4000-8000-0000000000f1'
$q$, 'PT422', null, 'SEC-36 dövüşçü bitmemiş antrenmanı kaçırıldı yapamaz');
insert into tap (line) select is((select status from training_sessions where id = '60000000-0000-4000-8000-0000000000f1'), 'planned',
  'SEC-36 reddedilen antrenman planlı kalır');
insert into tap (line) select isnt_empty($q$
  update public.training_sessions set status = 'completed', rpe = 5 where id = '60000000-0000-4000-8000-0000000000f2' returning 1
$q$, 'SEC-36 dövüşçü biten antrenmanı işaretler');
insert into tap (line) select isnt_empty($q$
  update public.training_sessions set status = 'missed' where id = '60000000-0000-4000-8000-0000000000f3' returning 1
$q$, 'SEC-36 dövüşçü eski antrenmanı sonradan işaretler');
select pg_temp.login('00000000-0000-4000-8000-000000000001');
insert into tap (line) select isnt_empty($q$
  update public.training_sessions set title = 'Sürüyor (yeni)' where id = '60000000-0000-4000-8000-0000000000f1' returning 1
$q$, 'SEC-36 Baş Antrenör işaretlenmemiş planı değiştirir');
reset role;
delete from public.training_sessions where id::text like '60000000-0000-4000-8000-0000000000f_';

-- ── SEC-37 Geçmiş güne planlama yok (0020, BR-15) ──────────────────────
-- Dünkü kayıt yönetici olarak eklenir; uygulama kullanıcısı ekleyemez.
insert into public.training_sessions (id, team_id, fighter_id, type, title, scheduled_at, duration_min)
values ('60000000-0000-4000-8000-0000000000a1', 'aaaaaaaa-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000005',
        'conditioning', 'Eski', (date_trunc('day', now() at time zone 'Europe/Istanbul') - interval '2 hours') at time zone 'Europe/Istanbul', 60);
select pg_temp.login('00000000-0000-4000-8000-000000000001');
insert into tap (line) select throws_ok($q$
  insert into public.training_sessions (team_id, fighter_id, type, title, scheduled_at, duration_min)
  values ('aaaaaaaa-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000005', 'striking', 'X',
          (date_trunc('day', now() at time zone 'Europe/Istanbul') - interval '1 minute') at time zone 'Europe/Istanbul', 60)
$q$, 'PT400', null, 'SEC-37 Baş Antrenör düne antrenman ekleyemez');
insert into tap (line) select lives_ok($q$
  insert into public.training_sessions (id, team_id, fighter_id, type, title, scheduled_at, duration_min)
  values ('60000000-0000-4000-8000-0000000000a2', 'aaaaaaaa-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000005',
          'striking', 'Bugün', date_trunc('day', now() at time zone 'Europe/Istanbul') at time zone 'Europe/Istanbul', 60)
$q$, 'SEC-37 bugünün başına antrenman eklenir');
insert into tap (line) select throws_ok($q$
  update public.training_sessions set scheduled_at = scheduled_at - interval '1 day' where id = '60000000-0000-4000-8000-0000000000a2'
$q$, 'PT400', null, 'SEC-37 plan geçmiş güne taşınamaz');
insert into tap (line) select isnt_empty($q$
  update public.training_sessions set title = 'Eski (düzeltildi)', scheduled_at = scheduled_at - interval '1 hour'
  where id = '60000000-0000-4000-8000-0000000000a1' returning 1
$q$, 'SEC-37 geçmiş antrenmanın başlığı ve aynı gün içinde saati düzeltilir');
select pg_temp.login('00000000-0000-4000-8000-000000000006');
insert into tap (line) select throws_ok($q$
  insert into public.training_sessions (team_id, fighter_id, type, title, scheduled_at, duration_min)
  values ('aaaaaaaa-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000005', 'striking', 'X', now() - interval '3 days', 60)
$q$, 'PT400', null, 'SEC-37 Branş Antrenörü de geçmiş güne ekleyemez');
reset role;
delete from public.training_sessions where id::text like '60000000-0000-4000-8000-0000000000a_';

-- ── SEC-38 İşaretlenmiş antrenman kilitli (0021, BR-16) ────────────────
insert into public.training_sessions (id, team_id, fighter_id, type, title, scheduled_at, duration_min, status, rpe)
values ('60000000-0000-4000-8000-0000000000b1', 'aaaaaaaa-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000005',
        'striking', 'Tamam', now() - interval '3 days', 60, 'completed', 6),
       ('60000000-0000-4000-8000-0000000000b2', 'aaaaaaaa-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000005',
        'strength', 'Boş', now() - interval '3 days', 60, 'planned', null);
select pg_temp.login('00000000-0000-4000-8000-000000000001');
insert into tap (line) select throws_ok($q$
  update public.training_sessions set scheduled_at = now() + interval '1 day' where id = '60000000-0000-4000-8000-0000000000b1'
$q$, 'PT423', null, 'SEC-38 Baş Antrenör tamamlanan antrenmanı ileri tarihe taşıyamaz');
insert into tap (line) select throws_ok($q$
  update public.training_sessions set status = 'cancelled' where id = '60000000-0000-4000-8000-0000000000b1'
$q$, 'PT423', null, 'SEC-38 Baş Antrenör tamamlanan antrenmanı iptal edemez');
insert into tap (line) select throws_ok($q$
  delete from public.training_sessions where id = '60000000-0000-4000-8000-0000000000b1'
$q$, 'PT423', null, 'SEC-38 Baş Antrenör tamamlanan antrenmanı silemez');
insert into tap (line) select isnt_empty($q$
  update public.training_sessions set scheduled_at = now() + interval '1 day' where id = '60000000-0000-4000-8000-0000000000b2' returning 1
$q$, 'SEC-38 işaretlenmemiş eski antrenman yarına ertelenir');
select pg_temp.login('00000000-0000-4000-8000-000000000006');
insert into tap (line) select throws_ok($q$
  update public.training_sessions set title = 'x' where id = '60000000-0000-4000-8000-0000000000b1'
$q$, 'PT423', null, 'SEC-38 Branş Antrenörü tamamlanan antrenmanı değiştiremez');
select pg_temp.login('00000000-0000-4000-8000-000000000005');
insert into tap (line) select isnt_empty($q$
  update public.training_sessions set status = 'missed', rpe = null where id = '60000000-0000-4000-8000-0000000000b1' returning 1
$q$, 'SEC-38 dövüşçü kendi işaretini düzeltir');
reset role;
delete from public.training_sessions where id::text like '60000000-0000-4000-8000-0000000000b_';

-- ── SEC-28 Sparring (adım 8b) ──────────────────────────────────────────
-- 05'te "no_sparring" bayrağı var (test verisi); bitişini dün yapıp açıyoruz.
reset role;
update public.training_restrictions set starts_on = current_date - 10, ends_on = current_date - 1
where fighter_id = '00000000-0000-4000-8000-000000000005';
select pg_temp.login('00000000-0000-4000-8000-000000000006');
insert into tap (line) select lives_ok($q$
  insert into public.sparring_sessions (id, team_id, fighter_id, partner_name, intensity)
  values ('70000000-0000-4000-8000-000000000001', 'aaaaaaaa-0000-4000-8000-000000000001',
          '00000000-0000-4000-8000-000000000005', 'Partner', 'light')
$q$, 'SEC-28 bayrak bitince branş antrenörü sparring ekler');
insert into tap (line) select lives_ok($q$
  insert into public.sparring_rounds (sparring_id, round_no, strikes_landed)
  values ('70000000-0000-4000-8000-000000000001', 1, 10)
$q$, 'SEC-28 antrenör raunt ekler');
insert into tap (line) select throws_ok($q$
  insert into public.sparring_rounds (sparring_id, round_no) values ('70000000-0000-4000-8000-000000000001', 1)
$q$, '23505', null, 'SEC-28 aynı raunt numarası reddedilir');
insert into tap (line) select throws_ok($q$
  insert into public.sparring_rounds (sparring_id, round_no) values ('70000000-0000-4000-8000-000000000001', 21)
$q$, '23514', null, 'SEC-28 raunt 1–20 dışı reddedilir');
select pg_temp.login('00000000-0000-4000-8000-000000000005');
insert into tap (line) select is((select count(*) from sparring_rounds where sparring_id = '70000000-0000-4000-8000-000000000001'), 1::bigint,
  'SEC-28 dövüşçü kendi rauntlarını okur');
insert into tap (line) select is_empty($q$
  update public.sparring_rounds set strikes_landed = 99 where sparring_id = '70000000-0000-4000-8000-000000000001' returning 1
$q$, 'SEC-28 dövüşçü raunt değiştiremez');
insert into tap (line) select is_empty($q$
  delete from public.sparring_sessions where id = '70000000-0000-4000-8000-000000000001' returning 1
$q$, 'SEC-28 dövüşçü sparring silemez');
select pg_temp.login('00000000-0000-4000-8000-000000000003');
insert into tap (line) select is((select count(*) from sparring_sessions where team_id = 'aaaaaaaa-0000-4000-8000-000000000001'), 0::bigint,
  'SEC-28 fizyo sparring görmez');

-- ── SEC-39 Raunt, sparring günü gelmeden girilemez (0025, BR-17) ───────
-- 05'in "Eski" kaydında kuraldan önce girilmiş bir raunt var.
reset role;
insert into public.sparring_sessions (id, team_id, fighter_id, session_date, partner_name, intensity)
values ('70000000-0000-4000-8000-000000000039', 'aaaaaaaa-0000-4000-8000-000000000001',
        '00000000-0000-4000-8000-000000000005', current_date + 5, 'Eski', 'light');
insert into public.sparring_rounds (sparring_id, round_no)
values ('70000000-0000-4000-8000-000000000039', 1);
select pg_temp.login('00000000-0000-4000-8000-000000000006');
insert into tap (line) select lives_ok($q$
  insert into public.sparring_sessions (id, team_id, fighter_id, session_date, partner_name, intensity)
  values ('70000000-0000-4000-8000-000000000002', 'aaaaaaaa-0000-4000-8000-000000000001',
          '00000000-0000-4000-8000-000000000005', (now() at time zone 'Europe/Istanbul')::date + 1, 'Yarın', 'light')
$q$, 'SEC-39 ileri tarihli sparring oluşturulur');
insert into tap (line) select throws_ok($q$
  insert into public.sparring_rounds (sparring_id, round_no) values ('70000000-0000-4000-8000-000000000002', 1)
$q$, 'PT422', null, 'SEC-39 günü gelmeden raunt eklenemez');
insert into tap (line) select throws_ok($q$
  update public.sparring_rounds set strikes_landed = 5 where sparring_id = '70000000-0000-4000-8000-000000000039'
$q$, 'PT422', null, 'SEC-39 günü gelmeden raunt değiştirilemez');
select pg_temp.login('00000000-0000-4000-8000-000000000005');
insert into tap (line) select throws_ok($q$
  insert into public.sparring_rounds (sparring_id, round_no) values ('70000000-0000-4000-8000-000000000002', 1)
$q$, '42501', null, 'SEC-39 dövüşçü yetki hatası alır');
select pg_temp.login('00000000-0000-4000-8000-000000000001');
insert into tap (line) select lives_ok($q$
  update public.sparring_sessions set session_date = (now() at time zone 'Europe/Istanbul')::date
  where id = '70000000-0000-4000-8000-000000000002'
$q$, 'SEC-39 sparring bugüne alınır');
insert into tap (line) select lives_ok($q$
  insert into public.sparring_rounds (sparring_id, round_no) values ('70000000-0000-4000-8000-000000000002', 1)
$q$, 'SEC-39 sparring günü raunt eklenir');
insert into tap (line) select throws_ok($q$
  update public.sparring_sessions set session_date = (now() at time zone 'Europe/Istanbul')::date + 1
  where id = '70000000-0000-4000-8000-000000000002'
$q$, 'PT423', null, 'SEC-39 raundu olan sparring ileri tarihe taşınamaz');
insert into tap (line) select lives_ok($q$
  update public.sparring_sessions set partner_name = 'Başka partner'
  where id = '70000000-0000-4000-8000-000000000002'
$q$, 'SEC-39 raundu olan sparringin partneri değişir');

-- ── SEC-31 Kamplar zamanda çakışmaz (0015) ─────────────────────────────
-- dövüşçü1 SEC-22'de silindi; dövüşçü2 (05) kullanılır. Onun kampı SEC-24'te iptal edildi.
select pg_temp.login('00000000-0000-4000-8000-000000000001');
insert into tap (line) select lives_ok($q$
  select public.create_camp('aaaaaaaa-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000005',
    '10000000-0000-4000-8000-000000000001', (select min(id) from public.weight_classes), 'Gala 2',
    current_date + 30, 3, current_date - 7, current_date + 30, 80, 70)
$q$, 'SEC-31 iptal edilen kampla aynı tarihlerde kamp açılır');

-- ── SEC-48 Sonuç maç gününden önce girilemez (0027) ────────────────────
insert into tap (line) select throws_ok($q$
  select public.complete_fight((select fight_id from public.fight_camps
      where fighter_id = '00000000-0000-4000-8000-000000000005' and status = 'active'), 'win', 'decision')
$q$, '23514', null, 'SEC-48 maç gününden önce sonuç reddedilir');
insert into tap (line) select throws_ok($q$
  update public.fights set status = 'completed', result = 'win'
  where id = (select fight_id from public.fight_camps
      where fighter_id = '00000000-0000-4000-8000-000000000005' and status = 'active')
$q$, '23514', null, 'SEC-48 tabloya doğrudan yazarak da girilemez');
-- Maç günü bugün olur; aşağıdaki SEC-31 sonucu bugün girer.
reset role;
update public.fights set fight_date = (now() at time zone 'Europe/Istanbul')::date
where id = (select fight_id from public.fight_camps
    where fighter_id = '00000000-0000-4000-8000-000000000005' and status = 'active');
select pg_temp.login('00000000-0000-4000-8000-000000000001');
insert into tap (line) select lives_ok($q$
  select public.complete_fight((select fight_id from public.fight_camps
      where fighter_id = '00000000-0000-4000-8000-000000000005' and status = 'active'), 'win', 'decision')
$q$, 'SEC-31, SEC-48 maç gününde kamp sonuçlandırılabilir');
insert into tap (line) select throws_ok($q$
  select public.create_camp('aaaaaaaa-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000005',
    '10000000-0000-4000-8000-000000000001', (select min(id) from public.weight_classes), 'Gala 3',
    current_date + 60, 3, current_date + 20, current_date + 60, 80, 70)
$q$, '23P01', null, 'SEC-31 biten kampla çakışan kamp açılamaz');
insert into tap (line) select lives_ok($q$
  select public.create_camp('aaaaaaaa-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000005',
    '10000000-0000-4000-8000-000000000001', (select min(id) from public.weight_classes), 'Gala 3',
    current_date + 60, 3, current_date + 31, current_date + 60, 80, 70)
$q$, 'SEC-31 biten kamptan sonraki günde kamp açılır');
insert into tap (line) select throws_ok($q$
  select public.update_camp((select id from public.fight_camps
      where fighter_id = '00000000-0000-4000-8000-000000000005' and status = 'active'),
    1, current_date + 25, current_date + 60, 70, null, '[]'::jsonb)
$q$, '23P01', null, 'SEC-31 kamp tarihi çakışacak şekilde değiştirilemez');

-- ── SEC-32 Aynı seviyede çakışan bayrak açılamaz (0016) ────────────────
-- 05'in SEC-28'de biten "no_sparring" bayrağı: (bugün-10) – dün.
select pg_temp.login('00000000-0000-4000-8000-000000000001');
insert into tap (line) select lives_ok($q$
  insert into public.training_restrictions (team_id, fighter_id, level)
  values ('aaaaaaaa-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000005', 'no_sparring')
$q$, 'SEC-32 biten bayraktan sonra yenisi açılır');
select pg_temp.login('00000000-0000-4000-8000-000000000003');
insert into tap (line) select throws_ok($q$
  insert into public.training_restrictions (team_id, fighter_id, level, starts_on)
  values ('aaaaaaaa-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000005',
          'no_sparring', current_date + 5)
$q$, '23P01', null, 'SEC-32 fizyo aynı bayrağı ikinci kez koyamaz');
insert into tap (line) select lives_ok($q$
  insert into public.training_restrictions (team_id, fighter_id, level)
  values ('aaaaaaaa-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000005', 'light_contact')
$q$, 'SEC-32 farklı seviye birlikte olabilir');
insert into tap (line) select throws_ok($q$
  update public.training_restrictions set ends_on = current_date + 1
  where fighter_id = '00000000-0000-4000-8000-000000000005' and ends_on = current_date - 1
$q$, '23P01', null, 'SEC-32 eski bayrak yenisinin üstüne uzatılamaz');
select pg_temp.login('00000000-0000-4000-8000-000000000002');
insert into tap (line) select throws_ok($q$
  insert into public.training_restrictions (team_id, fighter_id, level)
  values ('aaaaaaaa-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000005', 'no_sparring')
$q$, '42501', null, 'SEC-32 yetkisiz kullanıcı bayrağın varlığını öğrenemez');
-- Kuraldan önce oluşmuş çift bayrak kapatılabilmeli.
reset role;
alter table public.training_restrictions disable trigger restriction_no_overlap;
insert into public.training_restrictions (team_id, fighter_id, level)
values ('aaaaaaaa-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000005', 'no_sparring');
alter table public.training_restrictions enable trigger restriction_no_overlap;
select pg_temp.login('00000000-0000-4000-8000-000000000003');
insert into tap (line) select lives_ok($q$
  update public.training_restrictions set ends_on = current_date
  where fighter_id = '00000000-0000-4000-8000-000000000005' and level = 'no_sparring' and ends_on is null
$q$, 'SEC-32 eski çift bayraklar bitirilebilir');

-- ── SEC-34 Sekiz bildirim olayı doğru kişilere gider ───────────────────
-- Ayrı takım F: b1 Baş Antrenör, b2 Branş Antrenörü, b3 ve b7 Fizyo,
-- b4 dövüşçü (olaylar onun), b5 başka dövüşçü, b6 çıkarılan fizyo,
-- b8 davet koduyla sonradan katılan branş antrenörü.
reset role;
select set_config('request.jwt.claims', '{}', true);
insert into auth.users (id, email, raw_user_meta_data)
select ('00000000-0000-4000-8000-0000000000b' || i)::uuid, 'sec34b' || i || '@example.test',
       json_build_object('full_name', 'Bildirim ' || i, 'health_consent', true)::jsonb
from generate_series(1, 8) i;
insert into public.teams (id, name) values ('ffffffff-0000-4000-8000-000000000001', 'Takım F');
insert into public.fighter_profiles (user_id) values
  ('00000000-0000-4000-8000-0000000000b4'), ('00000000-0000-4000-8000-0000000000b5');
insert into public.team_members (team_id, user_id, role_id, status)
select 'ffffffff-0000-4000-8000-000000000001', ('00000000-0000-4000-8000-0000000000b' || v.u)::uuid, r.id, v.status
from (values (1,'head_coach','active'), (2,'assistant_coach','active'), (3,'physio_sc','active'),
             (4,'fighter','active'), (5,'fighter','active'), (6,'physio_sc','removed'),
             (7,'physio_sc','active')) v(u, role, status)
join public.roles r on r.code = v.role;
insert into public.opponents (id, team_id, full_name) values
  ('10000000-0000-4000-8000-0000000000f1', 'ffffffff-0000-4000-8000-000000000001', 'Rakip F');
insert into public.team_invites (team_id, role_id, code, expires_at, max_uses)
  select 'ffffffff-0000-4000-8000-000000000001', id, 'SEC34CODE1', now() + interval '1 day', 1
  from public.roles where code = 'assistant_coach';
-- Kurulumun ürettiği "yeni üye" bildirimleri sayılmasın (yalnız test takımı)
delete from public.notifications where team_id = 'ffffffff-0000-4000-8000-000000000001';

-- Bir türdeki bildirimi alanlar (kimliğin son iki hanesi); yoksa null
create function pg_temp.alanlar(p_type text) returns text language sql as $$
  select string_agg(right(user_id::text, 2), ',' order by user_id)
  from public.notifications
  where team_id = 'ffffffff-0000-4000-8000-000000000001' and type = p_type
$$;

-- 1) Takıma yeni üye → Baş Antrenör
select pg_temp.login('00000000-0000-4000-8000-0000000000b8');
insert into tap (line) select lives_ok($q$select public.join_team('SEC34CODE1')$q$, 'SEC-34 kodla takıma katılır');
reset role;
insert into tap (line) select is(pg_temp.alanlar('team'), 'b1', 'SEC-34 yeni üye: yalnız Baş Antrenör');

-- 2) Kamp açıldı → Dövüşçü
select pg_temp.login('00000000-0000-4000-8000-0000000000b1');
insert into tap (line) select lives_ok($q$
  select public.create_camp('ffffffff-0000-4000-8000-000000000001', '00000000-0000-4000-8000-0000000000b4',
    '10000000-0000-4000-8000-0000000000f1', (select min(id) from public.weight_classes), 'Gala F',
    current_date + 30, 3, current_date - 7, current_date + 30, 80, 70,
    jsonb_build_array(jsonb_build_object('target_date', current_date + 30, 'target_kg', 70)))
$q$, 'SEC-34 kamp açılır');
reset role;
insert into tap (line) select is(pg_temp.alanlar('camp'), 'b4', 'SEC-34 kamp: yalnız kampın dövüşçüsü');

-- 3) Antrenman eklendi → Dövüşçü
select pg_temp.login('00000000-0000-4000-8000-0000000000b1');
insert into tap (line) select lives_ok($q$
  insert into public.training_sessions (team_id, fighter_id, type, title, scheduled_at, duration_min)
  values ('ffffffff-0000-4000-8000-000000000001', '00000000-0000-4000-8000-0000000000b4', 'wrestling', 'Güreş', now() + interval '1 day', 60)
$q$, 'SEC-34 antrenman eklenir');
reset role;
insert into tap (line) select is(pg_temp.alanlar('training'), 'b4', 'SEC-34 antrenman: yalnız dövüşçüsü');

-- 4) Sabah tartısı hedefin %2 üstünde → Baş Antrenör, Fizyo
select pg_temp.login('00000000-0000-4000-8000-0000000000b4');
insert into tap (line) select lives_ok($q$
  insert into public.weight_logs (team_id, fighter_id, log_date, period, weight_kg)
  values ('ffffffff-0000-4000-8000-000000000001', '00000000-0000-4000-8000-0000000000b4', current_date - 1, 'morning', 71)
$q$, 'SEC-34 sınırın altında tartı girilir');
reset role;
insert into tap (line) select is(pg_temp.alanlar('weight'), null, 'SEC-34 kilo: %2 sınırının altında bildirim yok');
select pg_temp.login('00000000-0000-4000-8000-0000000000b4');
insert into tap (line) select lives_ok($q$
  insert into public.weight_logs (team_id, fighter_id, log_date, period, weight_kg)
  values ('ffffffff-0000-4000-8000-000000000001', '00000000-0000-4000-8000-0000000000b4', current_date, 'morning', 80)
$q$, 'SEC-34 hedef üstü tartı girilir');
reset role;
insert into tap (line) select is(pg_temp.alanlar('weight'), 'b1,b3,b7', 'SEC-34 kilo: Baş Antrenör ve Fizyolar');

-- 5) Ağrı bildirimi → Baş Antrenör, Fizyo
select pg_temp.login('00000000-0000-4000-8000-0000000000b4');
insert into tap (line) select lives_ok($q$
  insert into public.pain_reports (team_id, fighter_id, category_id, pain_level)
  values ('ffffffff-0000-4000-8000-000000000001', '00000000-0000-4000-8000-0000000000b4',
          (select min(id) from public.injury_categories), 7)
$q$, 'SEC-34 ağrı bildirilir');
reset role;
insert into tap (line) select is(pg_temp.alanlar('pain'), 'b1,b3,b7', 'SEC-34 ağrı: Baş Antrenör ve Fizyolar, branş yok');

-- 6) Sakatlık kaydı → Baş Antrenör, Fizyo (kaydeden Fizyo hariç)
select pg_temp.login('00000000-0000-4000-8000-0000000000b3');
insert into tap (line) select lives_ok($q$
  insert into public.injuries (team_id, fighter_id, category_id, severity, diagnosis_note)
  values ('ffffffff-0000-4000-8000-000000000001', '00000000-0000-4000-8000-0000000000b4',
          (select min(id) from public.injury_categories), 3, 'Gizli teşhis')
$q$, 'SEC-34 sakatlık kaydedilir');
reset role;
insert into tap (line) select is(pg_temp.alanlar('injury'), 'b1,b7', 'SEC-34 sakatlık: kaydeden Fizyoya gitmez');
insert into tap (line) select is(
  (select count(*) from public.notifications
   where team_id = 'ffffffff-0000-4000-8000-000000000001' and type = 'injury' and body = 'Şiddet: 3/5'), 2::bigint,
  'SEC-34 sakatlık bildiriminde teşhis notu yok');

-- 7) Kısıtlama bayrağı → Dövüşçü, Baş ve Branş Antrenörü (koyan hariç)
select pg_temp.login('00000000-0000-4000-8000-0000000000b1');
insert into tap (line) select lives_ok($q$
  insert into public.training_restrictions (team_id, fighter_id, level, public_note)
  values ('ffffffff-0000-4000-8000-000000000001', '00000000-0000-4000-8000-0000000000b4', 'no_sparring', 'Diz')
$q$, 'SEC-34 Baş Antrenör bayrak koyar');
reset role;
insert into tap (line) select is(pg_temp.alanlar('restriction'), 'b2,b4,b8', 'SEC-34 bayrak: dövüşçü ve branşlar, koyana gitmez');
delete from public.notifications where team_id = 'ffffffff-0000-4000-8000-000000000001' and type = 'restriction';
select pg_temp.login('00000000-0000-4000-8000-0000000000b3');
insert into tap (line) select lives_ok($q$
  insert into public.training_restrictions (team_id, fighter_id, level)
  values ('ffffffff-0000-4000-8000-000000000001', '00000000-0000-4000-8000-0000000000b4', 'light_contact')
$q$, 'SEC-34 Fizyo bayrak koyar');
reset role;
insert into tap (line) select is(pg_temp.alanlar('restriction'), 'b1,b2,b4,b8', 'SEC-34 Fizyonun bayrağı Baş Antrenöre de gider');

-- 8) Analiz yayınlandı → Dövüşçü (taslakta bildirim yok, bir kez gider)
select pg_temp.login('00000000-0000-4000-8000-0000000000b2');
insert into tap (line) select lives_ok($q$
  insert into public.opponent_analyses (fight_id, summary)
  values ((select fight_id from public.fight_camps where team_id = 'ffffffff-0000-4000-8000-000000000001'), 'Taslak F')
$q$, 'SEC-34 analiz taslağı açılır');
reset role;
insert into tap (line) select is(pg_temp.alanlar('analysis'), null, 'SEC-34 analiz: taslakta bildirim yok');
select pg_temp.login('00000000-0000-4000-8000-0000000000b2');
insert into tap (line) select lives_ok($q$
  update public.opponent_analyses set is_published = true, version = 1 where summary = 'Taslak F'
$q$, 'SEC-34 analiz yayınlanır');
insert into tap (line) select lives_ok($q$
  update public.opponent_analyses set summary = 'Yayın F', version = 2 where summary = 'Taslak F'
$q$, 'SEC-34 yayınlanan analiz düzenlenir');
reset role;
insert into tap (line) select is(pg_temp.alanlar('analysis'), 'b4', 'SEC-34 analiz: yalnız dövüşçüye, bir kez');

-- İlgisiz kişilere hiçbir şey gitmez
insert into tap (line) select is(
  (select count(*) from public.notifications where team_id = 'ffffffff-0000-4000-8000-000000000001'
     and user_id in ('00000000-0000-4000-8000-0000000000b5', '00000000-0000-4000-8000-0000000000b6')), 0::bigint,
  'SEC-34 başka dövüşçü ve çıkarılan üye bildirim almaz');

-- Herkes yalnız kendininkini görür ve yalnız "okundu" bilgisini yazar
select pg_temp.login('00000000-0000-4000-8000-0000000000b1');
insert into tap (line) select is((select count(*) from public.notifications where user_id <> auth.uid()), 0::bigint,
  'SEC-34 başkasının bildirimi görünmez');
insert into tap (line) select is_empty($q$
  update public.notifications set read_at = now() where user_id = '00000000-0000-4000-8000-0000000000b4' returning 1
$q$, 'SEC-34 başkasının bildirimi okundu yapılamaz');
insert into tap (line) select throws_ok($q$update public.notifications set title = 'x'$q$, '42501', null,
  'SEC-34 başlık değiştirilemez');
insert into tap (line) select lives_ok($q$update public.notifications set read_at = now() where read_at is null$q$,
  'SEC-34 kendi bildirimlerini okundu yapar');
reset role;
insert into tap (line) select is(
  (select count(*) from public.notifications where user_id = '00000000-0000-4000-8000-0000000000b4'
     and read_at is null and team_id = 'ffffffff-0000-4000-8000-000000000001') > 0, true,
  'SEC-34 "tümünü okundu" başkasınınkine dokunmaz');
insert into tap (line) select is(
  (select count(*) from pg_publication_tables where pubname = 'supabase_realtime' and tablename = 'notifications'), 1::bigint,
  'SEC-34 canlı sayaç için tablo Realtime yayınında');

-- ── SEC-35 Rapor view'ları kampın tarih aralığıyla sayar (0017) ────────
-- Önceki testler deneme hesaplarını sildiği (SEC-22) ve bayrak bıraktığı için bu
-- bölüm kendi dövüşçüsünü (e4) ve kampını kurar.
reset role;
insert into auth.users (id, email, raw_user_meta_data)
values ('00000000-0000-4000-8000-0000000000e4', 'sec35@example.test',
        '{"full_name":"Rapor Testi","health_consent":true}'::jsonb);
insert into public.fighter_profiles (user_id) values ('00000000-0000-4000-8000-0000000000e4');
insert into public.team_members (team_id, user_id, role_id)
select 'aaaaaaaa-0000-4000-8000-000000000001', '00000000-0000-4000-8000-0000000000e4', id
from public.roles where code = 'fighter';
insert into public.fights (id, team_id, fighter_id, opponent_id, weight_class_id, event_name, fight_date)
values ('20000000-0000-4000-8000-0000000000e4', 'aaaaaaaa-0000-4000-8000-000000000001',
        '00000000-0000-4000-8000-0000000000e4', '10000000-0000-4000-8000-000000000001',
        (select min(id) from public.weight_classes), 'Rapor', current_date + 30);
insert into public.fight_camps (id, fight_id, team_id, fighter_id, start_date, end_date, start_weight_kg, target_weight_kg)
values ('30000000-0000-4000-8000-0000000000e4', '20000000-0000-4000-8000-0000000000e4',
        'aaaaaaaa-0000-4000-8000-000000000001', '00000000-0000-4000-8000-0000000000e4',
        current_date - 7, current_date + 30, 80, 70);
insert into public.training_sessions (team_id, fighter_id, type, title, scheduled_at, duration_min, status, rpe)
select 'aaaaaaaa-0000-4000-8000-000000000001', '00000000-0000-4000-8000-0000000000e4',
       'wrestling', 'Rapor', now() + v.shift, 60, v.status, v.rpe
from (values (interval '0', 'completed', 5), (interval '0', 'missed', null),
             (interval '-20 days', 'completed', 9)) v(shift, status, rpe);
insert into public.sparring_sessions (id, team_id, fighter_id, session_date, partner_name, intensity)
values ('70000000-0000-4000-8000-0000000000e1', 'aaaaaaaa-0000-4000-8000-000000000001',
        '00000000-0000-4000-8000-0000000000e4', current_date, 'Aralık içi', 'light'),
       ('70000000-0000-4000-8000-0000000000e2', 'aaaaaaaa-0000-4000-8000-000000000001',
        '00000000-0000-4000-8000-0000000000e4', current_date - 20, 'Aralık dışı', 'light');
insert into public.sparring_rounds (sparring_id, round_no, strikes_landed, strikes_absorbed)
values ('70000000-0000-4000-8000-0000000000e1', 1, 10, 4),
       ('70000000-0000-4000-8000-0000000000e1', 2, 5, 8),
       ('70000000-0000-4000-8000-0000000000e2', 1, 50, 0);

select pg_temp.login('00000000-0000-4000-8000-0000000000e4');
insert into tap (line) select results_eq($q$
  select sum(completed)::int, sum(missed)::int, sum(weekly_load)::int from public.v_training_summary
  where camp_id = '30000000-0000-4000-8000-0000000000e4'
$q$, $q$values (1, 1, 300)$q$, 'SEC-35 antrenman özeti yalnız kamp aralığını sayar (camp_id boş)');
insert into tap (line) select results_eq($q$
  select round_count::int, strike_diff::int from public.v_sparring_summary
  where camp_id = '30000000-0000-4000-8000-0000000000e4'
$q$, $q$values (2, 3)$q$, 'SEC-35 sparring özeti yalnız kamp aralığını sayar');
select pg_temp.login('00000000-0000-4000-8000-000000000003');
insert into tap (line) select is(
  (select count(*) from public.v_sparring_summary where camp_id = '30000000-0000-4000-8000-0000000000e4'), 0::bigint,
  'SEC-35 fizyo sparring özetini göremez');
insert into tap (line) select is(
  (select count(*) from public.v_training_summary where camp_id = '30000000-0000-4000-8000-0000000000e4'), 1::bigint,
  'SEC-35 fizyo antrenman özetini görür');
-- 07: A takımıyla bağı olmayan hesap (06, SEC-20'de A'ya branş antrenörü oldu).
select pg_temp.login('00000000-0000-4000-8000-000000000007');
insert into tap (line) select is(
  (select count(*) from public.v_training_summary where camp_id = '30000000-0000-4000-8000-0000000000e4')
  + (select count(*) from public.v_sparring_summary where camp_id = '30000000-0000-4000-8000-0000000000e4'), 0::bigint,
  'SEC-35 başka takım rapor özeti göremez');
select pg_temp.login(null);
insert into tap (line) select throws_ok($q$select * from public.v_training_summary$q$, '42501', null,
  'SEC-35 oturumsuz rapor okuyamaz');

-- ── SEC-40…47 için ayrı takım G ────────────────────────────────────────
-- c1 Baş Antrenör, c2 Branş Antrenörü, c3 Fizyo, c4 dövüşçü; c5 ve c6 takımsız,
-- c7 başka takımın (H) dövüşçüsü.
reset role;
select set_config('request.jwt.claims', '{}', true);
insert into auth.users (id, email, raw_user_meta_data)
select ('00000000-0000-4000-8000-0000000000c' || i)::uuid, 'sec40c' || i || '@example.test',
       json_build_object('full_name', 'Üye ' || i, 'health_consent', true)::jsonb
from generate_series(1, 7) i;
insert into public.teams (id, name) values
  ('cccccccc-0000-4000-8000-000000000040', 'Takım G'),
  ('eeeeeeee-0000-4000-8000-000000000040', 'Takım H');
insert into public.fighter_profiles (user_id) values
  ('00000000-0000-4000-8000-0000000000c4'), ('00000000-0000-4000-8000-0000000000c7');
insert into public.team_members (team_id, user_id, role_id)
select (v.team || '-0000-4000-8000-000000000040')::uuid, ('00000000-0000-4000-8000-0000000000c' || v.u)::uuid, r.id
from (values ('cccccccc',1,'head_coach'), ('cccccccc',2,'assistant_coach'), ('cccccccc',3,'physio_sc'),
             ('cccccccc',4,'fighter'), ('eeeeeeee',7,'fighter')) v(team, u, role)
join public.roles r on r.code = v.role;
insert into public.team_invites (team_id, role_id, code, expires_at, max_uses, used_count)
select 'cccccccc-0000-4000-8000-000000000040', r.id, v.code, now() + v.sure, 1, v.used
from (values ('SEC40ESKI1', interval '-1 minute', 0), ('SEC40DOLU1', interval '1 day', 1),
             ('SEC40IPTAL', interval '1 day', 0), ('SEC40GECER', interval '1 day', 0)) v(code, sure, used)
join public.roles r on r.code = 'fighter';

-- Üyenin takımdaki rolü ve durumu; satır yoksa null
create function pg_temp.uyelik(p_user text) returns text language sql as $$
  select r.code || '/' || m.status from public.team_members m join public.roles r on r.id = m.role_id
  where m.team_id = 'cccccccc-0000-4000-8000-000000000040'
    and m.user_id = ('00000000-0000-4000-8000-0000000000' || p_user)::uuid
$$;
create function pg_temp.uye(p_user text) returns uuid language sql security definer as $$
  select id from public.team_members
  where team_id = 'cccccccc-0000-4000-8000-000000000040'
    and user_id = ('00000000-0000-4000-8000-0000000000' || p_user)::uuid
$$;

-- ── SEC-40 Geçersiz davet kodu (BR-01, BR-03) ──────────────────────────
select pg_temp.login('00000000-0000-4000-8000-0000000000c1');
insert into tap (line) select lives_ok($q$
  select public.revoke_invite((select id from public.team_invites where code = 'SEC40IPTAL'))
$q$, 'SEC-40 Baş Antrenör kodu iptal eder');
select pg_temp.login('00000000-0000-4000-8000-0000000000c5');
insert into tap (line) select throws_ok($q$select public.join_team('SEC40ESKI1')$q$, 'P0002', null, 'SEC-40 süresi dolmuş kod reddedilir');
insert into tap (line) select throws_ok($q$select public.join_team('SEC40DOLU1')$q$, 'P0002', null, 'SEC-40 tükenmiş kod reddedilir');
insert into tap (line) select throws_ok($q$select public.join_team('SEC40IPTAL')$q$, 'P0002', null, 'SEC-40 iptal edilmiş kod reddedilir');
insert into tap (line) select throws_ok($q$select public.join_team('YOKBOYLE00')$q$, 'P0002', null, 'SEC-40 olmayan kod reddedilir');
select pg_temp.login('00000000-0000-4000-8000-0000000000c7');
insert into tap (line) select throws_ok($q$select public.join_team('SEC40GECER')$q$, '23505', null, 'SEC-40 dövüşçü ikinci takıma giremez');
reset role;
insert into tap (line) select is(
  (select used_count::int from public.team_invites where code = 'SEC40GECER'), 0, 'SEC-40 reddedilen katılma kodu harcamaz');
insert into tap (line) select is(
  (select count(*) from public.team_members where team_id = 'cccccccc-0000-4000-8000-000000000040'), 4::bigint,
  'SEC-40 reddedilenlerin hiçbiri üye olmadı');
select pg_temp.login('00000000-0000-4000-8000-0000000000c5');
insert into tap (line) select lives_ok($q$select public.join_team(' sec40gecer ')$q$, 'SEC-40 geçerli kodla katılır');
select pg_temp.login('00000000-0000-4000-8000-0000000000c6');
insert into tap (line) select throws_ok($q$select public.join_team('SEC40GECER')$q$, 'P0002', null, 'SEC-40 tek kullanımlık kod ikinci kişide reddedilir');

-- ── SEC-41 Rol değiştirme, üye çıkarma, son Baş Antrenör (BR-02) ───────
select pg_temp.login('00000000-0000-4000-8000-0000000000c1');
insert into tap (line) select throws_ok($q$select public.manage_member(pg_temp.uye('c1'), 'assistant_coach', null, false)$q$, '23514', null, 'SEC-41 son Baş Antrenörün rolü değişmez');
insert into tap (line) select throws_ok($q$select public.manage_member(pg_temp.uye('c1'), null, null, true)$q$, '23514', null, 'SEC-41 son Baş Antrenör çıkarılamaz');
insert into tap (line) select throws_ok($q$select public.leave_team('cccccccc-0000-4000-8000-000000000040')$q$, '23514', null, 'SEC-41 son Baş Antrenör ayrılamaz');
insert into tap (line) select throws_ok($q$select public.manage_member(pg_temp.uye('c4'), 'assistant_coach', null, false)$q$, '23514', null, 'SEC-41 dövüşçü ekip rolüne çevrilemez');
insert into tap (line) select throws_ok($q$select public.manage_member(pg_temp.uye('c3'), 'fighter', null, false)$q$, '23514', null, 'SEC-41 ekip üyesi dövüşçüye çevrilemez');
insert into tap (line) select lives_ok($q$select public.manage_member(pg_temp.uye('c3'), 'assistant_coach', 'striking', false)$q$, 'SEC-41 Baş Antrenör rol değiştirir');
insert into tap (line) select lives_ok($q$select public.manage_member(pg_temp.uye('c5'), null, null, true)$q$, 'SEC-41 Baş Antrenör üye çıkarır');
insert into tap (line) select lives_ok($q$select public.manage_member(pg_temp.uye('c2'), 'head_coach', null, false)$q$, 'SEC-41 ikinci Baş Antrenör atanır');
insert into tap (line) select lives_ok($q$select public.manage_member(pg_temp.uye('c1'), 'assistant_coach', 'striking', false)$q$, 'SEC-41 ikincisi varken ilk Baş Antrenörün rolü değişir');
insert into tap (line) select throws_ok($q$select public.manage_member(pg_temp.uye('c4'), null, null, true)$q$, '42501', null, 'SEC-41 rolü alınan kişi artık üye çıkaramaz');
reset role;
insert into tap (line) select is(pg_temp.uyelik('c1'), 'assistant_coach/active', 'SEC-41 ilk Baş Antrenör branş antrenörü oldu');
insert into tap (line) select is(pg_temp.uyelik('c2'), 'head_coach/active', 'SEC-41 yeni Baş Antrenör kayıtlı');
insert into tap (line) select is(pg_temp.uyelik('c3'), 'assistant_coach/active', 'SEC-41 fizyonun yeni rolü kayıtlı');
insert into tap (line) select is(pg_temp.uyelik('c4'), 'fighter/active', 'SEC-41 dövüşçünün rolü değişmedi');
insert into tap (line) select is(pg_temp.uyelik('c5'), 'fighter/removed', 'SEC-41 çıkarılan üyenin kaydı durur');

-- ── SEC-42 Maçı olan rakip silinemez ───────────────────────────────────
insert into public.opponents (id, team_id, full_name) values
  ('10000000-0000-4000-8000-0000000000c1', 'cccccccc-0000-4000-8000-000000000040', 'Maçı var'),
  ('10000000-0000-4000-8000-0000000000c2', 'cccccccc-0000-4000-8000-000000000040', 'Maçı yok');
insert into public.fights (team_id, fighter_id, opponent_id, weight_class_id, event_name, fight_date)
values ('cccccccc-0000-4000-8000-000000000040', '00000000-0000-4000-8000-0000000000c4',
        '10000000-0000-4000-8000-0000000000c1', (select min(id) from public.weight_classes), 'Gala', current_date + 30);
select pg_temp.login('00000000-0000-4000-8000-0000000000c2');
insert into tap (line) select throws_ok($q$
  delete from public.opponents where id = '10000000-0000-4000-8000-0000000000c1'
$q$, '23503', null, 'SEC-42 maçı olan rakip silinemez');
insert into tap (line) select lives_ok($q$
  delete from public.opponents where id = '10000000-0000-4000-8000-0000000000c2'
$q$, 'SEC-42 maçı olmayan rakip silinir');
insert into tap (line) select results_eq(
  $q$select full_name from public.opponents where team_id = 'cccccccc-0000-4000-8000-000000000040'$q$,
  $q$select 'Maçı var'::text$q$, 'SEC-42 yalnız maçı olan rakip kaldı');

-- ── SEC-43 Güncelleme notu sakatlığın durumunu değiştirir ──────────────
reset role;
update public.team_members set role_id = (select id from public.roles where code = 'physio_sc')
where id = pg_temp.uye('c3');
insert into public.injuries (id, team_id, fighter_id, category_id, severity)
select v.id::uuid, 'cccccccc-0000-4000-8000-000000000040', '00000000-0000-4000-8000-0000000000c4',
       (select min(id) from public.injury_categories), 2
from (values ('40000000-0000-4000-8000-0000000000c1'), ('40000000-0000-4000-8000-0000000000c2')) v(id);
select pg_temp.login('00000000-0000-4000-8000-0000000000c3');
insert into tap (line) select lives_ok($q$
  insert into public.injury_updates (injury_id, status, note)
  values ('40000000-0000-4000-8000-0000000000c1', 'recovering', 'Yürüyüş ağrısız')
$q$, 'SEC-43 fizyo "İyileşiyor" yazar');
insert into tap (line) select is(
  (select status from public.injuries where id = '40000000-0000-4000-8000-0000000000c1'), 'recovering', 'SEC-43 sakatlık "İyileşiyor" oldu');
insert into tap (line) select lives_ok($q$
  insert into public.injury_updates (injury_id, status, note)
  values ('40000000-0000-4000-8000-0000000000c1', 'healed', 'Tam hareket')
$q$, 'SEC-43 fizyo "İyileşti" yazar');
insert into tap (line) select is(
  (select status from public.injuries where id = '40000000-0000-4000-8000-0000000000c1'), 'healed', 'SEC-43 sakatlık "İyileşti" oldu');
insert into tap (line) select is(
  (select status from public.injuries where id = '40000000-0000-4000-8000-0000000000c2'), 'active', 'SEC-43 öteki sakatlık değişmedi');

-- ── SEC-44 Ayrılan kişi eski kodla geri dönemez (0026) ─────────────────
reset role;
insert into public.team_invites (team_id, role_id, code, expires_at, max_uses, created_at)
select 'cccccccc-0000-4000-8000-000000000040', r.id, v.code, now() + interval '1 day', 5, now() + v.uretim
from (values ('SEC44ESKI1', interval '-1 hour'), ('SEC44YENI1', interval '1 second')) v(code, uretim)
join public.roles r on r.code = 'physio_sc';
select pg_temp.login('00000000-0000-4000-8000-0000000000c6');
insert into tap (line) select lives_ok($q$select public.join_team('SEC44ESKI1')$q$, 'SEC-44 hiç üye olmamış kişi kodla katılır');
select pg_temp.login('00000000-0000-4000-8000-0000000000c2');
insert into tap (line) select lives_ok($q$select public.manage_member(pg_temp.uye('c6'), null, null, true)$q$, 'SEC-44 Baş Antrenör üyeyi çıkarır');
select pg_temp.login('00000000-0000-4000-8000-0000000000c6');
insert into tap (line) select throws_ok($q$select public.join_team('SEC44ESKI1')$q$, 'P0002', null, 'SEC-44 çıkarılan kişi aynı kodla dönemez');
reset role;
insert into tap (line) select is(
  (select used_count::int from public.team_invites where code = 'SEC44ESKI1'), 1, 'SEC-44 reddedilen dönüş kodu harcamaz');
select pg_temp.login('00000000-0000-4000-8000-0000000000c6');
insert into tap (line) select lives_ok($q$select public.join_team('SEC44YENI1')$q$, 'SEC-44 sonradan üretilen kodla döner');

-- ── SEC-45 Yasak varken eski sparring düzenlenir (0026) ────────────────
reset role;
insert into public.sparring_sessions (id, team_id, fighter_id, session_date, partner_name, intensity)
values ('50000000-0000-4000-8000-0000000000c1', 'cccccccc-0000-4000-8000-000000000040',
        '00000000-0000-4000-8000-0000000000c4', current_date, 'Partner', 'light'),
       ('50000000-0000-4000-8000-0000000000c2', 'cccccccc-0000-4000-8000-000000000040',
        '00000000-0000-4000-8000-0000000000c4', current_date - 5, 'Partner', 'light');
insert into public.training_restrictions (team_id, fighter_id, level, starts_on)
values ('cccccccc-0000-4000-8000-000000000040', '00000000-0000-4000-8000-0000000000c4', 'no_sparring', current_date);
select pg_temp.login('00000000-0000-4000-8000-0000000000c2');
insert into tap (line) select lives_ok($q$
  update public.sparring_sessions set session_date = current_date, partner_name = 'Yeni partner'
  where id = '50000000-0000-4000-8000-0000000000c1'
$q$, 'SEC-45 yasaklı gündeki kaydın partneri değişir');
insert into tap (line) select is(
  (select partner_name from public.sparring_sessions where id = '50000000-0000-4000-8000-0000000000c1'), 'Yeni partner', 'SEC-45 değişiklik kayıtlı');
insert into tap (line) select throws_ok($q$
  update public.sparring_sessions set session_date = current_date
  where id = '50000000-0000-4000-8000-0000000000c2'
$q$, '23514', null, 'SEC-45 kayıt yasaklı güne taşınamaz');
insert into tap (line) select throws_ok($q$
  insert into public.sparring_sessions (team_id, fighter_id, session_date, partner_name, intensity)
  values ('cccccccc-0000-4000-8000-000000000040', '00000000-0000-4000-8000-0000000000c4', current_date, 'P', 'light')
$q$, '23514', null, 'SEC-45 yasaklı güne yeni kayıt açılamaz');

-- ── SEC-46 Takım dışındaki kişi yasağı ve kampı öğrenemez (0026) ───────
reset role;
insert into public.fight_camps (id, team_id, fighter_id, fight_id, start_date, end_date, start_weight_kg, target_weight_kg)
select '60000000-0000-4000-8000-0000000000c1', team_id, fighter_id, id, current_date - 30, current_date - 1, 77, 70
from public.fights where team_id = 'cccccccc-0000-4000-8000-000000000040';
insert into public.weight_targets (camp_id, target_date, target_kg)
values ('60000000-0000-4000-8000-0000000000c1', current_date - 1, 70);
create temp table sec46 as select id as fight_id from public.fights where team_id = 'cccccccc-0000-4000-8000-000000000040';
grant select on sec46 to authenticated;
select pg_temp.login('00000000-0000-4000-8000-0000000000c7');
insert into tap (line) select throws_ok($q$
  insert into public.sparring_sessions (team_id, fighter_id, session_date, partner_name, intensity)
  values ('cccccccc-0000-4000-8000-000000000040', '00000000-0000-4000-8000-0000000000c4', current_date, 'P', 'light')
$q$, '42501', null, 'SEC-46 yabancı, yasaklı günde de yalnız yetki hatası alır');
insert into tap (line) select throws_ok($q$
  insert into public.fight_camps (team_id, fighter_id, fight_id, start_date, end_date, start_weight_kg, target_weight_kg)
  select 'cccccccc-0000-4000-8000-000000000040', '00000000-0000-4000-8000-0000000000c4', fight_id,
         current_date - 10, current_date - 5, 77, 70 from sec46
$q$, '42501', null, 'SEC-46 yabancı, çakışan kampta da yalnız yetki hatası alır');

-- ── SEC-47 Tartı gününden sonra kilo bildirimi yok (0026) ──────────────
reset role;
insert into public.weight_logs (id, team_id, fighter_id, camp_id, log_date, period, weight_kg) values
  ('70000000-0000-4000-8000-0000000000c1', 'cccccccc-0000-4000-8000-000000000040', '00000000-0000-4000-8000-0000000000c4',
   '60000000-0000-4000-8000-0000000000c1', current_date - 1, 'morning', 73),
  ('70000000-0000-4000-8000-0000000000c2', 'cccccccc-0000-4000-8000-000000000040', '00000000-0000-4000-8000-0000000000c4',
   '60000000-0000-4000-8000-0000000000c1', current_date, 'morning', 73);
insert into tap (line) select is(
  exists (select 1 from public.notifications where type = 'weight' and related_id = '70000000-0000-4000-8000-0000000000c1'), true,
  'SEC-47 tartı günündeki hedef üstü tartı bildirim üretir');
insert into tap (line) select is(
  exists (select 1 from public.notifications where type = 'weight' and related_id = '70000000-0000-4000-8000-0000000000c2'), false,
  'SEC-47 tartı gününden sonraki tartı bildirim üretmez');

-- ── Rapor ──────────────────────────────────────────────────────────────
reset role;
do $$
declare v_ok int; v_fail int; v_list text;
begin
  select count(*) filter (where line like 'ok %'),
         count(*) filter (where line like 'not ok %'),
         coalesce(string_agg(line, E'\n' order by n) filter (where line like 'not ok %'), '')
    into v_ok, v_fail, v_list from tap;
  raise exception E'SONUÇ: % geçti, % kaldı\n%', v_ok, v_fail, v_list;
end $$;
rollback;
