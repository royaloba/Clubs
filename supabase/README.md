# Clubes — Supabase Backend Setup (2-Minute Deployment)

Everything in this directory is production-ready: ordered migrations (`0001..0006`), NERDC 2025 curriculum seed data, storage bucket RLS, and 7 Deno Edge Functions.

## 1. Link your Supabase project

Install the [Supabase CLI](https://supabase.com/docs/guides/cli), log in, and link your project ref (found in **Project Settings → General**):

```bash
supabase login
supabase link --project-ref YOUR_PROJECT_REF
```

## 2. Push the database schema, RLS policies & storage buckets

```bash
supabase db push
```

*(Optional — load NERDC 2025 topics, Kids tracks, and Company tracks on a fresh DB via the SQL Editor or `psql` using `supabase/seed.sql`.)*

## 3. Set server-side Edge Function secrets

Zero API keys ever ship in the Flutter APK. Set them exclusively in Supabase Secrets:

```bash
supabase secrets set \
  OPENROUTER_API_KEY=your_openrouter_paid_key \
  GEMINI_API_KEY=your_gemini_paid_key \
  PAYSTACK_SECRET_KEY=sk_live_or_test_xxx \
  GUARDIAN_OTP_SALT=random_32_char_secret
```

*(Optional: set `WHATSAPP_WEBHOOK_URL` for live WhatsApp/SMS guardian OTP delivery.)*

## 4. Deploy all 7 Edge Functions

```bash
supabase functions deploy ai-chat
supabase functions deploy ai-ingest
supabase functions deploy ai-transcribe-grade
supabase functions deploy ai-illustrate
supabase functions deploy assess-submit
supabase functions deploy guardian-consent --no-verify-jwt
supabase functions deploy webhook-payment --no-verify-jwt
```

Configure Paystack to send `charge.success` webhooks to:
`https://YOUR_PROJECT_REF.supabase.co/functions/v1/webhook-payment`

## 5. Run Flutter connected to Supabase

```bash
flutter run \
  --dart-define=SUPABASE_URL=https://YOUR_PROJECT_REF.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=YOUR_SUPABASE_ANON_KEY
```

Without `--dart-define`, the app automatically runs offline with local seed data.

## Migrations Overview

| File | Contents |
|---|---|
| `0001_core_clubs_and_profiles.sql` | Core tables, `handle_new_user()` trigger, locked sensitive profile columns, NDPA `<18` chat gate, `client_msg_id` idempotency, `security_invoker` views |
| `0002_school_curriculum_marking.sql` | Per-class-per-year schools, NERDC 2025 curriculum, fixed `is_school_staff` (excludes students), non-recursive `is_school_admin`, fixed `school_term_summary` |
| `0003_portals_reviews_moderation.sql` | Mentor reviews, confidential `mentor_reports` (invisible to reported mentor), `company_tracks`, `club_level_progress`, fixed `talent_leaderboard` |
| `0004_requests_gamification_kids.sql` | `learning_requests`, `request_votes`, `notifications`, `daily_quests`, `streak_state`, `kids_school_tracks`, `club_illustrations` |
| `0005_safeguarding_audit_telemetry.sql` | `guardian_consents` (72h OTP), immutable append-only `audit_log`, `ai_events` cost telemetry |
| `0006_storage_buckets_and_rls.sql` | Storage buckets `club-art`, `club-materials`, `submissions-photos` with strict RLS |
