-- Step 0: foundations.
-- Extensions required by the PRD (geo search, overlap constraints, server-side scheduling)
-- and the schema for domain logic that is not exposed through the REST API.

create extension if not exists postgis with schema extensions;
create extension if not exists btree_gist with schema extensions;
create extension if not exists pg_cron;

-- Domain functions live in "app". Only thin wrappers in "public" are exposed as RPC.
create schema if not exists app;

-- Generic trigger function: keeps updated_at in sync on every update.
create or replace function app.set_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at := now();
  return new;
end;
$$;

comment on function app.set_updated_at() is
  'Trigger function that sets updated_at to now() on each row update.';
