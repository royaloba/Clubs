-- ===========================================================================
-- 0005 — NDPA 2023 Guardian Consents (72h single-use OTP), Append-Only Audit
--        Log, and AI Cost & Guardrail Telemetry (`ai_events`).
-- ===========================================================================

-- ---------------------------------------------------------- guardian consents
create table if not exists public.guardian_consents (
  id                uuid primary key default gen_random_uuid(),
  child_id          uuid not null references public.profiles(id) on delete cascade,
  guardian_id       uuid references public.profiles(id) on delete set null,
  guardian_phone    text not null,
  guardian_email    text,
  otp_hash          text not null,
  policy_version    text not null default '2026-11',
  status            text not null default 'pending'
                      check (status in ('pending','approved','revoked','expired')),
  expires_at        timestamptz not null default (now() + interval '72 hours'),
  approved_at       timestamptz,
  revoked_at        timestamptz,
  created_at        timestamptz not null default now()
);

create index if not exists guardian_consents_child_idx
  on public.guardian_consents(child_id, status, created_at desc);

-- ------------------------------------------------------------------ audit log
-- Append-only compliance & accountability ledger (exports, consent flips,
-- mark confirmations, payment webhooks). Clients can never UPDATE or DELETE.
create table if not exists public.audit_log (
  id           uuid primary key default gen_random_uuid(),
  actor_id     uuid references public.profiles(id) on delete set null,
  action       text not null,
  target_type  text not null,
  target_id    text not null,
  metadata     jsonb not null default '{}'::jsonb,
  created_at   timestamptz not null default now()
);

create index if not exists audit_log_actor_idx  on public.audit_log(actor_id, created_at desc);
create index if not exists audit_log_target_idx on public.audit_log(target_type, target_id, created_at desc);

-- Enforce strict append-only immutability on public.audit_log.
create or replace function public.block_audit_log_mutation()
returns trigger
language plpgsql
as $$
begin
  raise exception 'public.audit_log is append-only; rows may never be updated or deleted';
end;
$$;

drop trigger if exists trg_audit_log_immutable on public.audit_log;
create trigger trg_audit_log_immutable
  before update or delete on public.audit_log
  for each row execute function public.block_audit_log_mutation();

-- ------------------------------------------------------------------ ai events
-- Per-turn AI cost & guardrail telemetry (monitors <= ₦3-18/student/term).
create table if not exists public.ai_events (
  id              uuid primary key default gen_random_uuid(),
  user_id         uuid references public.profiles(id) on delete set null,
  club_id         uuid references public.clubs(id) on delete set null,
  school_id       uuid references public.schools(id) on delete set null,
  job             text not null check (job in ('chat','ingest','ocr','grade','illustrate','classify','validate')),
  model_id        text not null,
  input_tokens    int  not null default 0 check (input_tokens >= 0),
  output_tokens   int  not null default 0 check (output_tokens >= 0),
  cost_naira      numeric(10,4) not null default 0 check (cost_naira >= 0),
  guardrail_retry int  not null default 0 check (guardrail_retry >= 0),
  fell_back       boolean not null default false,
  latency_ms      int  not null default 0 check (latency_ms >= 0),
  created_at      timestamptz not null default now()
);

create index if not exists ai_events_club_idx   on public.ai_events(club_id, created_at desc);
create index if not exists ai_events_school_idx on public.ai_events(school_id, created_at desc);
create index if not exists ai_events_job_idx    on public.ai_events(job, created_at desc);

-- ------------------------------------------------------------------------ RLS
alter table public.guardian_consents enable row level security;
alter table public.audit_log         enable row level security;
alter table public.ai_events         enable row level security;

-- guardian_consents: child & guardian can view consent status (never otp_hash
-- via client if scoped cleanly; writes exclusively via guardian-consent service_role).
drop policy if exists guardian_consents_select on public.guardian_consents;
create policy guardian_consents_select on public.guardian_consents
  for select to authenticated using (
    child_id = auth.uid()
    or guardian_id = auth.uid()
    or public.is_guardian_of(child_id)
  );

-- audit_log: actors can insert their own client-side events (e.g. PDF export)
-- and read their own entries. No update or delete policy exists.
drop policy if exists audit_log_select on public.audit_log;
create policy audit_log_select on public.audit_log
  for select to authenticated using (actor_id = auth.uid());

drop policy if exists audit_log_insert on public.audit_log;
create policy audit_log_insert on public.audit_log
  for insert to authenticated with check (actor_id = auth.uid());

-- ai_events: server-written (service_role) only; school admins can read their school's cost telemetry.
drop policy if exists ai_events_select on public.ai_events;
create policy ai_events_select on public.ai_events
  for select to authenticated using (
    school_id is not null and public.is_school_admin(school_id)
  );
