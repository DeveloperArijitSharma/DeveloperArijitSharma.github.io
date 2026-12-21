-- Lodha Inspiro 4.0.0 final authorization and RPC hardening.
-- Apply after the 4.0.0 school-admin, private-RPC and performance migrations.
-- This file records the final SQL applied to the configured Supabase project.

create or replace function private.current_school_role()
returns text language sql stable security definer set search_path = ''
as $$
  select coalesce((
    select r.role from public.school_user_roles as r
    where r.user_id = (select auth.uid()) limit 1
  ), 'student');
$$;

create or replace function private.is_school_admin()
returns boolean language sql stable security definer set search_path = ''
as $$
  select coalesce(private.current_school_role() = 'admin', false);
$$;

revoke all on function private.current_school_role() from public, anon;
revoke all on function private.is_school_admin() from public, anon;
grant execute on function private.current_school_role() to authenticated;
grant execute on function private.is_school_admin() to authenticated;
grant usage on schema private to authenticated;
revoke usage on schema private from anon;

drop policy if exists "school roles read own or admin" on public.school_user_roles;
create policy "school roles read own or admin" on public.school_user_roles
for select to authenticated
using (user_id = (select auth.uid()) or (select private.is_school_admin()));

drop policy if exists "school admins manage roles" on public.school_user_roles;
drop policy if exists "admins insert school roles" on public.school_user_roles;
create policy "admins insert school roles" on public.school_user_roles
for insert to authenticated
with check ((select private.is_school_admin()));

drop policy if exists "admins update school roles" on public.school_user_roles;
create policy "admins update school roles" on public.school_user_roles
for update to authenticated
using ((select private.is_school_admin()))
with check ((select private.is_school_admin()));

drop policy if exists "admins delete school roles" on public.school_user_roles;
create policy "admins delete school roles" on public.school_user_roles
for delete to authenticated
using ((select private.is_school_admin()));

drop policy if exists "school profiles read own or admin" on public.school_profiles;
create policy "school profiles read own or admin" on public.school_profiles
for select to authenticated
using (user_id = (select auth.uid()) or (select private.is_school_admin()));

drop policy if exists "school staff directory visible to authenticated users" on public.school_staff_directory;
create policy "school staff directory visible to authenticated users"
on public.school_staff_directory for select to authenticated using (true);

drop policy if exists "admins insert school staff directory" on public.school_staff_directory;
create policy "admins insert school staff directory"
on public.school_staff_directory for insert to authenticated
with check ((select private.is_school_admin()));

drop policy if exists "admins update school staff directory" on public.school_staff_directory;
create policy "admins update school staff directory"
on public.school_staff_directory for update to authenticated
using ((select private.is_school_admin()))
with check ((select private.is_school_admin()));

drop policy if exists "admins delete school staff directory" on public.school_staff_directory;
create policy "admins delete school staff directory"
on public.school_staff_directory for delete to authenticated
using ((select private.is_school_admin()));

drop policy if exists "authenticated users read school announcements" on public.school_announcements;
create policy "authenticated users read school announcements"
on public.school_announcements for select to authenticated using (true);

drop policy if exists "staff publish school announcements" on public.school_announcements;
create policy "staff publish school announcements"
on public.school_announcements for insert to authenticated
with check (
  created_by = (select auth.uid())
  and (select private.current_school_role()) in ('teacher','staff','admin','coordinator','counselor','librarian','office')
);

drop policy if exists "staff update school announcements" on public.school_announcements;
create policy "staff update school announcements"
on public.school_announcements for update to authenticated
using ((select private.current_school_role()) in ('teacher','staff','admin','coordinator','counselor','librarian','office'))
with check ((select private.current_school_role()) in ('teacher','staff','admin','coordinator','counselor','librarian','office'));

drop policy if exists "admins delete school announcements" on public.school_announcements;
create policy "admins delete school announcements"
on public.school_announcements for delete to authenticated
using ((select private.is_school_admin()));

create or replace function public.admin_upsert_school_staff(
  p_email text,
  p_role text,
  p_role_title text,
  p_subjects text[] default '{}'::text[]
)
returns uuid language plpgsql security invoker set search_path = ''
as $$
declare
  v_user_id uuid;
  v_title text;
begin
  if (select auth.uid()) is null then
    raise exception 'Authentication required.' using errcode = '42501';
  end if;
  if coalesce((select private.current_school_role()), 'student') <> 'admin' then
    raise exception 'Only a school administrator can manage staff.' using errcode = '42501';
  end if;
  if coalesce(btrim(p_email), '') = '' then
    raise exception 'Enter a registered account email.' using errcode = '22023';
  end if;
  if p_role is null or p_role not in ('teacher','staff','admin','coordinator','counselor','librarian','office') then
    raise exception 'The selected school role is not valid.' using errcode = '22023';
  end if;

  v_title := left(btrim(coalesce(p_role_title, '')), 120);
  if v_title = '' then
    raise exception 'Enter a staff role title.' using errcode = '22023';
  end if;

  select sp.user_id into v_user_id
  from public.school_profiles as sp
  where lower(sp.email) = lower(btrim(p_email))
  limit 1;

  if v_user_id is null then
    raise exception 'No registered account was found for that email.' using errcode = 'P0002';
  end if;

  insert into public.school_user_roles(user_id, role, assigned_by)
  values (v_user_id, p_role, (select auth.uid()))
  on conflict (user_id) do update
    set role=excluded.role, assigned_by=excluded.assigned_by, updated_at=now();

  insert into public.school_staff_directory(user_id, display_name, role_title, subjects)
  select v_user_id, sp.display_name, v_title, coalesce(p_subjects, '{}'::text[])
  from public.school_profiles as sp where sp.user_id=v_user_id
  on conflict (user_id) do update
    set display_name=excluded.display_name, role_title=excluded.role_title,
        subjects=excluded.subjects, updated_at=now();

  return v_user_id;
end;
$$;

revoke all on function public.admin_upsert_school_staff(text,text,text,text[]) from public, anon;
grant execute on function public.admin_upsert_school_staff(text,text,text,text[]) to authenticated;

drop function if exists public.is_school_admin();
drop function if exists public.current_school_role();

alter function public.accept_parent_invite(text) set search_path = '';
alter function public.check_email_exists(text) set search_path = '';
alter function public.create_call_room() set search_path = '';
alter function public.create_parent_invite() set search_path = '';
alter function public.end_call_room(uuid) set search_path = '';
alter function public.get_guardian_overview() set search_path = '';
alter function public.join_call_room(text) set search_path = '';
alter function public.mark_school_mail_read(uuid) set search_path = '';
alter function public.resolve_school_mail_recipient(text) set search_path = '';
alter function public.sync_school_profile() set search_path = '';
revoke all on function public.sync_school_profile() from public, anon, authenticated;
