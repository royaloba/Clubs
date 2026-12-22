-- ===========================================================================
-- 0004 — Community topic requests, notifications, ethical gamification
--        (daily quests + weekly streak w/ mercy passes), Kids school tracks,
--        and server-generated club/lesson illustrations.
-- ===========================================================================

-- ---------------------------------------------------------- learning requests
create table if not exists public.learning_requests (
  id            uuid primary key default gen_random_uuid(),
  requester_id  uuid not null references public.profiles(id) on delete cascade,
  title         text not null,
  track         text not null default 'General',
  details       text not null default '',
  votes_count   int  not null default 1 check (votes_count >= 0),
  status        text not null default 'open'
                  check (status in ('open','accepted','fulfilled','closed')),
  fulfilled_club_id uuid references public.clubs(id) on delete set null,
  created_at    timestamptz not null default now()
);

create index if not exists learning_requests_status_idx
  on public.learning_requests(status, votes_count desc, created_at desc);

create table if not exists public.request_votes (
  request_id  uuid not null references public.learning_requests(id) on delete cascade,
  voter_id    uuid not null references public.profiles(id) on delete cascade,
  created_at  timestamptz not null default now(),
  primary key (request_id, voter_id)
);

-- Keep learning_requests.votes_count accurate on vote insert/delete.
create or replace function public.sync_request_vote_count()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if tg_op = 'INSERT' then
    update public.learning_requests
       set votes_count = votes_count + 1
     where id = new.request_id;
    return new;
  elsif tg_op = 'DELETE' then
    update public.learning_requests
       set votes_count = greatest(votes_count - 1, 0)
     where id = old.request_id;
    return old;
  end if;
  return null;
end;
$$;

drop trigger if exists trg_request_votes_count on public.request_votes;
create trigger trg_request_votes_count
  after insert or delete on public.request_votes
  for each row execute function public.sync_request_vote_count();

-- -------------------------------------------------------------- notifications
create table if not exists public.notifications (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid not null references public.profiles(id) on delete cascade,
  kind        text not null
                check (kind in ('mentor_reply','mark_confirmed','guardian_request','escalation','quest','club_invite','system')),
  title       text not null,
  body        text not null default '',
  data        jsonb not null default '{}'::jsonb,
  read_at     timestamptz,
  created_at  timestamptz not null default now()
);

create index if not exists notifications_user_idx
  on public.notifications(user_id, read_at, created_at desc);

-- --------------------------------------------------------------- daily quests
create table if not exists public.daily_quests (
  id           uuid primary key default gen_random_uuid(),
  user_id      uuid not null references public.profiles(id) on delete cascade,
  quest_date   date not null default current_date,
  kind         text not null check (kind in ('tutor_node','imagine_lab','assess_quiz','streak_step')),
  title        text not null,
  target_count int  not null default 1 check (target_count >= 1),
  progress     int  not null default 0 check (progress >= 0),
  xp_reward    int  not null default 20 check (xp_reward >= 0),
  completed_at timestamptz,
  unique (user_id, quest_date, kind)
);

create index if not exists daily_quests_user_date_idx
  on public.daily_quests(user_id, quest_date desc);

-- --------------------------------------------------------------- streak state
-- Weekly streak + 2 Mercy Passes per term so NEPA/data blackouts never punish learners.
create table if not exists public.streak_state (
  user_id             uuid primary key references public.profiles(id) on delete cascade,
  weekly_streak       int  not null default 0 check (weekly_streak >= 0),
  longest_streak      int  not null default 0 check (longest_streak >= 0),
  mercy_passes_left   int  not null default 2 check (mercy_passes_left between 0 and 4),
  minutes_this_week   int  not null default 0 check (minutes_this_week >= 0),
  last_active_date    date,
  updated_at          timestamptz not null default now()
);

-- ---------------------------------------------------------- kids school tracks
-- Age-appropriate (6-12) tracks tailored per school/institution or global foundation.
create table if not exists public.kids_school_tracks (
  id            uuid primary key default gen_random_uuid(),
  school_id     uuid references public.schools(id) on delete cascade,
  club_id       uuid references public.clubs(id) on delete set null,
  title         text not null,
  summary       text not null default '',
  age_range     text not null default '6-12',
  tone          text not null default 'sun' check (tone in ('blue','pink','sun','mint')),
  cover_url     text,
  tts_default   boolean not null default true,
  sequence      int  not null default 0,
  created_at    timestamptz not null default now()
);

create index if not exists kids_school_tracks_school_idx
  on public.kids_school_tracks(school_id, sequence);

