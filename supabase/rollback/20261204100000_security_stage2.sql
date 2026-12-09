-- Rollback for 20261204100000_security_stage2.sql (restores the stage 1 behaviour).
drop trigger if exists leave_requests_integrity on public.leave_requests;
drop trigger if exists store_visits_end_integrity on public.store_visits;
drop function if exists public.enforce_leave_request_integrity();
drop function if exists public.enforce_store_visit_end();

create or replace function public.prevent_self_role_escalation()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is not null and not public.is_manager_or_admin() then
    if new.role <> old.role then
      raise exception 'Only a manager or admin can change a profile''s role.';
    end if;
    if new.is_active is distinct from old.is_active
       or new.employee_code is distinct from old.employee_code then
      raise exception 'Hanya manajer atau admin yang bisa mengubah status akun.';
    end if;
  end if;
  return new;
end;
$$;
drop function if exists public.is_admin();

create or replace function public.is_manager_or_admin()
returns boolean language sql stable security definer set search_path = public as $$
  select coalesce((select role in ('manager', 'admin') from public.profiles where id = auth.uid()), false);
$$;

create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into public.profiles (id, full_name, role)
  values (
    new.id,
    coalesce(new.raw_user_meta_data->>'full_name', new.email),
    coalesce((new.raw_user_meta_data->>'role')::public.employee_role, 'field_rep')
  );
  return new;
end;
$$;

update storage.buckets set file_size_limit = null, allowed_mime_types = null
 where id in ('attendance-selfies', 'store-visit-photos', 'osa-photos', 'execution-photos');
