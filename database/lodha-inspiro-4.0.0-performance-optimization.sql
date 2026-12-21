-- Lodha Inspiro 4.0.0 database performance and policy optimization.
-- Adds indexes to foreign-key columns and makes authenticated user lookups
-- statement-stable inside RLS policies. Drops superseded duplicate policies.

create index if not exists call_rooms_created_by_idx on public.call_rooms(created_by);
create index if not exists chats_created_by_idx on public.chats(created_by);
create index if not exists classroom_courses_teacher_id_idx on public.classroom_courses(teacher_id);
create index if not exists classroom_submissions_student_id_idx on public.classroom_submissions(student_id);
create index if not exists file_manager_folders_parent_id_idx on public.file_manager_folders(parent_id);
create index if not exists messages_sender_id_idx on public.messages(sender_id);
create index if not exists notebook_messages_notebook_id_idx on public.notebook_messages(notebook_id);
create index if not exists notebook_notes_notebook_id_idx on public.notebook_notes(notebook_id);
create index if not exists notebook_sources_notebook_id_idx on public.notebook_sources(notebook_id);
create index if not exists notebooks_owner_id_idx on public.notebooks(owner_id);
create index if not exists parent_guardians_guardian_id_idx on public.parent_guardians(guardian_id);
create index if not exists parent_link_invites_claimed_by_idx on public.parent_link_invites(claimed_by);
create index if not exists parent_link_invites_student_id_idx on public.parent_link_invites(student_id);
create index if not exists school_announcements_created_by_idx on public.school_announcements(created_by);
create index if not exists school_mail_messages_thread_id_idx on public.school_mail_messages(thread_id);
create index if not exists school_user_roles_assigned_by_idx on public.school_user_roles(assigned_by);

alter policy "Users manage their own notebooks" on public.notebooks
to authenticated
using ((select auth.uid()) = owner_id)
with check ((select auth.uid()) = owner_id);

alter policy "Users manage sources in their own notebooks" on public.notebook_sources
to authenticated
using (exists (
  select 1 from public.notebooks
  where public.notebooks.id = notebook_sources.notebook_id
    and public.notebooks.owner_id = (select auth.uid())
))
with check (exists (
  select 1 from public.notebooks
  where public.notebooks.id = notebook_sources.notebook_id
    and public.notebooks.owner_id = (select auth.uid())
));

alter policy "Users manage messages in their own notebooks" on public.notebook_messages
to authenticated
using (exists (
  select 1 from public.notebooks
  where public.notebooks.id = notebook_messages.notebook_id
    and public.notebooks.owner_id = (select auth.uid())
))
with check (exists (
  select 1 from public.notebooks
  where public.notebooks.id = notebook_messages.notebook_id
    and public.notebooks.owner_id = (select auth.uid())
));

alter policy "Users manage notes in their own notebooks" on public.notebook_notes
to authenticated
using (exists (
  select 1 from public.notebooks
  where public.notebooks.id = notebook_notes.notebook_id
    and public.notebooks.owner_id = (select auth.uid())
))
with check (exists (
  select 1 from public.notebooks
  where public.notebooks.id = notebook_notes.notebook_id
    and public.notebooks.owner_id = (select auth.uid())
));

alter policy "Authenticated users can read assignments" on public.classroom_assignments
to authenticated
using ((select auth.uid()) is not null);

alter policy "Students manage their submissions" on public.classroom_submissions
to authenticated
using ((select auth.uid()) = student_id)
with check ((select auth.uid()) = student_id);

alter policy "file_manager_select_own_or_school" on public.file_manager_files
using ((visibility = 'school') or (owner_id = (select auth.uid())));

drop policy if exists "users and admins view school profiles" on public.school_profiles;
drop policy if exists "users update their own school profile" on public.school_profiles;
drop policy if exists "admins manage school staff directory" on public.school_staff_directory;
drop policy if exists "school admins manage roles" on public.school_user_roles;
drop policy if exists "users view their own role or admins view all roles" on public.school_user_roles;
