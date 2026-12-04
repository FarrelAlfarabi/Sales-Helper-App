-- Security stage 2 (review 2026-12-04). Idempotent: safe to run twice.
-- Rollback: supabase/rollback/20261204100000_security_stage2.sql
-- Test:     supabase/tests/20261204100000_security_stage2.sql
-- NOT YET APPLIED to the live project.
--
-- Fixes:
-- 1. Self sign-up as admin. handle_new_user() copied the role from
--    raw_user_meta_data, which anyone can set when calling the public sign-up
--    endpoint with the anon key. If sign-up is enabled in Auth settings, a
--    stranger could create an admin account. The role now comes only from
--    raw_app_meta_data, which only the service role (admin-create-user) can set.
-- 2. Deactivated managers/admins kept full read access, because
--    is_manager_or_admin() ignored profiles.is_active.
-- 3. A manager could promote anyone, including themselves, to admin. Now only
--    an active admin can change a role, and never their own.
-- 4. A rep could insert a leave request that is already "approved" (the insert
--    policy only checked employee_id). New requests are now forced to pending,
--    a reviewer cannot decide their own request, and a decision is final.
-- 5. visit_ended_at came from the phone clock and could be rewritten later.
--    It is now stamped with the server time once, then frozen together with
--    the restock fields.
-- 6. Storage buckets accepted any file type and size. Photos are now limited
--    to JPEG/PNG/WebP up to 5 MB.

-- 1. Role on sign-up comes from app metadata only ---------------------------
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_role public.employee_role := 'field_rep';
begin
  if new.raw_app_meta_data->>'role' in ('field_rep', 'manager', 'admin') then
    v_role := (new.raw_app_meta_data->>'role')::public.employee_role;
  end if;
  insert into public.profiles (id, full_name, role)
  values (
    new.id,
    coalesce(nullif(trim(new.raw_user_meta_data->>'full_name'), ''), new.email),
    v_role
  );
  return new;
end;
$$;
revoke execute on function public.handle_new_user() from public, anon, authenticated;

-- 2. Role helpers respect is_active ------------------------------------------
create or replace function public.is_manager_or_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select coalesce(
    (select role in ('manager', 'admin') and is_active from public.profiles where id = auth.uid()),
    false);
$$;

create or replace function public.is_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select coalesce(
    (select role = 'admin' and is_active from public.profiles where id = auth.uid()),
    false);
$$;
revoke execute on function public.is_admin() from public, anon;
grant execute on function public.is_admin() to authenticated;

-- 3. Only an active admin changes roles, never their own ---------------------
create or replace function public.prevent_self_role_escalation()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if auth.uid() is null then
    return new; -- service role / SQL editor
  end if;
  if new.role is distinct from old.role then
    if not public.is_admin() then
      raise exception 'Hanya admin yang bisa mengubah peran akun.' using errcode = '42501';
    end if;
    if new.id = auth.uid() then
      raise exception 'Admin tidak bisa mengubah peran akunnya sendiri.' using errcode = '42501';
    end if;
  end if;
  if not public.is_manager_or_admin()
     and (new.is_active is distinct from old.is_active
          or new.employee_code is distinct from old.employee_code) then
    raise exception 'Hanya manajer atau admin yang bisa mengubah status akun.' using errcode = '42501';
  end if;
  return new;
end;
$$;
revoke execute on function public.prevent_self_role_escalation() from public, anon, authenticated;

-- 4. Leave requests: start pending, no self-review, decision is final --------
create or replace function public.enforce_leave_request_integrity()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if auth.uid() is null then
    return new;
  end if;

  if tg_op = 'INSERT' then
    new.status := 'pending';
    new.reviewed_by := null;
    new.reviewed_at := null;
    return new;
  end if;

  -- UPDATE (RLS already limits this to managers/admins)
  if new.employee_id is distinct from old.employee_id
     or new.leave_type is distinct from old.leave_type
     or new.start_date is distinct from old.start_date
     or new.end_date is distinct from old.end_date
     or new.reason is distinct from old.reason
     or new.created_at is distinct from old.created_at then
    raise exception 'Isi pengajuan cuti tidak bisa diubah.' using errcode = '42501';
  end if;
  if new.status is distinct from old.status then
    if old.status <> 'pending' then
      raise exception 'Pengajuan ini sudah diputuskan.' using errcode = '42501';
    end if;
    if old.employee_id = auth.uid() then
      raise exception 'Kamu tidak bisa memutuskan pengajuanmu sendiri.' using errcode = '42501';
    end if;
    new.reviewed_by := auth.uid();
    new.reviewed_at := now();
  else
    new.reviewed_by := old.reviewed_by;
    new.reviewed_at := old.reviewed_at;
  end if;
  return new;
end;
$$;
revoke execute on function public.enforce_leave_request_integrity() from public, anon, authenticated;

drop trigger if exists leave_requests_integrity on public.leave_requests;
create trigger leave_requests_integrity
  before insert or update on public.leave_requests
  for each row execute function public.enforce_leave_request_integrity();

-- 5. Store visits: end time from the server, then frozen ---------------------
create or replace function public.enforce_store_visit_end()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  if auth.uid() is null then
    return new;
  end if;
  if old.visit_ended_at is not null then
    if new.visit_ended_at is distinct from old.visit_ended_at
       or new.restock_requested is distinct from old.restock_requested
       or new.restock_note is distinct from old.restock_note then
      raise exception 'Kunjungan sudah selesai dan tidak bisa diubah.' using errcode = '42501';
    end if;
  elsif new.visit_ended_at is not null then
    new.visit_ended_at := now();
  end if;
  return new;
end;
$$;
revoke execute on function public.enforce_store_visit_end() from public, anon, authenticated;

drop trigger if exists store_visits_end_integrity on public.store_visits;
create trigger store_visits_end_integrity
  before update on public.store_visits
  for each row execute function public.enforce_store_visit_end();

-- 6. Photo buckets: images only, 5 MB max ------------------------------------
update storage.buckets
   set file_size_limit = 5 * 1024 * 1024,
       allowed_mime_types = array['image/jpeg', 'image/png', 'image/webp']
 where id in ('attendance-selfies', 'store-visit-photos', 'osa-photos', 'execution-photos');
