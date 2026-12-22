-- ===========================================================================
-- 0002 — Schools, NERDC 2025 curriculum, assignments, submissions (photo
--        marking), ai_uses, incidents, hardened RLS & security_invoker views.
--
-- Hard rules enforced:
--  * Schools are billed PER CLASS PER YEAR (never a per-student fee levy).
--  * TermCalendar & CA weight are per-school settings (WAEC 0.30, NECO null).
--  * is_school_staff() strictly excludes role = 'student'.
--  * is_school_admin() is SECURITY DEFINER to prevent school_staff RLS recursion.
--  * Only teacher_score is the mark of record; parents NEVER see unconfirmed AI drafts.
-- ===========================================================================

-- ---------------------------------------------------------------- schools
create table if not exists public.schools (
  id                    uuid primary key default gen_random_uuid(),
  name                  text        not null,
  short_name            text,
  school_type           text        not null default 'private'
                          check (school_type in ('public','private','government','mission','nursery','college')),
  state                 text,
  lga                   text,
  address               text,
  phone                 text,
  email                 text,
  logo_url              text,
  -- Per-class-per-year institutional billing (Starter ₦25k / School ₦60k / Network ₦45k).
  plan                  text        not null default 'trial'
                          check (plan in ('trial','starter','school','network','custom')),
  class_count           int         not null default 1 check (class_count >= 1),
  price_per_class_naira int         not null default 25000 check (price_per_class_naira >= 0),
  max_students          int         not null default 0 check (max_students >= 0),
  -- Per-school NERDC term calendar & exam board settings (never hardcoded nationally).
  exam_board            text        not null default 'waec'
                          check (exam_board in ('waec','neco','internal')),
  ca_weight             numeric(4,3)
                          check (ca_weight is null or (ca_weight >= 0 and ca_weight <= 1)),
  term_calendar         jsonb       not null default '{"term":1,"teaching_weeks":12}'::jsonb,
  term                  text        not null default 'First Term',
  academic_year         text        not null default '2026/2027',
  class_join_code       text        unique,
  onboarded_at          timestamptz not null default now(),
  status                text        not null default 'active'
                          check (status in ('trial','active','paused','churned'))
);

-- ------------------------------------------------------------------ staff
create table if not exists public.school_staff (
  id            uuid primary key default gen_random_uuid(),
  school_id     uuid        not null references public.schools(id) on delete cascade,
  user_id       uuid        not null references public.profiles(id) on delete cascade,
  role          text        not null default 'teacher'
                  check (role in ('head','admin','teacher','bursar','student')),
  subjects      text[]      not null default '{}',
  classes       text[]      not null default '{}',
  joined_at     timestamptz not null default now(),
  unique (school_id, user_id)
);

create index if not exists school_staff_school_idx on public.school_staff(school_id);
create index if not exists school_staff_user_idx   on public.school_staff(user_id);

-- --------------------------------------------------------- curriculum map
-- NERDC 2025 verbatim codes: ENG, MTH, CHS, DGT, PHY, CHM, BIO, FMT, PED,
-- HED, FNT, TDR, NHS, ISS, NLG, ARB, VAR, HMG, CTC, and the 6 TRD-* trades
-- (TRD-SPV, TRD-FDG, TRD-LSF, TRD-BTY, TRD-CHR, TRD-HCP). No generic TRD.
create table if not exists public.curriculum_topics (
  id               uuid primary key default gen_random_uuid(),
  subject_code     text        not null,
  subject_name     text        not null,
  field            text        not null
                     check (field in ('core','science','humanities','business','trade')),
  class_level      text        not null,
  term             int         not null check (term between 1 and 3),
  -- Per-school term calendars vary; do not hardcode a 13-week ceiling.
  week             int         not null check (week between 1 and 20),
  code             text        not null unique,
  title            text        not null,
  detail           text,
  is_teaching_week boolean     not null default true,
  created_at       timestamptz not null default now()
);

create index if not exists curriculum_topics_lookup
  on public.curriculum_topics(subject_code, class_level, term, week);

-- Per-school scheme of work.
create table if not exists public.scheme_of_work (
  id           uuid primary key default gen_random_uuid(),
  school_id    uuid        not null references public.schools(id) on delete cascade,
  subject_code text        not null,
  class_level  text        not null,
  term         int         not null check (term between 1 and 3),
  topic_code   text        not null references public.curriculum_topics(code) on delete cascade,
  planned      boolean     not null default true,
  covered      boolean     not null default false,
  covered_at   timestamptz,
  unique (school_id, subject_code, class_level, term, topic_code)
);

