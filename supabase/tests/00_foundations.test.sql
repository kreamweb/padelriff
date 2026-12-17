begin;
create extension if not exists pgtap with schema extensions;

select plan(6);

select has_extension('postgis', 'postgis is installed');
select has_extension('btree_gist', 'btree_gist is installed');
select has_extension('pg_cron', 'pg_cron is installed');
select has_schema('app', 'schema app exists');
select has_function('app', 'set_updated_at', 'app.set_updated_at() exists');

-- The trigger really refreshes updated_at.
create temp table t_touch (id int primary key, updated_at timestamptz not null default '2000-01-01');
create trigger t_touch_updated_at before update on t_touch
  for each row execute function app.set_updated_at();
insert into t_touch (id) values (1);
update t_touch set id = 1 where id = 1;
select ok(
  (select updated_at > '2000-01-01' from t_touch where id = 1),
  'set_updated_at refreshes updated_at'
);

select * from finish();
rollback;
