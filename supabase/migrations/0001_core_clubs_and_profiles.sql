-- ===========================================================================
-- 0001 — Core Clubes schema: profiles, clubs, memberships, materials,
--        learning_objects, messages, mastery, log_entries, escalations,
--        payments, hardened RLS, auth trigger & security_invoker views.
--
-- Hard rules enforced in Postgres:
--  * Group spaces only — zero student-to-student DMs.
--  * Under-18 learners require guardian_approved = true before posting chat.
--  * Students cannot self-approve consent, escalate role, forge AI messages,
--    self-verify Logbook work, self-grant mastery, or join paid clubs free.
--  * All views use security_invoker = true so PostgREST enforces caller RLS.
-- ===========================================================================

create extension if not exists "pgcrypto";
create extension if not exists "pg_trgm";

-- ---------------------------------------------------------------- profiles
create table if not exists public.profiles (
  id                 uuid primary key references auth.users on delete cascade,
  display_name       text        not null,
  role               text        not null default 'student'
                       check (role in ('student','mentor','parent')),
  headline           text,
  bio                text,
  avatar_url         text,
  age_band           text        check (age_band in ('7-9','10-12','13-15','16-18','adult')),
  guardian_id        uuid        references public.profiles(id) on delete set null,
  guardian_approved  boolean     not null default false,
  mentor_verified    boolean     not null default false,
  id_check_ref       text,
  share_profile      boolean     not null default false,
  created_at         timestamptz not null default now(),
  updated_at         timestamptz not null default now()
);

create index if not exists profiles_role_idx on public.profiles(role);
create index if not exists profiles_guardian_idx on public.profiles(guardian_id);

-- Auto-create a safe profile row on every new Supabase Auth signup.
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  requested_role text := coalesce(new.raw_user_meta_data ->> 'role', 'student');
  requested_age  text := new.raw_user_meta_data ->> 'age_band';
  safe_role      text;
  safe_age       text;
  safe_name      text;
begin
  safe_role := case
    when requested_role in ('student','mentor','parent') then requested_role
    else 'student'
  end;

  safe_age := case
    when requested_age in ('7-9','10-12','13-15','16-18','adult') then requested_age
    when safe_role in ('mentor','parent') then 'adult'
    else '13-15'
  end;

  safe_name := coalesce(
    nullif(trim(new.raw_user_meta_data ->> 'display_name'), ''),
    nullif(split_part(coalesce(new.email, ''), '@', 1), ''),
    'Clubes Learner'
  );

  insert into public.profiles (
    id, display_name, role, age_band, guardian_approved, mentor_verified
  )
  values (
    new.id,
    safe_name,
    safe_role,
    safe_age,
    (safe_age = 'adult' or safe_role in ('mentor','parent')),
    false
  )
  on conflict (id) do nothing;

  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- Lock sensitive columns on public.profiles against client self-modification.
create or replace function public.guard_profile_sensitive_columns()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if coalesce(auth.role(), '') <> 'service_role'
     and current_user not in ('postgres', 'supabase_admin') then
    if new.role is distinct from old.role
       or new.guardian_approved is distinct from old.guardian_approved
       or new.mentor_verified is distinct from old.mentor_verified
       or new.age_band is distinct from old.age_band
       or new.guardian_id is distinct from old.guardian_id
       or new.id_check_ref is distinct from old.id_check_ref then
      raise exception 'Sensitive profile fields can only be updated by verified server workflows';
    end if;
  end if;
  new.updated_at := now();
  return new;
end;
$$;

drop trigger if exists trg_profiles_guard_sensitive on public.profiles;
create trigger trg_profiles_guard_sensitive
  before update on public.profiles
  for each row execute function public.guard_profile_sensitive_columns();

-- ------------------------------------------------------------------ clubs
create table if not exists public.clubs (
  id             uuid primary key default gen_random_uuid(),
  mentor_id      uuid        not null references public.profiles(id) on delete restrict,
  title          text        not null,
  focus          text        not null,
  category       text        not null,
  level          text        not null default 'Beginner'
                   check (level in ('Beginner','Intermediate','Advanced')),
  tone           text        not null default 'blue'
                   check (tone in ('blue','pink','sun','mint')),
  weeks          int         not null default 8 check (weeks between 1 and 52),
  weekly_minutes int         not null default 60 check (weekly_minutes between 15 and 600),
  max_members    int         not null default 20 check (max_members between 2 and 500),
  is_paid        boolean     not null default false,
  price_naira    int         not null default 0 check (price_naira >= 0),
  requirements   text[]      not null default '{}',
  tags           text[]      not null default '{}',
  cover_url      text,
  status         text        not null default 'open'
                   check (status in ('draft','open','paused','archived')),
  created_at     timestamptz not null default now(),
  updated_at     timestamptz not null default now()
);

