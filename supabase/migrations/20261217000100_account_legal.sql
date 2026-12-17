-- Step 1.1: age declaration (18+) and legal terms acceptance.
-- Single source of truth for "account complete": every sign-up channel
-- (email, Google, Apple) ends in app/public.accept_legal_and_declare_age().

-- Current versions of the legal documents. Managed by migrations only.
create table app.legal_versions (
  document        text primary key check (document in ('terms', 'privacy')),
  current_version text not null,
  effective_at    timestamptz not null default now()
);
alter table app.legal_versions enable row level security;

insert into app.legal_versions (document, current_version) values
  ('terms', '1'),
  ('privacy', '1');

-- One row per user: the mandatory 18+ declaration.
create table public.age_declarations (
  user_id     uuid primary key references auth.users (id) on delete cascade,
  declared_at timestamptz not null default now(),
  channel     text not null check (channel in ('email', 'google', 'apple'))
);

-- History of accepted document versions.
create table public.legal_acceptances (
  user_id     uuid not null references auth.users (id) on delete cascade,
  document    text not null check (document in ('terms', 'privacy')),
  version     text not null,
  accepted_at timestamptz not null default now(),
  primary key (user_id, document, version)
);

-- Users can read their own rows; all writes go through the RPC.
alter table public.age_declarations enable row level security;
alter table public.legal_acceptances enable row level security;

revoke all on public.age_declarations, public.legal_acceptances from anon, authenticated;
grant select on public.age_declarations, public.legal_acceptances to authenticated;

create policy age_declarations_select_own on public.age_declarations
  for select to authenticated using (user_id = (select auth.uid()));
create policy legal_acceptances_select_own on public.legal_acceptances
  for select to authenticated using (user_id = (select auth.uid()));

-- True when the age declaration exists and the current version of every
-- legal document has been accepted. Used by RLS policies of later steps.
create function app.is_account_complete()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select
    exists (
      select 1 from public.age_declarations d
      where d.user_id = (select auth.uid())
    )
    and not exists (
      select 1 from app.legal_versions v
      where not exists (
        select 1 from public.legal_acceptances a
        where a.user_id = (select auth.uid())
          and a.document = v.document
          and a.version = v.current_version
      )
    );
$$;

-- Records the 18+ declaration and the acceptance of the current legal
-- versions. Idempotent; rejects versions that are not the current ones.
create function public.accept_legal_and_declare_age(terms_version text, privacy_version text)
returns boolean
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  uid      uuid := (select auth.uid());
  provider text;
begin
  if uid is null then
    raise exception 'not authenticated' using errcode = '28000';
  end if;

  if terms_version is distinct from
       (select current_version from app.legal_versions where document = 'terms')
     or privacy_version is distinct from
       (select current_version from app.legal_versions where document = 'privacy') then
    raise exception 'legal version is not current' using errcode = 'P0001';
  end if;

  select u.raw_app_meta_data ->> 'provider' into provider
  from auth.users u where u.id = uid;
  if provider is null or provider not in ('email', 'google', 'apple') then
    raise exception 'unsupported sign-in provider' using errcode = 'P0001';
  end if;

  insert into public.age_declarations (user_id, channel)
  values (uid, provider)
  on conflict (user_id) do nothing;

  insert into public.legal_acceptances (user_id, document, version)
  values (uid, 'terms', terms_version), (uid, 'privacy', privacy_version)
  on conflict do nothing;

  return app.is_account_complete();
end;
$$;

-- Lock down execution: only signed-in users (never anon).
revoke all on function app.is_account_complete() from public, anon;
revoke all on function public.accept_legal_and_declare_age(text, text) from public, anon;
grant usage on schema app to authenticated;
grant execute on function app.is_account_complete() to authenticated;
grant execute on function public.accept_legal_and_declare_age(text, text) to authenticated;
