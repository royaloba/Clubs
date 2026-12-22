-- Clubes portal migration (mirrors supabase/migrations/0003_portals_reviews_moderation.sql).
-- Run after supabase/schema.sql and supabase/school_schema.sql, or run `supabase db push`.

alter table public.profiles
  drop constraint if exists profiles_role_check;
alter table public.profiles
  add constraint profiles_role_check
  check (role in ('student','mentor','parent'));

alter table public.memberships
  drop constraint if exists memberships_role_check;
alter table public.memberships
  add constraint memberships_role_check
  check (role in ('mentor','member','parent'));

update public.profiles set role = 'student' where role = 'partner';
update public.memberships set role = 'member' where role = 'partner';

create table if not exists public.mentor_reviews (
  id             uuid primary key default gen_random_uuid(),
  club_id        uuid not null references public.clubs(id) on delete cascade,
  mentor_id      uuid not null references public.profiles(id) on delete cascade,
  reviewer_id    uuid not null references public.profiles(id) on delete cascade,
  stars          int  not null check (stars between 1 and 5),
  comment        text not null default '',
  reporter_role  text not null default 'student'
                   check (reporter_role in ('student','mentor','parent')),
  created_at     timestamptz not null default now(),
  unique (club_id, reviewer_id)
);

create index if not exists mentor_reviews_club_idx   on public.mentor_reviews(club_id);
create index if not exists mentor_reviews_mentor_idx on public.mentor_reviews(mentor_id);

create table if not exists public.mentor_reports (
  id               uuid primary key default gen_random_uuid(),
  club_id          uuid not null references public.clubs(id) on delete cascade,
  mentor_id        uuid not null references public.profiles(id) on delete cascade,
  reporter_id      uuid not null references public.profiles(id) on delete cascade,
  categories       text[] not null default '{}',
  comment          text not null default '',
  reporter_role    text not null default 'student'
                     check (reporter_role in ('student','mentor','parent')),
  status           text not null default 'open'
                     check (status in ('open','reviewing','resolved','dismissed')),
  resolution_note  text,
  reviewed_by      uuid references public.profiles(id) on delete set null,
  reviewed_at      timestamptz,
  created_at       timestamptz not null default now()
);

create index if not exists mentor_reports_status_idx on public.mentor_reports(status, created_at desc);

create table if not exists public.company_tracks (
  id              uuid primary key default gen_random_uuid(),
  company_name    text not null,
  title           text not null,
  summary         text not null default '',
  skills          text[] not null default '{}',
  club_id         uuid references public.clubs(id) on delete set null,
  duration_weeks  int  not null default 8 check (duration_weeks >= 1),
  openings        int  not null default 0 check (openings >= 0),
  sponsored       boolean not null default true,
  remote          boolean not null default true,
  min_age         int  not null default 16 check (min_age >= 16),
  created_at      timestamptz not null default now()
);

create table if not exists public.club_level_progress (
  club_id        uuid not null references public.clubs(id) on delete cascade,
  learner_id     uuid not null references public.profiles(id) on delete cascade,
  level          int  not null default 1 check (level >= 1),
  points         int  not null default 0 check (points >= 0),
  modules_done   int  not null default 0 check (modules_done >= 0),
  modules_total  int  not null default 0 check (modules_total >= 0),
  updated_at     timestamptz not null default now(),
  primary key (club_id, learner_id)
);

create or replace view public.talent_leaderboard
with (security_invoker = true) as
select
  le.student_id                                          as learner_id,
  le.club_id                                             as club_id,
  c.title                                                as club_title,
  count(distinct le.id) filter (where le.verified_at is not null) as verified_work,
  coalesce(sum(distinct le.points), 0)                   as points,
  coalesce(round(avg(s.teacher_score)::numeric, 2), 0)   as confirmed_score
from public.log_entries le
join public.clubs c on c.id = le.club_id
left join public.assignments a on a.club_id = le.club_id
left join public.submissions s
       on s.assignment_id = a.id
      and s.student_id = le.student_id
      and s.status in ('marked','returned')
      and s.teacher_score is not null
where le.verified_at is not null
group by le.student_id, le.club_id, c.title;

alter table public.mentor_reviews      enable row level security;
alter table public.mentor_reports      enable row level security;
alter table public.company_tracks      enable row level security;
alter table public.club_level_progress enable row level security;

drop policy if exists mentor_reviews_read on public.mentor_reviews;
create policy mentor_reviews_read on public.mentor_reviews
  for select to authenticated using (true);

drop policy if exists mentor_reviews_write on public.mentor_reviews;
create policy mentor_reviews_write on public.mentor_reviews
  for insert to authenticated with check (auth.uid() = reviewer_id);

drop policy if exists mentor_reviews_update on public.mentor_reviews;
create policy mentor_reviews_update on public.mentor_reviews
  for update to authenticated
  using (auth.uid() = reviewer_id)
  with check (auth.uid() = reviewer_id);

drop policy if exists mentor_reports_read on public.mentor_reports;
create policy mentor_reports_read on public.mentor_reports
  for select to authenticated using (
    auth.uid() = reporter_id
    or (
      mentor_id <> auth.uid()
      and exists (
        select 1 from public.school_staff ss
        where ss.user_id = mentor_reports.mentor_id
          and public.is_school_admin(ss.school_id)
      )
    )
  );

drop policy if exists mentor_reports_write on public.mentor_reports;
create policy mentor_reports_write on public.mentor_reports
  for insert to authenticated with check (auth.uid() = reporter_id);

drop policy if exists mentor_reports_moderate on public.mentor_reports;
create policy mentor_reports_moderate on public.mentor_reports
  for update to authenticated
  using (
    mentor_id <> auth.uid()
    and exists (
      select 1 from public.school_staff ss
      where ss.user_id = mentor_reports.mentor_id
        and public.is_school_admin(ss.school_id)
    )
  )
  with check (
    mentor_id <> auth.uid()
    and exists (
      select 1 from public.school_staff ss
      where ss.user_id = mentor_reports.mentor_id
        and public.is_school_admin(ss.school_id)
    )
  );

drop policy if exists company_tracks_read on public.company_tracks;
create policy company_tracks_read on public.company_tracks
  for select to authenticated using (true);

drop policy if exists club_level_progress_read on public.club_level_progress;
create policy club_level_progress_read on public.club_level_progress
  for select to authenticated using (
    auth.uid() = learner_id
    or public.is_guardian_of(learner_id)
    or public.is_club_mentor(club_id)
  );