create index if not exists clubs_mentor_idx   on public.clubs(mentor_id);
create index if not exists clubs_category_idx on public.clubs(category);
create index if not exists clubs_status_idx   on public.clubs(status);
create index if not exists clubs_title_trgm   on public.clubs using gin (title gin_trgm_ops);

-- ------------------------------------------------------------- memberships
create table if not exists public.memberships (
  id            uuid primary key default gen_random_uuid(),
  club_id       uuid        not null references public.clubs(id) on delete cascade,
  user_id       uuid        not null references public.profiles(id) on delete cascade,
  role          text        not null default 'member'
                  check (role in ('mentor','member','parent')),
  joined_at     timestamptz not null default now(),
  left_at       timestamptz,
  payment_state text        not null default 'not_required'
                  check (payment_state in ('not_required','pending','paid','refunded','waived')),
  unique (club_id, user_id)
);

create index if not exists memberships_user_idx on public.memberships(user_id);
create index if not exists memberships_club_idx on public.memberships(club_id);

-- Prevent non-mentor clients from altering role or payment_state on update.
create or replace function public.guard_membership_mutations()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if coalesce(auth.role(), '') <> 'service_role'
     and current_user not in ('postgres', 'supabase_admin')
     and not exists (
       select 1 from public.clubs c
       where c.id = old.club_id and c.mentor_id = auth.uid()
     ) then
    if new.role is distinct from old.role
       or new.payment_state is distinct from old.payment_state then
      raise exception 'Only verified payment webhooks or mentors may modify membership entitlements';
    end if;
  end if;
  return new;
end;
$$;

drop trigger if exists trg_memberships_guard on public.memberships;
create trigger trg_memberships_guard
  before update on public.memberships
  for each row execute function public.guard_membership_mutations();

-- --------------------------------------------------------------- materials
create table if not exists public.materials (
  id                uuid primary key default gen_random_uuid(),
  club_id           uuid        not null references public.clubs(id) on delete cascade,
  uploaded_by       uuid        not null references public.profiles(id) on delete cascade,
  title             text        not null,
  kind              text        not null
                      check (kind in ('document','slides','video','audio','notes','link')),
  storage_path      text,
  source_url        text,
  size_bytes        bigint,
  duration_seconds  int,
  page_count        int,
  status            text        not null default 'uploaded'
                      check (status in ('uploaded','extracting','ready','failed')),
  extracted_text    text,
  ai_outline        jsonb       not null default '[]'::jsonb,
  created_at        timestamptz not null default now()
);

create index if not exists materials_club_idx on public.materials(club_id, created_at desc);

-- --------------------------------------------------------- learning objects
create table if not exists public.learning_objects (
  id            uuid primary key default gen_random_uuid(),
  club_id       uuid        not null references public.clubs(id) on delete cascade,
  material_id   uuid        references public.materials(id) on delete cascade,
  mode          text        not null check (mode in ('tutor','imagine','assess')),
  title         text        not null,
  body          jsonb       not null default '{}'::jsonb,
  difficulty    int         not null default 1 check (difficulty between 1 and 5),
  sequence      int         not null default 0,
  status        text        not null default 'draft'
                  check (status in ('draft','published','retired')),
  created_by    uuid        references public.profiles(id) on delete set null,
  created_at    timestamptz not null default now(),
  published_at  timestamptz
);

create index if not exists learning_objects_club_idx
  on public.learning_objects(club_id, mode, sequence);
create index if not exists learning_objects_material_idx
  on public.learning_objects(material_id);

-- --------------------------------------------------------------- messages
-- Group chat only (zero student DMs). client_msg_id supports idempotent
-- offline outbox replay.
create table if not exists public.messages (
  id            uuid primary key default gen_random_uuid(),
  club_id       uuid        not null references public.clubs(id) on delete cascade,
  sender_id     uuid        references public.profiles(id) on delete set null,
  body          text        not null,
  mode          text        check (mode in ('tutor','imagine','assess')),
  is_ai         boolean     not null default false,
  material_id   uuid        references public.materials(id) on delete set null,
  attachment    jsonb       not null default '{}'::jsonb,
  client_msg_id uuid,
  created_at    timestamptz not null default now(),
  edited_at     timestamptz
);

alter table public.messages
  add column if not exists client_msg_id uuid;

create index if not exists messages_club_idx
  on public.messages(club_id, created_at);
