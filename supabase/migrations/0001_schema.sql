-- RoundZero 0001: 26 tablo ve indeksler (docs/04-database-design.md)
begin;

-- Sistem tabloları: yalnız sistem sahibi Supabase panelinden değiştirir
create table public.roles (
  id smallint generated always as identity primary key,
  code text not null unique,
  name text not null
);
create table public.permissions (
  id smallint generated always as identity primary key,
  module text not null,
  action text not null check (action in ('create','read','update','delete')),
  unique (module, action)
);
create table public.role_permissions (
  role_id smallint not null references public.roles on delete cascade,
  permission_id smallint not null references public.permissions on delete cascade,
  primary key (role_id, permission_id)
);
create table public.weight_classes (
  id smallint generated always as identity primary key,
  name text not null unique,
  limit_kg numeric(5,2) not null check (limit_kg > 0)
);
create table public.injury_categories (
  id smallint generated always as identity primary key,
  name text not null unique
);

-- Hesap ve takım
create table public.profiles (
  id uuid primary key references auth.users on delete cascade,
  full_name text not null check (char_length(full_name) between 2 and 80),
  phone text,
  avatar_url text,
  health_consent_at timestamptz,
  created_at timestamptz not null default now()
);
create table public.fighter_profiles (
  user_id uuid primary key references public.profiles on delete cascade,
  nickname text,
  weight_class_id smallint references public.weight_classes,
  height_cm smallint check (height_cm between 120 and 230),
  reach_cm smallint check (reach_cm between 120 and 250),
  stance text check (stance in ('orthodox','southpaw','switch')),
  wins smallint not null default 0 check (wins >= 0),
  losses smallint not null default 0 check (losses >= 0),
  draws smallint not null default 0 check (draws >= 0)
);
create table public.teams (
  id uuid primary key default gen_random_uuid(),
  name text not null check (char_length(name) between 2 and 60),
  created_by uuid references public.profiles on delete set null,
  created_at timestamptz not null default now()
);
create table public.team_members (
  id uuid primary key default gen_random_uuid(),
  team_id uuid not null references public.teams on delete cascade,
  user_id uuid not null references public.profiles on delete cascade,
  role_id smallint not null references public.roles,
  discipline text check (discipline in ('striking','wrestling','bjj')),
  is_fighter boolean not null default false,  -- tetikleyici doldurur
  status text not null default 'active' check (status in ('active','left','removed')),
  joined_at timestamptz not null default now(),
  left_at timestamptz
);
-- Kullanıcı birden fazla takımda olabilir; takım başına tek aktif üyelik
create unique index team_members_one_per_team on public.team_members (team_id, user_id) where status = 'active';
-- Dövüşçü üyeliği aynı anda yalnız bir takımda
create unique index team_members_one_fighter on public.team_members (user_id) where status = 'active' and is_fighter;

create table public.team_invites (
  id uuid primary key default gen_random_uuid(),
  team_id uuid not null references public.teams on delete cascade,
  role_id smallint not null references public.roles,
  code text not null unique,
  expires_at timestamptz not null,
  max_uses smallint not null check (max_uses between 1 and 50),
  used_count smallint not null default 0 check (used_count <= max_uses),
  revoked_at timestamptz,
  created_by uuid references public.profiles on delete set null
);

-- Maç ve kamp
create table public.opponents (
  version integer not null default 1,
  id uuid primary key default gen_random_uuid(),
  team_id uuid not null references public.teams on delete cascade,
  full_name text not null,
  weight_class_id smallint references public.weight_classes,
  stance text check (stance in ('orthodox','southpaw','switch')),
  reach_cm smallint check (reach_cm between 120 and 250),
  record text,
  notes text,
  unique (id, team_id)
);
create table public.fights (
  id uuid primary key default gen_random_uuid(),
  team_id uuid not null references public.teams on delete cascade,
  fighter_id uuid not null references public.fighter_profiles on delete cascade,
  opponent_id uuid not null,
  weight_class_id smallint not null references public.weight_classes,
  event_name text not null,
  fight_date date not null,
  scheduled_rounds smallint not null default 3 check (scheduled_rounds in (3,5)),
  status text not null default 'scheduled' check (status in ('scheduled','completed','cancelled')),
  result text check (result in ('win','loss','draw','no_contest')),
  method text check (method in ('ko_tko','submission','decision','other')),
  unique (id, team_id, fighter_id),
  foreign key (opponent_id, team_id) references public.opponents (id, team_id)
);
create table public.fight_camps (
  version integer not null default 1,
  id uuid primary key default gen_random_uuid(),
  fight_id uuid not null unique,
  team_id uuid not null,
  fighter_id uuid not null,
  start_date date not null,
  end_date date not null,
  start_weight_kg numeric(5,2) not null check (start_weight_kg between 30 and 200),
  target_weight_kg numeric(5,2) not null check (target_weight_kg between 30 and 200),
  status text not null default 'active' check (status in ('planned','active','completed','cancelled')),
  notes text,
  check (end_date >= start_date),
  unique (id, team_id, fighter_id),
  foreign key (fight_id, team_id, fighter_id)
    references public.fights (id, team_id, fighter_id) on delete cascade
);
create unique index fight_camps_one_active on public.fight_camps (team_id, fighter_id) where status = 'active';

