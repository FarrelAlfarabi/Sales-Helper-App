-- SQL test for 20261204100000. Run after the migration. Everything is rolled back:
-- success ends with the exception 'TESTS PASSED'; any other error text is a failure.
-- Creates its own test users, so it needs no existing data.
do $$
declare
  v_rep uuid := gen_random_uuid();
  v_rep2 uuid := gen_random_uuid();
  v_mgr uuid := gen_random_uuid();
  v_admin uuid := gen_random_uuid();
  v_hack uuid := gen_random_uuid();
  v_store uuid;
  v_visit uuid;
  v_leave uuid;
  v_mgr_leave uuid;
  v_end timestamptz;
begin
  -- 1. sign-up metadata cannot grant a role; app metadata can
  insert into auth.users(id, email, raw_user_meta_data, raw_app_meta_data) values
    (v_hack, 'test-hack@zonein.test', '{"full_name":"Hack","role":"admin"}', '{}'),
    (v_rep, 'test-rep@zonein.test', '{"full_name":"Rep"}', '{"role":"field_rep"}'),
    (v_rep2, 'test-rep2@zonein.test', '{"full_name":"Rep2"}', '{}'),
    (v_mgr, 'test-mgr@zonein.test', '{"full_name":"Mgr"}', '{"role":"manager"}'),
    (v_admin, 'test-admin@zonein.test', '{"full_name":"Adm"}', '{"role":"admin"}');
  assert (select role from public.profiles where id = v_hack) = 'field_rep',
    'FAIL: user_metadata role was trusted';
  assert (select role from public.profiles where id = v_admin) = 'admin',
    'FAIL: app_metadata role was ignored';

  insert into public.stores(code, name, latitude, longitude) values ('TEST-SEC-2', 'TEST', -6.2, 106.8)
    returning id into v_store;

  -- 3. manager cannot promote self or others
  perform set_config('request.jwt.claims', json_build_object('sub', v_mgr, 'role', 'authenticated')::text, true);
  set local role authenticated;
  begin
    update public.profiles set role = 'admin' where id = v_mgr;
    raise exception 'FAIL: manager promoted self';
  exception when insufficient_privilege then null; end;
  -- manager sees other profiles while active
  assert (select count(*) from public.profiles where id = v_rep) = 1, 'FAIL: active manager cannot read';
  reset role;

  -- admin can change someone else's role, not their own
  perform set_config('request.jwt.claims', json_build_object('sub', v_admin, 'role', 'authenticated')::text, true);
  set local role authenticated;
  begin
    update public.profiles set role = 'manager' where id = v_admin;
    raise exception 'FAIL: admin changed own role';
  exception when insufficient_privilege then null; end;
  reset role;

  -- 4. rep cannot self-approve a leave request
  perform set_config('request.jwt.claims', json_build_object('sub', v_rep, 'role', 'authenticated')::text, true);
  set local role authenticated;
  insert into public.leave_requests(employee_id, leave_type, start_date, end_date, status, reviewed_by)
    values (v_rep, 'sick', current_date, current_date, 'approved', v_rep) returning id into v_leave;
  assert (select status from public.leave_requests where id = v_leave) = 'pending',
    'FAIL: rep inserted an approved leave';
  -- 5. visit end time comes from the server and is frozen
  insert into public.store_visits(employee_id, store_id, check_in_latitude, check_in_longitude)
    values (v_rep, v_store, -6.2, 106.8) returning id into v_visit;
  update public.store_visits set visit_ended_at = now() + interval '5 hours', restock_requested = true
    where id = v_visit;
  select visit_ended_at into v_end from public.store_visits where id = v_visit;
  assert v_end < now() + interval '1 minute', 'FAIL: client end time kept';
  begin
    update public.store_visits set restock_requested = false where id = v_visit;
    raise exception 'FAIL: rep edited a finished visit';
  exception when insufficient_privilege then null; end;
  reset role;

  -- manager leave: cannot approve own, can approve a rep's, decision is final
  perform set_config('request.jwt.claims', json_build_object('sub', v_mgr, 'role', 'authenticated')::text, true);
  set local role authenticated;
  insert into public.leave_requests(employee_id, leave_type, start_date, end_date)
    values (v_mgr, 'leave', current_date, current_date) returning id into v_mgr_leave;
  begin
    update public.leave_requests set status = 'approved' where id = v_mgr_leave;
    raise exception 'FAIL: manager approved own leave';
  exception when insufficient_privilege then null; end;
  update public.leave_requests set status = 'approved', reviewed_by = v_rep where id = v_leave;
  assert (select reviewed_by from public.leave_requests where id = v_leave) = v_mgr,
    'FAIL: reviewed_by not stamped with the real reviewer';
  begin
    update public.leave_requests set status = 'rejected' where id = v_leave;
    raise exception 'FAIL: decided leave was changed';
  exception when insufficient_privilege then null; end;
  reset role;

  -- 2. deactivated manager loses read access
  perform set_config('request.jwt.claims', '', true);
  update public.profiles set is_active = false where id = v_mgr;
  perform set_config('request.jwt.claims', json_build_object('sub', v_mgr, 'role', 'authenticated')::text, true);
  set local role authenticated;
  assert (select count(*) from public.profiles where id = v_rep) = 0,
    'FAIL: deactivated manager can still read other profiles';
  assert (select count(*) from public.leave_requests where id = v_leave) = 0,
    'FAIL: deactivated manager can still read leave requests';
  reset role;

  raise exception 'TESTS PASSED';
end $$;
