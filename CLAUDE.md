# CLAUDE.md

Guidance for Claude Code when working in this repository.

## Project

PadelRiff: a mobile app (iOS + Android) to organize padel matches among friends, replacing WhatsApp chaos.
Multi-group, free at launch, no ads, no payments. Italy first; UI languages it/en/es.

- Product requirements: `docs/PadelRiff_Specifiche_Funzionali_v1.3.pdf` (the PRD).
- Roadmap: `docs/PLAN.md`. Per-step sub-plans: `docs/plans/`.
- Work bottom-up: one step at a time, in the order of `docs/PLAN.md`.

## Conventions

- **Code comments in English.** Conversation with the developer is in Italian.
- **Never commit or push without an explicit go-ahead from the developer.**
- User-facing strings are never hardcoded: use ARB files (it/en/es). The app language is the only language concept (no group languages, no spoken languages).
- Migrations are SQL files in `supabase/migrations/`, one or more per plan step. Never change the database by hand; never edit an applied migration (add a new one).
- Every database rule from the PRD acceptance cases gets a pgTAP test in `supabase/tests/`.

## Stack

- App: Flutter/Dart in `app/`, feature-first (`lib/features/<feature>/{data,domain,presentation}`, shared code in `lib/core/`).
- Backend: Supabase (Postgres + PostGIS, EU region), RLS on every table, domain logic in SQL functions (schema `app`) so it stays portable.
- Push: FCM / APNs. Email: Resend (free tier). Errors: Firebase Crashlytics.
- Secrets and endpoints come from `--dart-define` and GitHub Secrets, never from the repository.

## Hard rules from the PRD

- 18+ only: mandatory declaration on every sign-up channel, including social login.
- Do not store precise player GPS. Groups and players reference a `locality_id` from the shared catalog.
- No reliability scores or counters of late withdrawals/no-shows.
- No ads SDK, no paywall, no RevenueCat in the MVP. Only server-side entitlements scaffolding.
- Capacity, seats, waitlist and overlap checks are atomic (transactions + `EXCLUDE USING gist` on player and time range).
- Waitlist expiry, poll closing and notifications run server-side and are idempotent.

## Commands

```bash
cd app && flutter analyze && flutter test      # app checks
cd app && flutter gen-l10n                     # regenerate localizations from lib/l10n/*.arb
cd app && flutter run --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...
supabase start                                 # local backend (needs Docker)
supabase db reset                              # apply all migrations from scratch
supabase test db                               # run pgTAP tests
```
