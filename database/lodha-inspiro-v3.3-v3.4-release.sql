-- Lodha Inspiro 3.3.0–3.4.0 migration bundle
-- Apply only after the base, v3, v3.1 and v3.2 migrations.
-- Review before running against a production project.


-- Lodha Inspiro v3.3: private authorization helpers and policy consolidation.
-- Apply after the v3, v3.1 and v3.2 migrations.

create schema if not exists private;
revoke all on schema private from public, anon;
grant usage on schema private to authenticated;

create or replace function private.current_school_role()
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce((
    select r.role
    from public.school_user_roles r
    where r.user_id = (select auth.uid())
  ),'student');
$$;

create or replace function private.is_school_staff()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select private.current_school_role() in
    ('teacher','staff','admin','coordinator','counselor','librarian','office');
$$;

create or replace function private.is_school_admin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select private.current_school_role() = 'admin';
$$;

create or replace function private.is_call_room_member(p_room uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists(
    select 1
    from public.call_room_members m
    where m.room_id = p_room
      and m.user_id = (select auth.uid())
  );
$$;

create or replace function private.can_access_call_topic(p_topic text)
returns boolean
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_room uuid;
begin
  if p_topic is null or p_topic !~ '^call-room:[0-9a-fA-F-]{36}$' then
    return false;
  end if;
  begin
    v_room := pg_catalog.substr(p_topic,11)::uuid;
  exception when others then
    return false;
  end;
  return private.is_call_room_member(v_room);
end;
$$;

revoke all on function private.current_school_role() from public, anon;
revoke all on function private.is_school_staff() from public, anon;
revoke all on function private.is_school_admin() from public, anon;
revoke all on function private.is_call_room_member(uuid) from public, anon;
revoke all on function private.can_access_call_topic(text) from public, anon;
grant execute on function private.current_school_role() to authenticated;
grant execute on function private.is_school_staff() to authenticated;
grant execute on function private.is_school_admin() to authenticated;
grant execute on function private.is_call_room_member(uuid) to authenticated;
grant execute on function private.can_access_call_topic(text) to authenticated;

-- School roles: avoid one FOR ALL policy adding a second permissive SELECT policy.
drop policy if exists "users view their own role or admins view all roles" on public.school_user_roles;
create policy "users view their own role or admins view all roles"
  on public.school_user_roles for select to authenticated
  using (user_id = (select auth.uid()) or private.is_school_admin());
drop policy if exists "admins manage school roles" on public.school_user_roles;
create policy "admins insert school roles"
  on public.school_user_roles for insert to authenticated
  with check (private.is_school_admin());
create policy "admins update school roles"
  on public.school_user_roles for update to authenticated
  using (private.is_school_admin())
  with check (private.is_school_admin());
create policy "admins delete school roles"
  on public.school_user_roles for delete to authenticated
  using (private.is_school_admin());

-- Staff directory: keep the public-to-authenticated read policy separate from admin writes.
drop policy if exists "admins manage school staff directory" on public.school_staff_directory;
create policy "admins insert school staff directory"
  on public.school_staff_directory for insert to authenticated
  with check (private.is_school_admin());
create policy "admins update school staff directory"
  on public.school_staff_directory for update to authenticated
  using (private.is_school_admin())
  with check (private.is_school_admin());
create policy "admins delete school staff directory"
  on public.school_staff_directory for delete to authenticated
  using (private.is_school_admin());

-- School announcement role policies.
drop policy if exists "staff publish school announcements" on public.school_announcements;
create policy "staff publish school announcements"
  on public.school_announcements for insert to authenticated
  with check (created_by = (select auth.uid()) and private.is_school_staff());
drop policy if exists "staff update school announcements" on public.school_announcements;
create policy "staff update school announcements"
  on public.school_announcements for update to authenticated
  using (private.is_school_staff())
  with check (private.is_school_staff());
drop policy if exists "admins delete school announcements" on public.school_announcements;
create policy "admins delete school announcements"
  on public.school_announcements for delete to authenticated
  using (private.is_school_admin());

-- Profile lookup is limited to the account owner and admins.
drop policy if exists "users and admins view school profiles" on public.school_profiles;
create policy "users and admins view school profiles"
  on public.school_profiles for select to authenticated
  using (user_id = (select auth.uid()) or private.is_school_admin());
drop policy if exists "users update their own school profile" on public.school_profiles;
create policy "users update their own school profile"
  on public.school_profiles for update to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

-- Replace user-facing metadata role checks with server-managed roles.
drop policy if exists "teachers can view classroom recordings" on public.classroom_recordings;
drop policy if exists "students can view own recordings" on public.classroom_recordings;
create policy "students and course teachers read classroom recordings"
  on public.classroom_recordings for select to authenticated
  using (
    student_id = (select auth.uid())
    or private.is_school_admin()
    or exists (
      select 1
      from public.classroom_assignments a
      join public.classroom_courses c on c.id = a.course_id
      where a.id = classroom_recordings.assignment_id
        and c.teacher_id = (select auth.uid())
    )
  );

drop policy if exists "file_manager_delete_own_or_teacher_school" on public.file_manager_files;
create policy "file_manager_delete_own_or_admin_school"
  on public.file_manager_files for delete to authenticated
  using (
    owner_id = (select auth.uid())
    or (visibility = 'school' and private.is_school_admin())
  );
drop policy if exists "file_manager_insert_own" on public.file_manager_files;
create policy "file_manager_insert_own"
  on public.file_manager_files for insert to authenticated
  with check (
    owner_id = (select auth.uid())
    and (
      visibility = 'personal'
      or (visibility = 'school' and private.is_school_staff())
    )
  );
drop policy if exists "file_manager_update_own_or_teacher_school" on public.file_manager_files;
create policy "file_manager_update_own"
  on public.file_manager_files for update to authenticated
  using (owner_id = (select auth.uid()))
  with check (owner_id = (select auth.uid()));

-- Calls use private helpers in both table RLS and Realtime authorization.
drop policy if exists "call participants read their rooms" on public.call_rooms;
create policy "call participants read their rooms"
  on public.call_rooms for select to authenticated
  using (private.is_call_room_member(id));
drop policy if exists "call participants view room members" on public.call_room_members;
create policy "call participants view room members"
  on public.call_room_members for select to authenticated
  using (private.is_call_room_member(room_id));
drop policy if exists "call room members receive realtime broadcasts" on realtime.messages;
create policy "call room members receive realtime broadcasts"
  on realtime.messages for select to authenticated
  using (extension = 'broadcast' and private.can_access_call_topic(realtime.topic()));
drop policy if exists "call room members send realtime broadcasts" on realtime.messages;
create policy "call room members send realtime broadcasts"
  on realtime.messages for insert to authenticated
  with check (extension = 'broadcast' and private.can_access_call_topic(realtime.topic()));

-- The public helper functions are no longer needed by policies or the application.
drop function if exists public.can_access_call_topic(text);
drop function if exists public.is_call_room_member(uuid);
drop function if exists public.is_school_staff();
drop function if exists public.is_school_admin();
drop function if exists public.current_school_role();

-- Avoid anonymous email enumeration from this pre-existing RPC.
revoke all on function public.check_email_exists(text) from public, anon;


-- Consolidate classroom course policies to avoid duplicate permissive SELECT paths.
drop policy if exists "Teachers manage their courses" on public.classroom_courses;
drop policy if exists "Authenticated users can read courses" on public.classroom_courses;
create policy "Authenticated users can read courses"
  on public.classroom_courses for select to authenticated
  using ((select auth.uid()) is not null);
create policy "Teachers create their courses"
  on public.classroom_courses for insert to authenticated
  with check (teacher_id = (select auth.uid()));
create policy "Teachers update their courses"
  on public.classroom_courses for update to authenticated
  using (teacher_id = (select auth.uid()))
  with check (teacher_id = (select auth.uid()));
create policy "Teachers delete their courses"
  on public.classroom_courses for delete to authenticated
  using (teacher_id = (select auth.uid()));

-- Use scalar auth.uid() subqueries in existing classroom recording write policies.
drop policy if exists "students can create own recordings" on public.classroom_recordings;
create policy "students can create own recordings"
  on public.classroom_recordings for insert to authenticated
  with check (student_id = (select auth.uid()));
drop policy if exists "students can delete own recordings" on public.classroom_recordings;
create policy "students can delete own recordings"
  on public.classroom_recordings for delete to authenticated
  using (student_id = (select auth.uid()));

-- Optimise owner checks in the new student-owned tables.
drop policy if exists "students manage their reminders" on public.student_reminders;
create policy "students manage their reminders"
  on public.student_reminders for all to authenticated
  using (owner_id = (select auth.uid()))
  with check (owner_id = (select auth.uid()));
drop policy if exists "students manage their own mock tests" on public.ai_mock_tests;
create policy "students manage their own mock tests"
  on public.ai_mock_tests for all to authenticated
  using (owner_id = (select auth.uid()))
  with check (owner_id = (select auth.uid()));
drop policy if exists "students view their parent invites" on public.parent_link_invites;
create policy "students view their parent invites"
  on public.parent_link_invites for select to authenticated
  using (student_id = (select auth.uid()));
drop policy if exists "linked users view parent guardian links" on public.parent_guardians;
create policy "linked users view parent guardian links"
  on public.parent_guardians for select to authenticated
  using (student_id = (select auth.uid()) or guardian_id = (select auth.uid()));
drop policy if exists "students unlink guardians" on public.parent_guardians;
create policy "students unlink guardians"
  on public.parent_guardians for delete to authenticated
  using (student_id = (select auth.uid()));

-- Folder policies from the existing File Manager migration.
drop policy if exists "folders owner delete" on public.file_manager_folders;
create policy "folders owner delete"
  on public.file_manager_folders for delete to authenticated
  using (owner_id = (select auth.uid()));
drop policy if exists "folders owner insert" on public.file_manager_folders;
create policy "folders owner insert"
  on public.file_manager_folders for insert to authenticated
  with check (owner_id = (select auth.uid()));
drop policy if exists "folders owner select" on public.file_manager_folders;
create policy "folders owner select"
  on public.file_manager_folders for select to authenticated
  using (owner_id = (select auth.uid()));
drop policy if exists "folders owner update" on public.file_manager_folders;
create policy "folders owner update"
  on public.file_manager_folders for update to authenticated
  using (owner_id = (select auth.uid()))
  with check (owner_id = (select auth.uid()));


-- Lodha Inspiro v3.4: pin the search path on existing trigger routines.
-- These functions use only pg_catalog built-ins and trigger records.
alter function public.set_file_manager_updated_at() set search_path = pg_catalog;
alter function public.touch_file_manager_folder_updated_at() set search_path = pg_catalog;