create index if not exists scheme_of_work_school_idx
  on public.scheme_of_work(school_id, class_level, term);

-- --------------------------------------------------------- assignments
create table if not exists public.assignments (
  id            uuid primary key default gen_random_uuid(),
  club_id       uuid        references public.clubs(id) on delete cascade,
  school_id     uuid        references public.schools(id) on delete cascade,
  created_by    uuid        not null references public.profiles(id) on delete cascade,
  title         text        not null,
  subject_code  text        not null,
  topic_code    text        references public.curriculum_topics(code) on delete set null,
  instructions  text,
  rubric        jsonb       not null default '[]'::jsonb,
  max_score     int         not null default 0 check (max_score >= 0),
  due_at        timestamptz,
  status        text        not null default 'published'
                  check (status in ('draft','published','closed')),
  created_at    timestamptz not null default now()
);

create index if not exists assignments_club_idx   on public.assignments(club_id, created_at desc);
create index if not exists assignments_school_idx on public.assignments(school_id, created_at desc);

-- --------------------------------------------------------- submissions
create table if not exists public.submissions (
  id               uuid primary key default gen_random_uuid(),
  assignment_id    uuid        not null references public.assignments(id) on delete cascade,
  student_id       uuid        not null references public.profiles(id) on delete cascade,
  photo_path       text,
  transcript       text,
  ocr_confidence   numeric(4,3) not null default 0 check (ocr_confidence between 0 and 1),
  -- AI draft columns (NEVER the mark of record).
  ai_score         int,
  ai_feedback      text,
  ai_rubric_state  jsonb       not null default '{}'::jsonb,
  -- Teacher mark of record (ALWAYS set by a human teacher).
  teacher_score    int,
  teacher_feedback text,
  marked_by        uuid        references public.profiles(id) on delete set null,
  marked_at        timestamptz,
  status           text        not null default 'submitted'
                     check (status in ('draft','submitted','reading','marked','returned')),
  created_at       timestamptz not null default now(),
  unique (assignment_id, student_id)
);

create index if not exists submissions_student_idx    on public.submissions(student_id, created_at desc);
create index if not exists submissions_assignment_idx on public.submissions(assignment_id);
create index if not exists submissions_unmarked_idx   on public.submissions(status) where teacher_score is null;

-- ------------------------------------------------- student help requests
create table if not exists public.ai_uses (
  id             uuid primary key default gen_random_uuid(),
  student_id     uuid        not null references public.profiles(id) on delete cascade,
  club_id        uuid        references public.clubs(id) on delete cascade,
  assist_level   text        not null
                   check (assist_level in ('guide','explain','answer','assessment')),
  mode           text        check (mode in ('tutor','imagine','assess')),
  topic_code     text,
  question_hash  text,
  took_answer    boolean     not null default false,
  asked_for_help boolean     not null default false,
  created_at     timestamptz not null default now()
);

create index if not exists ai_uses_student_idx on public.ai_uses(student_id, created_at desc);
create index if not exists ai_uses_help_idx    on public.ai_uses(club_id, asked_for_help, created_at desc);

-- ----------------------------------------------------- teacher incidents
create table if not exists public.incidents (
  id            uuid primary key default gen_random_uuid(),
  school_id     uuid        not null references public.schools(id) on delete cascade,
  class_level   text,
  student_id    uuid        references public.profiles(id) on delete set null,
  reported_by   uuid        not null references public.profiles(id) on delete cascade,
  category      text        not null
                  check (category in ('behaviour','attendance','academic','conduct','health','other')),
  severity      text        not null default 'minor'
                  check (severity in ('minor','moderate','serious')),
  summary       text        not null,
  detail        text,
  ai_summary    text,
  status        text        not null default 'open'
                  check (status in ('open','confirmed','closed')),
  occurred_on   date        not null default current_date,
  created_at    timestamptz not null default now()
);

create index if not exists incidents_school_idx on public.incidents(school_id, occurred_on desc);

-- ------------------------------------------------------- helper functions
-- Strictly excludes role = 'student' so students can NEVER access staff privileges.
create or replace function public.is_school_staff(target_school uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.school_staff s
    where s.school_id = target_school
      and s.user_id = auth.uid()
      and s.role in ('head','admin','teacher','bursar')
  );