create unique index if not exists messages_client_msg_id_uidx
  on public.messages(club_id, sender_id, client_msg_id)
  where client_msg_id is not null;

-- ---------------------------------------------------------------- mastery
create table if not exists public.mastery (
  id             uuid primary key default gen_random_uuid(),
  student_id     uuid        not null references public.profiles(id) on delete cascade,
  club_id        uuid        not null references public.clubs(id) on delete cascade,
  concept        text        not null,
  level          int         not null default 0 check (level between 0 and 3),
  accuracy       numeric(4,3) not null default 0 check (accuracy between 0 and 1),
  streak         int         not null default 0,
  attempts       int         not null default 0,
  misconceptions jsonb       not null default '[]'::jsonb,
  last_seen_at   timestamptz not null default now(),
  unique (student_id, club_id, concept)
);

create index if not exists mastery_student_idx on public.mastery(student_id);

-- ---------------------------------------------------------------- logbook
create table if not exists public.log_entries (
  id            uuid primary key default gen_random_uuid(),
  student_id    uuid        not null references public.profiles(id) on delete cascade,
  club_id       uuid        not null references public.clubs(id) on delete cascade,
  title         text        not null,
  mode          text        not null check (mode in ('tutor','imagine','assess')),
  note          text,
  evidence      jsonb       not null default '{}'::jsonb,
  points        int         not null default 0 check (points >= 0),
  verified_by   uuid        references public.profiles(id) on delete set null,
  verified_at   timestamptz,
  is_public     boolean     not null default false,
  completed_at  timestamptz not null default now()
);

create index if not exists log_entries_student_idx
  on public.log_entries(student_id, completed_at desc);

-- Prevent students from forging mentor verification or XP points.
create or replace function public.guard_log_entry_verification()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if coalesce(auth.role(), '') <> 'service_role'
     and current_user not in ('postgres', 'supabase_admin')
     and not exists (
       select 1 from public.clubs c
       where c.id = new.club_id and c.mentor_id = auth.uid()
     ) then
    if tg_op = 'INSERT' then
      new.verified_by := null;
      new.verified_at := null;
      new.points := 0;
    elsif tg_op = 'UPDATE' then
      if new.verified_by is distinct from old.verified_by
         or new.verified_at is distinct from old.verified_at
         or new.points is distinct from old.points then
        raise exception 'Only the club mentor or verified assessment service may verify log entries or award points';
      end if;
    end if;
  end if;
  return new;
end;
$$;

drop trigger if exists trg_log_entries_guard on public.log_entries;
create trigger trg_log_entries_guard
  before insert or update on public.log_entries
  for each row execute function public.guard_log_entry_verification();

-- ------------------------------------------------------------- escalations
create table if not exists public.escalations (
  id           uuid primary key default gen_random_uuid(),
  club_id      uuid        not null references public.clubs(id) on delete cascade,
  student_id   uuid        not null references public.profiles(id) on delete cascade,
  concept      text        not null,
  reason       text        not null,
  status       text        not null default 'open'
                 check (status in ('open','acknowledged','resolved')),
  created_at   timestamptz not null default now(),
  resolved_at  timestamptz
);

create index if not exists escalations_club_idx
  on public.escalations(club_id, status, created_at desc);

-- -------------------------------------------------------------- payments
create table if not exists public.payments (
  id                 uuid primary key default gen_random_uuid(),
  club_id            uuid        not null references public.clubs(id) on delete cascade,
  payer_id           uuid        references public.profiles(id) on delete set null,
  amount_naira       int         not null check (amount_naira >= 0),
  platform_fee       int         not null default 0,
  currency           char(3)     not null default 'NGN',
  provider           text        not null default 'paystack'
                     check (provider in ('paystack','flutterwave','moniepoint','manual','ussd')),
  provider_ref       text        unique,
  method             text        check (method in ('card','bank_transfer','ussd','school_account','wallet')),
  status             text        not null default 'pending'
                     check (status in ('pending','success','failed','refunded')),
  paid_by_parent     boolean     not null default false,
  created_at         timestamptz not null default now(),
  paid_at            timestamptz
);

create index if not exists payments_club_idx   on public.payments(club_id, created_at desc);
create index if not exists payments_status_idx on public.payments(status);

-- ------------------------------------------------------------ RLS helpers
create or replace function public.is_club_member(target_club uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.memberships m
    where m.club_id = target_club
      and m.user_id = auth.uid()
      and m.left_at is null
  );
$$;

create or replace function public.is_club_mentor(target_club uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.clubs c
    where c.id = target_club and c.mentor_id = auth.uid()
  );
$$;

