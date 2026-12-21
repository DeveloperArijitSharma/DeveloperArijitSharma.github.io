-- Applied to the Supabase project configured by config.js:
-- orsarmmwvjkltpditpnt
-- Migration: bootstrap_school_admin_on_configured_project

create or replace function public.current_school_role()
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select r.role
  from public.school_user_roles as r
  where r.user_id = (select auth.uid())
  limit 1
$$;

create or replace function public.is_school_admin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(public.current_school_role() = 'admin', false)
$$;

revoke all on function public.current_school_role() from public, anon;
revoke all on function public.is_school_admin() from public, anon;
grant execute on function public.current_school_role() to authenticated;
grant execute on function public.is_school_admin() to authenticated;

alter table public.school_user_roles enable row level security;
alter table public.school_profiles enable row level security;
alter table public.school_staff_directory enable row level security;
alter table public.school_announcements enable row level security;

drop policy if exists "school roles read own or admin" on public.school_user_roles;
create policy "school roles read own or admin"
on public.school_user_roles for select to authenticated
using (user_id = (select auth.uid()) or (select public.is_school_admin()));

drop policy if exists "school admins manage roles" on public.school_user_roles;
create policy "school admins manage roles"
on public.school_user_roles for all to authenticated
using ((select public.is_school_admin()))
with check ((select public.is_school_admin()));

drop policy if exists "school profiles read own or admin" on public.school_profiles;
create policy "school profiles read own or admin"
on public.school_profiles for select to authenticated
using (user_id = (select auth.uid()) or (select public.is_school_admin()));

drop policy if exists "school users update own profile" on public.school_profiles;
create policy "school users update own profile"
on public.school_profiles for update to authenticated
using (user_id = (select auth.uid()))
with check (user_id = (select auth.uid()));

drop policy if exists "school staff directory visible to authenticated users" on public.school_staff_directory;
create policy "school staff directory visible to authenticated users"
on public.school_staff_directory for select to authenticated
using (true);

drop policy if exists "admins manage school staff directory" on public.school_staff_directory;
create policy "admins manage school staff directory"
on public.school_staff_directory for all to authenticated
using ((select public.is_school_admin()))
with check ((select public.is_school_admin()));

drop policy if exists "authenticated users read school announcements" on public.school_announcements;
create policy "authenticated users read school announcements"
on public.school_announcements for select to authenticated
using (true);

drop policy if exists "staff publish school announcements" on public.school_announcements;
create policy "staff publish school announcements"
on public.school_announcements for insert to authenticated
with check (
  created_by = (select auth.uid())
  and (select public.current_school_role()) in ('teacher','staff','admin','coordinator','counselor','librarian','office')
);

drop policy if exists "staff update school announcements" on public.school_announcements;
create policy "staff update school announcements"
on public.school_announcements for update to authenticated
using ((select public.current_school_role()) in ('teacher','staff','admin','coordinator','counselor','librarian','office'))
with check ((select public.current_school_role()) in ('teacher','staff','admin','coordinator','counselor','librarian','office'));

drop policy if exists "admins delete school announcements" on public.school_announcements;
create policy "admins delete school announcements"
on public.school_announcements for delete to authenticated
using ((select public.is_school_admin()));

grant select, insert, update, delete on public.school_user_roles to authenticated;
grant select, update on public.school_profiles to authenticated;
grant select, insert, update, delete on public.school_staff_directory to authenticated;
grant select, insert, update, delete on public.school_announcements to authenticated;

insert into public.school_user_roles(user_id, role, assigned_by)
select u.id, 'admin', null
from auth.users as u
where lower(u.email) = lower('admin@lws.com')
on conflict (user_id) do update
set role = 'admin', updated_at = now();

insert into public.school_staff_directory(user_id, display_name, role_title, subjects)
select u.id,
       coalesce(nullif(u.raw_user_meta_data->>'username',''), nullif(u.raw_user_meta_data->>'name',''), split_part(u.email,'@',1)),
       'School Administrator',
       array['Administration']::text[]
from auth.users as u
where lower(u.email) = lower('admin@lws.com')
on conflict (user_id) do update
set display_name = excluded.display_name,
    role_title = excluded.role_title,
    subjects = excluded.subjects,
    updated_at = now();