$$;

-- Non-recursive SECURITY DEFINER admin helper for school_staff & schools RLS.
create or replace function public.is_school_admin(target_school uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.school_staff s
    where s.school_id = target_school
      and s.user_id = auth.uid()
      and s.role in ('head','admin')
  );
$$;

create or replace function public.is_school_student(target_school uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.school_staff s
    where s.school_id = target_school
      and s.user_id = auth.uid()
      and s.role = 'student'
  );
$$;

-- ------------------------------------------------------------------- RLS
alter table public.schools           enable row level security;
alter table public.school_staff      enable row level security;
alter table public.curriculum_topics enable row level security;
alter table public.scheme_of_work    enable row level security;
alter table public.assignments       enable row level security;
alter table public.submissions       enable row level security;
alter table public.ai_uses           enable row level security;
alter table public.incidents         enable row level security;

-- National NERDC curriculum is public read.
drop policy if exists curriculum_topics_select on public.curriculum_topics;
create policy curriculum_topics_select on public.curriculum_topics for select using (true);

-- Schools: visible to own staff and students; editable only by head/admin.
drop policy if exists schools_select on public.schools;
create policy schools_select on public.schools for select using (
  public.is_school_staff(id) or public.is_school_student(id)
);

drop policy if exists schools_update on public.schools;
create policy schools_update on public.schools for update
  using (public.is_school_admin(id))
  with check (public.is_school_admin(id));

-- Staff roster: staff can read; head/admin write (non-recursive!).
drop policy if exists school_staff_select on public.school_staff;
create policy school_staff_select on public.school_staff for select using (
  user_id = auth.uid() or public.is_school_staff(school_id)
);

drop policy if exists school_staff_write on public.school_staff;
create policy school_staff_write on public.school_staff for all
  using (public.is_school_admin(school_id))
  with check (public.is_school_admin(school_id));

-- Scheme of work: school staff only (role != 'student').
drop policy if exists scheme_of_work_select on public.scheme_of_work;
create policy scheme_of_work_select on public.scheme_of_work for select
  using (public.is_school_staff(school_id));

drop policy if exists scheme_of_work_write on public.scheme_of_work;
create policy scheme_of_work_write on public.scheme_of_work for all
  using (public.is_school_staff(school_id))
  with check (public.is_school_staff(school_id));

-- Assignments: visible to club members/mentors and school staff/students.
drop policy if exists assignments_select on public.assignments;
create policy assignments_select on public.assignments for select using (
  created_by = auth.uid()
  or (club_id is not null and (public.is_club_member(club_id) or public.is_club_mentor(club_id)))
  or (school_id is not null and (public.is_school_staff(school_id) or public.is_school_student(school_id)))
);

drop policy if exists assignments_write on public.assignments;
create policy assignments_write on public.assignments for all
  using (
    created_by = auth.uid()
    or (club_id is not null and public.is_club_mentor(club_id))
    or (school_id is not null and public.is_school_staff(school_id))
  )
  with check (
    created_by = auth.uid()
    or (club_id is not null and public.is_club_mentor(club_id))
    or (school_id is not null and public.is_school_staff(school_id))
  );

-- Submissions: student sees own; guardian sees ONLY confirmed teacher marks;
-- teacher/mentor sees the class.
drop policy if exists submissions_select on public.submissions;
create policy submissions_select on public.submissions for select using (
  student_id = auth.uid()
  or (public.is_guardian_of(student_id) and teacher_score is not null)
  or exists (
    select 1 from public.assignments a
    where a.id = submissions.assignment_id
      and (a.created_by = auth.uid()
           or (a.club_id is not null and public.is_club_mentor(a.club_id))
           or (a.school_id is not null and public.is_school_staff(a.school_id)))
  )
);

-- Students may only submit unmarked work; they can never write teacher_score.
drop policy if exists submissions_insert on public.submissions;
create policy submissions_insert on public.submissions for insert with check (
  student_id = auth.uid()
  and teacher_score is null
  and marked_by is null
  and marked_at is null
);