create or replace function public.is_guardian_of(target_student uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.profiles p
    where p.id = target_student
      and p.guardian_id = auth.uid()
  );
$$;

-- NDPA 2023 child-safety chat gate: under-18 students require verified guardian approval.
create or replace function public.can_post_in_chat(target_user uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.profiles p
    where p.id = target_user
      and (
        p.role in ('mentor','parent')
        or p.age_band = 'adult'
        or p.guardian_approved = true
      )
  );
$$;

-- ------------------------------------------------------------------- RLS
alter table public.profiles         enable row level security;
alter table public.clubs            enable row level security;
alter table public.memberships      enable row level security;
alter table public.materials        enable row level security;
alter table public.learning_objects enable row level security;
alter table public.messages         enable row level security;
alter table public.mastery          enable row level security;
alter table public.log_entries      enable row level security;
alter table public.escalations      enable row level security;
alter table public.payments         enable row level security;

-- profiles: own, child under guardianship, open-club mentor, opt-in public, or fellow club member.
drop policy if exists profiles_select on public.profiles;
create policy profiles_select on public.profiles for select using (
  id = auth.uid()
  or guardian_id = auth.uid()
  or share_profile = true
  or exists (
    select 1 from public.clubs c
    where c.mentor_id = profiles.id and c.status = 'open'
  )
  or exists (
    select 1 from public.memberships m1
    join public.memberships m2 on m1.club_id = m2.club_id
    where m1.user_id = auth.uid() and m2.user_id = profiles.id
      and m1.left_at is null and m2.left_at is null
  )
);

drop policy if exists profiles_update on public.profiles;
create policy profiles_update on public.profiles for update
  using (id = auth.uid())
  with check (id = auth.uid());

-- clubs: open clubs are discoverable; draft/paused visible to mentor and members.
drop policy if exists clubs_select on public.clubs;
create policy clubs_select on public.clubs for select using (
  status = 'open' or mentor_id = auth.uid() or public.is_club_member(id)
);

drop policy if exists clubs_insert on public.clubs;
create policy clubs_insert on public.clubs for insert
  with check (
    mentor_id = auth.uid()
    and exists (
      select 1 from public.profiles p
      where p.id = auth.uid() and p.role = 'mentor'
    )
  );

drop policy if exists clubs_update on public.clubs;
create policy clubs_update on public.clubs for update
  using (mentor_id = auth.uid())
  with check (mentor_id = auth.uid());

-- memberships: see own, child's, fellow members, or as club mentor.
drop policy if exists memberships_select on public.memberships;
create policy memberships_select on public.memberships for select using (
  user_id = auth.uid()
  or public.is_guardian_of(user_id)
  or public.is_club_member(club_id)
  or public.is_club_mentor(club_id)
);

-- Self-join allowed ONLY for free open clubs with role = 'member'.
-- Paid club memberships are provisioned by webhook-payment (service_role).
drop policy if exists memberships_insert on public.memberships;
create policy memberships_insert on public.memberships for insert with check (
  public.is_club_mentor(club_id)
  or (
    user_id = auth.uid()
    and role = 'member'
    and payment_state = 'not_required'
    and exists (
      select 1 from public.clubs c
      where c.id = club_id
        and c.status = 'open'
        and c.is_paid = false
    )
  )
);

drop policy if exists memberships_update on public.memberships;
create policy memberships_update on public.memberships for update
  using (user_id = auth.uid() or public.is_club_mentor(club_id))
  with check (user_id = auth.uid() or public.is_club_mentor(club_id));

-- materials: members and mentor read; club mentor writes.
drop policy if exists materials_select on public.materials;
create policy materials_select on public.materials for select
  using (public.is_club_member(club_id) or public.is_club_mentor(club_id));

drop policy if exists materials_insert on public.materials;
create policy materials_insert on public.materials for insert
  with check (uploaded_by = auth.uid() and public.is_club_mentor(club_id));

drop policy if exists materials_update on public.materials;
create policy materials_update on public.materials for update
  using (uploaded_by = auth.uid() and public.is_club_mentor(club_id))
  with check (uploaded_by = auth.uid() and public.is_club_mentor(club_id));

-- learning objects: members read published; mentor writes.
drop policy if exists learning_objects_select on public.learning_objects;
create policy learning_objects_select on public.learning_objects for select using (
  (status = 'published' and public.is_club_member(club_id))
  or public.is_club_mentor(club_id)
);

drop policy if exists learning_objects_write on public.learning_objects;
create policy learning_objects_write on public.learning_objects for all
  using (public.is_club_mentor(club_id))
  with check (public.is_club_mentor(club_id));

