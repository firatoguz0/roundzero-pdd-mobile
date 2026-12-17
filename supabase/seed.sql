-- RoundZero başlangıç verisi: roller, sıkletler, sakatlık bölgeleri, izin matrisi
begin;

insert into public.roles (code, name) values
  ('head_coach','Baş Antrenör'), ('assistant_coach','Branş Antrenörü'),
  ('physio_sc','Fizyoterapist/Kondisyoner'), ('fighter','Dövüşçü');

insert into public.weight_classes (name, limit_kg) values
  ('Flyweight',56.70), ('Bantamweight',61.20), ('Featherweight',65.80),
  ('Lightweight',70.30), ('Welterweight',77.10), ('Middleweight',83.90),
  ('Light Heavyweight',93.00), ('Heavyweight',120.20);

insert into public.injury_categories (name) values
  ('Baş/Yüz'), ('Boyun'), ('Omuz'), ('Dirsek'), ('El/Bilek'), ('Kaburga/Gövde'),
  ('Bel/Sırt'), ('Kalça/Kasık'), ('Diz'), ('Ayak/Bilek'), ('Diğer');

insert into public.permissions (module, action)
select m, a
from unnest(array['team','members','invites','fighters','opponents','fights','camps','weight',
  'checkins','pain','injuries','restrictions','training','sparring','analyses','reports']) m
cross join unnest(array['create','read','update','delete']) a;

with matrix(role_code, module, actions) as (values
  ('head_coach','team','RU'), ('head_coach','members','RUD'), ('head_coach','invites','CRUD'),
  ('head_coach','fighters','RU'), ('head_coach','opponents','CRUD'), ('head_coach','fights','CRUD'),
  ('head_coach','camps','CRUD'), ('head_coach','weight','CRUD'), ('head_coach','checkins','CRUD'),
  ('head_coach','pain','RU'), ('head_coach','injuries','CRU'), ('head_coach','restrictions','CRU'),
  ('head_coach','training','CRUD'), ('head_coach','sparring','CRUD'), ('head_coach','analyses','CRUD'),
  ('head_coach','reports','R'),
  ('assistant_coach','team','R'), ('assistant_coach','members','R'), ('assistant_coach','fighters','R'),
  ('assistant_coach','opponents','CRU'), ('assistant_coach','fights','R'), ('assistant_coach','camps','R'),
  ('assistant_coach','restrictions','R'), ('assistant_coach','training','CRU'),
  ('assistant_coach','sparring','CRUD'), ('assistant_coach','analyses','CRU'), ('assistant_coach','reports','R'),
  ('physio_sc','team','R'), ('physio_sc','members','R'), ('physio_sc','fighters','R'),
  ('physio_sc','fights','R'), ('physio_sc','camps','R'), ('physio_sc','weight','R'),
  ('physio_sc','checkins','R'), ('physio_sc','pain','RU'), ('physio_sc','injuries','CRU'),
  ('physio_sc','restrictions','CRU'), ('physio_sc','training','CRU'), ('physio_sc','reports','R'),
  ('fighter','team','R'), ('fighter','members','R'), ('fighter','fighters','RU'),
  ('fighter','opponents','R'), ('fighter','fights','R'), ('fighter','camps','R'),
  ('fighter','weight','CRUD'), ('fighter','checkins','CRU'), ('fighter','pain','CR'),
  ('fighter','injuries','R'), ('fighter','restrictions','R'), ('fighter','training','RU'),
  ('fighter','sparring','R'), ('fighter','analyses','R'), ('fighter','reports','R')
)
insert into public.role_permissions (role_id, permission_id)
select r.id, p.id
from matrix x
join public.roles r on r.code = x.role_code
join public.permissions p on p.module = x.module
 and position(upper(left(p.action,1)) in x.actions) > 0;

commit;