-- Kilo ve günlük durum
create table public.weight_targets (
  id uuid primary key default gen_random_uuid(),
  camp_id uuid not null references public.fight_camps on delete cascade,
  target_date date not null,
  target_kg numeric(5,2) not null check (target_kg between 30 and 200),
  unique (camp_id, target_date)
);
create table public.weight_logs (
  id uuid primary key default gen_random_uuid(),
  team_id uuid not null references public.teams on delete cascade,
  fighter_id uuid not null references public.fighter_profiles on delete cascade,
  camp_id uuid,
  log_date date not null default current_date,
  period text not null check (period in ('morning','evening')),
  weight_kg numeric(5,2) not null check (weight_kg between 30 and 200),
  unique (team_id, fighter_id, log_date, period),
  foreign key (camp_id, team_id, fighter_id)
    references public.fight_camps (id, team_id, fighter_id) on delete set null (camp_id)
);
create table public.daily_checkins (
  id uuid primary key default gen_random_uuid(),
  team_id uuid not null references public.teams on delete cascade,
  fighter_id uuid not null references public.fighter_profiles on delete cascade,
  checkin_date date not null default current_date,
  sleep_h numeric(3,1) check (sleep_h between 0 and 24),
  fatigue smallint not null check (fatigue between 1 and 5),
  water_l numeric(4,2) check (water_l between 0 and 15),
  note text,
  unique (team_id, fighter_id, checkin_date)
);

-- Sağlık
create table public.injuries (
  version integer not null default 1,
  id uuid primary key default gen_random_uuid(),
  team_id uuid not null references public.teams on delete cascade,
  fighter_id uuid not null references public.fighter_profiles on delete cascade,
  category_id smallint not null references public.injury_categories,
  severity smallint not null check (severity between 1 and 5),
  status text not null default 'active' check (status in ('active','recovering','healed')),
  occurred_on date not null default current_date,
  diagnosis_note text,
  unique (id, team_id, fighter_id)
);
create table public.injury_updates (
  id uuid primary key default gen_random_uuid(),
  injury_id uuid not null references public.injuries on delete cascade,
  author_id uuid default auth.uid() references public.profiles on delete set null,
  status text not null check (status in ('active','recovering','healed')),
  note text not null,
  created_at timestamptz not null default now()
);
create table public.pain_reports (
  id uuid primary key default gen_random_uuid(),
  team_id uuid not null references public.teams on delete cascade,
  fighter_id uuid not null references public.fighter_profiles on delete cascade,
  category_id smallint not null references public.injury_categories,
  pain_level smallint not null check (pain_level between 1 and 10),
  note text,
  status text not null default 'new' check (status in ('new','reviewed')),
  created_at timestamptz not null default now()
);
create table public.training_restrictions (
  id uuid primary key default gen_random_uuid(),
  team_id uuid not null references public.teams on delete cascade,
  fighter_id uuid not null references public.fighter_profiles on delete cascade,
  injury_id uuid,
  level text not null check (level in ('no_sparring','light_contact')),
  public_note text check (char_length(public_note) <= 140),
  starts_on date not null default current_date,
  ends_on date,
  check (ends_on is null or ends_on >= starts_on),
  foreign key (injury_id, team_id, fighter_id)
    references public.injuries (id, team_id, fighter_id) on delete set null (injury_id)
);