-- --------------------------------------------------------- club illustrations
-- Server-generated WebP covers OR safe code-driven SVG / JSON Canvas diagrams
-- generated once per club/lesson (amortised < ₦1/student/term).
create table if not exists public.club_illustrations (
  id             uuid primary key default gen_random_uuid(),
  club_id        uuid not null references public.clubs(id) on delete cascade,
  material_id    uuid references public.materials(id) on delete cascade,
  kind           text not null check (kind in ('cover','diagram_svg','diagram_canvas')),
  title          text not null default '',
  storage_path   text,
  public_url     text,
  svg_markup     text,
  canvas_spec    jsonb,
  prompt_hash    text,
  created_by     uuid references public.profiles(id) on delete set null,
  created_at     timestamptz not null default now()
);

create index if not exists club_illustrations_club_idx
  on public.club_illustrations(club_id, kind, created_at desc);

-- ------------------------------------------------------------------------ RLS
alter table public.learning_requests  enable row level security;
alter table public.request_votes      enable row level security;
alter table public.notifications      enable row level security;
alter table public.daily_quests       enable row level security;
alter table public.streak_state       enable row level security;
alter table public.kids_school_tracks enable row level security;
alter table public.club_illustrations enable row level security;

-- learning_requests: anyone authenticated can browse and create; mentors can fulfil.
drop policy if exists learning_requests_select on public.learning_requests;
create policy learning_requests_select on public.learning_requests
  for select to authenticated using (true);

drop policy if exists learning_requests_insert on public.learning_requests;
create policy learning_requests_insert on public.learning_requests
  for insert to authenticated with check (requester_id = auth.uid());

drop policy if exists learning_requests_update on public.learning_requests;
create policy learning_requests_update on public.learning_requests
  for update to authenticated using (
    requester_id = auth.uid()
    or exists (
      select 1 from public.profiles p
      where p.id = auth.uid() and p.role = 'mentor'
    )
  );

-- request_votes: authenticated users vote once per request.
drop policy if exists request_votes_select on public.request_votes;
create policy request_votes_select on public.request_votes
  for select to authenticated using (true);

drop policy if exists request_votes_write on public.request_votes;
create policy request_votes_write on public.request_votes
  for insert to authenticated with check (voter_id = auth.uid());

drop policy if exists request_votes_delete on public.request_votes;
create policy request_votes_delete on public.request_votes
  for delete to authenticated using (voter_id = auth.uid());

-- notifications: strictly own notifications; server/triggers create them.
drop policy if exists notifications_select on public.notifications;
create policy notifications_select on public.notifications
  for select to authenticated using (user_id = auth.uid());

drop policy if exists notifications_update on public.notifications;
create policy notifications_update on public.notifications
  for update to authenticated
  using (user_id = auth.uid())
  with check (user_id = auth.uid());

-- daily_quests: own + guardian read; own insert/update.
drop policy if exists daily_quests_select on public.daily_quests;
create policy daily_quests_select on public.daily_quests
  for select to authenticated using (
    user_id = auth.uid() or public.is_guardian_of(user_id)
  );

drop policy if exists daily_quests_write on public.daily_quests;
create policy daily_quests_write on public.daily_quests
  for all to authenticated
  using (user_id = auth.uid())
  with check (user_id = auth.uid());

-- streak_state: own + guardian read; own upsert.
drop policy if exists streak_state_select on public.streak_state;
create policy streak_state_select on public.streak_state
  for select to authenticated using (
    user_id = auth.uid() or public.is_guardian_of(user_id)
  );

drop policy if exists streak_state_write on public.streak_state;
create policy streak_state_write on public.streak_state
  for all to authenticated
  using (user_id = auth.uid())
  with check (user_id = auth.uid());

-- kids_school_tracks: global (school_id is null) readable by all; school-specific
-- readable by school students/staff and writable by school staff.
drop policy if exists kids_school_tracks_select on public.kids_school_tracks;
create policy kids_school_tracks_select on public.kids_school_tracks
  for select using (
    school_id is null
    or public.is_school_staff(school_id)
    or public.is_school_student(school_id)
  );

drop policy if exists kids_school_tracks_write on public.kids_school_tracks;
create policy kids_school_tracks_write on public.kids_school_tracks
  for all to authenticated
  using (school_id is not null and public.is_school_staff(school_id))
  with check (school_id is not null and public.is_school_staff(school_id));

-- club_illustrations: cover art is readable for open clubs; lesson diagrams for club members/mentors.
drop policy if exists club_illustrations_select on public.club_illustrations;
create policy club_illustrations_select on public.club_illustrations
  for select using (
    (kind = 'cover' and exists (
      select 1 from public.clubs c where c.id = club_id and c.status = 'open'
    ))
    or public.is_club_member(club_id)
    or public.is_club_mentor(club_id)
  );

drop policy if exists club_illustrations_write on public.club_illustrations;
create policy club_illustrations_write on public.club_illustrations
  for all to authenticated
  using (public.is_club_mentor(club_id))
  with check (public.is_club_mentor(club_id));