-- messages: club members & mentor read; client inserts must match auth.uid(),
-- set is_ai = false, and satisfy NDPA guardian consent for under-18 learners.
drop policy if exists messages_select on public.messages;
create policy messages_select on public.messages for select using (
  public.is_club_member(club_id) or public.is_club_mentor(club_id)
);

drop policy if exists messages_insert on public.messages;
create policy messages_insert on public.messages for insert with check (
  sender_id = auth.uid()
  and is_ai = false
  and (
    public.is_club_mentor(club_id)
    or (
      public.is_club_member(club_id)
      and public.can_post_in_chat(auth.uid())
    )
  )
);

-- mastery: read-only for clients (student, guardian, club mentor).
-- Computed and written exclusively server-side by assess-submit (service_role).
drop policy if exists mastery_select on public.mastery;
create policy mastery_select on public.mastery for select using (
  student_id = auth.uid()
  or public.is_guardian_of(student_id)
  or public.is_club_mentor(club_id)
);

drop policy if exists mastery_write on public.mastery;

-- logbook: own, child under guardianship, club mentor, or public portfolio entry.
drop policy if exists log_entries_select on public.log_entries;
create policy log_entries_select on public.log_entries for select using (
  student_id = auth.uid()
  or public.is_guardian_of(student_id)
  or is_public = true
  or public.is_club_mentor(club_id)
);

drop policy if exists log_entries_insert on public.log_entries;
create policy log_entries_insert on public.log_entries for insert with check (
  student_id = auth.uid()
  and verified_by is null
  and verified_at is null
  and points = 0
);

drop policy if exists log_entries_update on public.log_entries;
create policy log_entries_update on public.log_entries for update
  using (student_id = auth.uid() or public.is_club_mentor(club_id))
  with check (student_id = auth.uid() or public.is_club_mentor(club_id));

-- escalations: student, guardian, or club mentor.
drop policy if exists escalations_select on public.escalations;
create policy escalations_select on public.escalations for select using (
  student_id = auth.uid()
  or public.is_guardian_of(student_id)
  or public.is_club_mentor(club_id)
);

drop policy if exists escalations_update on public.escalations;
create policy escalations_update on public.escalations for update
  using (public.is_club_mentor(club_id))
  with check (public.is_club_mentor(club_id));

-- payments: read-only for payer and club mentor; writes only via webhook-payment (service_role).
drop policy if exists payments_select on public.payments;
create policy payments_select on public.payments for select using (
  payer_id = auth.uid() or public.is_club_mentor(club_id)
);

drop policy if exists payments_insert on public.payments;

-- -------------------------------------------------------- realtime enable
do $$
begin
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'messages'
  ) then
    alter publication supabase_realtime add table public.messages;
  end if;
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'learning_objects'
  ) then
    alter publication supabase_realtime add table public.learning_objects;
  end if;
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'escalations'
  ) then
    alter publication supabase_realtime add table public.escalations;
  end if;
end $$;

-- --------------------------------------------------------- views (RLS-safe)
create or replace view public.mentor_earnings
with (security_invoker = true) as
  select c.mentor_id,
         p.club_id,
         sum(p.amount_naira) - sum(p.platform_fee) as net_naira,
         count(*)                        as payments_count,
         max(p.paid_at)                  as last_paid_at
  from public.payments p
  join public.clubs c on c.id = p.club_id
  where p.status = 'success'
  group by c.mentor_id, p.club_id;

create or replace view public.club_cards
with (security_invoker = true) as
  select c.id,
         c.mentor_id,
         c.title,
         c.focus,
         c.category,
         c.level,
         c.tone,
         c.weeks,
         c.weekly_minutes,
         c.is_paid,
         c.price_naira,
         c.requirements,
         c.tags,
         c.cover_url,
         c.max_members,
         (select count(*) from public.memberships m
           where m.club_id = c.id and m.left_at is null) as member_count,
         p.display_name as mentor_name,
         p.headline     as mentor_headline,
         p.avatar_url   as mentor_avatar,
         p.mentor_verified
  from public.clubs c
  join public.profiles p on p.id = c.mentor_id
  where c.status = 'open';

create or replace function public.search_clubs(query text)
returns setof public.club_cards
language sql
stable
as $$
  select * from public.club_cards
  where query = ''
     or title       ilike '%' || query || '%'
     or focus       ilike '%' || query || '%'
     or category    ilike '%' || query || '%'
     or mentor_name ilike '%' || query || '%'
     or exists (select 1 from unnest(tags) t where t ilike '%' || query || '%')
  order by member_count desc;
$$;