-- Antrenman ve sparring
create table public.training_sessions (
  version integer not null default 1,
  id uuid primary key default gen_random_uuid(),
  team_id uuid not null references public.teams on delete cascade,
  fighter_id uuid not null references public.fighter_profiles on delete cascade,
  camp_id uuid,
  type text not null check (type in ('striking','wrestling','bjj','sparring','conditioning','strength','recovery')),
  title text not null,
  scheduled_at timestamptz not null,
  duration_min smallint not null check (duration_min between 10 and 300),
  status text not null default 'planned' check (status in ('planned','completed','missed','cancelled')),
  rpe smallint check (rpe between 1 and 10),
  coach_note text,
  fighter_note text,
  unique (id, team_id, fighter_id),
  foreign key (camp_id, team_id, fighter_id)
    references public.fight_camps (id, team_id, fighter_id) on delete set null (camp_id)
);
create table public.sparring_sessions (
  version integer not null default 1,
  id uuid primary key default gen_random_uuid(),
  team_id uuid not null references public.teams on delete cascade,
  fighter_id uuid not null references public.fighter_profiles on delete cascade,
  camp_id uuid,
  training_session_id uuid,
  session_date date not null default current_date,
  partner_name text not null,
  intensity text not null check (intensity in ('light','medium','hard')),
  note text,
  foreign key (camp_id, team_id, fighter_id)
    references public.fight_camps (id, team_id, fighter_id) on delete set null (camp_id),
  foreign key (training_session_id, team_id, fighter_id)
    references public.training_sessions (id, team_id, fighter_id) on delete set null (training_session_id)
);
create table public.sparring_rounds (
  version integer not null default 1,
  id uuid primary key default gen_random_uuid(),
  sparring_id uuid not null references public.sparring_sessions on delete cascade,
  round_no smallint not null check (round_no between 1 and 20),
  strikes_landed smallint not null default 0 check (strikes_landed >= 0),
  strikes_absorbed smallint not null default 0 check (strikes_absorbed >= 0),
  takedowns_landed smallint not null default 0 check (takedowns_landed >= 0),
  takedowns_conceded smallint not null default 0 check (takedowns_conceded >= 0),
  sub_attempts smallint not null default 0 check (sub_attempts >= 0),
  rating smallint check (rating between 1 and 10),
  note text,
  unique (sparring_id, round_no)
);

-- Analiz: maç başına tek, ekipçe düzenlenen kayıt
create table public.opponent_analyses (
  version integer not null default 1,
  id uuid primary key default gen_random_uuid(),
  fight_id uuid not null unique references public.fights on delete cascade,
  author_id uuid default auth.uid() references public.profiles on delete set null,
  summary text not null,
  game_plan text,
  is_published boolean not null default false,
  updated_at timestamptz not null default now()
);
create table public.round_analyses (
  version integer not null default 1,
  id uuid primary key default gen_random_uuid(),
  analysis_id uuid not null references public.opponent_analyses on delete cascade,
  round_no smallint not null check (round_no between 1 and 5),
  tendencies text,
  strengths text,
  weaknesses text,
  plan text,
  unique (analysis_id, round_no)
);

-- Destek
create table public.notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles on delete cascade,
  team_id uuid references public.teams on delete cascade,
  type text not null check (type in ('team','camp','weight','pain','injury','restriction','analysis','training')),
  title text not null,
  body text,
  related_id uuid,
  read_at timestamptz,
  created_at timestamptz not null default now()
);

-- İndeksler
create index notifications_user_idx on public.notifications (user_id, created_at desc);
create index on public.team_members (user_id);
create index on public.team_members (team_id);
create index on public.opponents (team_id);
create index on public.fights (team_id, fighter_id);
create index on public.fights (fighter_id);
create index on public.fights (opponent_id);
create index on public.fight_camps (fighter_id);
create index on public.weight_logs (fighter_id, log_date desc);
create index on public.daily_checkins (fighter_id, checkin_date desc);
create index on public.pain_reports (team_id, fighter_id);
create index on public.pain_reports (fighter_id);
create index on public.injuries (team_id, fighter_id);
create index on public.injuries (fighter_id);
create index on public.injury_updates (injury_id);
create index on public.training_restrictions (team_id, fighter_id);
create index on public.training_restrictions (fighter_id);
create index on public.training_sessions (team_id, fighter_id, scheduled_at desc);
create index on public.training_sessions (fighter_id);
create index on public.sparring_sessions (team_id, fighter_id, session_date desc);
create index on public.sparring_sessions (fighter_id);

commit;
