begin;
create extension if not exists pgtap with schema extensions;

select plan(11);

-- Two test users: one email, one google.
insert into auth.users (id, instance_id, aud, role, email, raw_app_meta_data)
values
  ('00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-000000000000',
   'authenticated', 'authenticated', 'a@example.com', '{"provider":"email"}'),
  ('00000000-0000-0000-0000-0000000000b2', '00000000-0000-0000-0000-000000000000',
   'authenticated', 'authenticated', 'b@example.com', '{"provider":"google"}');

-- Act as user A.
set local role authenticated;
select set_config('request.jwt.claims',
  '{"sub":"00000000-0000-0000-0000-0000000000a1","role":"authenticated"}', true);

select is(app.is_account_complete(), false, 'incomplete before the declaration');

select throws_ok(
  $$ select public.accept_legal_and_declare_age('0', '1') $$,
  'P0001', 'legal version is not current', 'non-current terms version is rejected');
select throws_ok(
  $$ select public.accept_legal_and_declare_age('1', '99') $$,
  'P0001', 'legal version is not current', 'non-current privacy version is rejected');
select is(app.is_account_complete(), false, 'still incomplete after rejected attempts');

select is(public.accept_legal_and_declare_age('1', '1'), true, 'declaration completes the account');
select is(public.accept_legal_and_declare_age('1', '1'), true, 'declaration is idempotent');
select is((select count(*)::int from public.legal_acceptances), 2, 'no duplicate acceptances');

-- A bumped terms version makes the account incomplete again.
reset role;
update app.legal_versions set current_version = '2' where document = 'terms';
set local role authenticated;
select is(app.is_account_complete(), false, 'new terms version requires re-acceptance');
reset role;
update app.legal_versions set current_version = '1' where document = 'terms';

-- User B cannot see A's rows.
set local role authenticated;
select set_config('request.jwt.claims',
  '{"sub":"00000000-0000-0000-0000-0000000000b2","role":"authenticated"}', true);
select is((select count(*)::int from public.age_declarations), 0, 'B does not read A''s declaration');
select is((select count(*)::int from public.legal_acceptances), 0, 'B does not read A''s acceptances');

-- anon cannot call the RPC.
reset role;
set local role anon;
select throws_ok(
  $$ select public.accept_legal_and_declare_age('1', '1') $$,
  '42501', null, 'anon cannot call the RPC');

select * from finish();
rollback;