-- Only the teacher/mentor/school staff can confirm marks.
drop policy if exists submissions_update on public.submissions;
create policy submissions_update on public.submissions for update using (
  exists (
    select 1 from public.assignments a
    where a.id = submissions.assignment_id
      and (a.created_by = auth.uid()
           or (a.club_id is not null and public.is_club_mentor(a.club_id))
           or (a.school_id is not null and public.is_school_staff(a.school_id)))
  )
) with check (
  exists (
    select 1 from public.assignments a
    where a.id = submissions.assignment_id
      and (a.created_by = auth.uid()
           or (a.club_id is not null and public.is_club_mentor(a.club_id))
           or (a.school_id is not null and public.is_school_staff(a.school_id)))
  )
);

-- AI use log: student, guardian, and club mentor read; student inserts own.
drop policy if exists ai_uses_select on public.ai_uses;
create policy ai_uses_select on public.ai_uses for select using (
  student_id = auth.uid()
  or public.is_guardian_of(student_id)
  or (club_id is not null and public.is_club_mentor(club_id))
);

drop policy if exists ai_uses_insert on public.ai_uses;
create policy ai_uses_insert on public.ai_uses for insert
  with check (student_id = auth.uid());

-- Incidents: school staff, involved student, or student's guardian.
drop policy if exists incidents_select on public.incidents;
create policy incidents_select on public.incidents for select using (
  public.is_school_staff(school_id)
  or student_id = auth.uid()
  or (student_id is not null and public.is_guardian_of(student_id))
);

drop policy if exists incidents_insert on public.incidents;
create policy incidents_insert on public.incidents for insert
  with check (reported_by = auth.uid() and public.is_school_staff(school_id));

drop policy if exists incidents_update on public.incidents;
create policy incidents_update on public.incidents for update
  using (public.is_school_staff(school_id))
  with check (public.is_school_staff(school_id));

-- --------------------------------------------------------- realtime enable
do $$
begin
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'submissions'
  ) then
    alter publication supabase_realtime add table public.submissions;
  end if;
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'ai_uses'
  ) then
    alter publication supabase_realtime add table public.ai_uses;
  end if;
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'incidents'
  ) then
    alter publication supabase_realtime add table public.incidents;
  end if;
end $$;

-- ------------------------------------------------------- reporting views
create or replace view public.school_coverage
with (security_invoker = true) as
  select s.school_id,
         s.class_level,
         s.subject_code,
         count(*)                           as planned_topics,
         count(*) filter (where s.covered)  as covered_topics,
         round(
           (count(*) filter (where s.covered))::numeric
           / nullif(count(*), 0), 3)        as coverage_ratio
  from public.scheme_of_work s
  where s.planned
  group by s.school_id, s.class_level, s.subject_code;

create or replace view public.marking_queue
with (security_invoker = true) as
  select sub.id            as submission_id,
         sub.assignment_id,
         sub.student_id,
         sub.created_at,
         sub.ocr_confidence,
         a.club_id,
         a.school_id,
         a.title,
         a.subject_code,
         a.max_score,
         p.display_name    as student_name
  from public.submissions sub
  join public.assignments a on a.id = sub.assignment_id
  join public.profiles p    on p.id = sub.student_id
  where sub.teacher_score is null
    and sub.status in ('submitted','reading');

create or replace view public.students_needing_help
with (security_invoker = true) as
  select u.club_id,
         u.student_id,
         p.display_name,
         count(*)               as times_asked,
         max(u.created_at)      as last_asked,
         bool_or(u.took_answer) as asked_for_answer
  from public.ai_uses u
  join public.profiles p on p.id = u.student_id
  where u.asked_for_help
  group by u.club_id, u.student_id, p.display_name
  having count(*) >= 2;

-- Fixed: counts m.id (PK of public.submissions), never non-existent m.submission_id.
create or replace function public.school_term_summary(target_school uuid)
returns table (
  class_level text,
  subject_code text,
  planned integer,
  covered integer,
  coverage numeric,
  students integer,
  average_score numeric,
  submissions integer,
  marked integer
)
language sql
stable
as $$
  select c.class_level,
         c.subject_code,
         max(c.planned_topics)::integer,
         max(c.covered_topics)::integer,
         max(c.coverage_ratio),
         count(distinct m.student_id)::integer,
         round(avg(m.teacher_score)::numeric, 2),
         count(m.id)::integer,
         count(m.id) filter (where m.teacher_score is not null)::integer
  from public.school_coverage c
  left join public.assignments a
    on a.school_id = c.school_id and a.subject_code = c.subject_code
  left join public.submissions m
    on m.assignment_id = a.id
  where c.school_id = target_school
  group by c.class_level, c.subject_code;
$$;
