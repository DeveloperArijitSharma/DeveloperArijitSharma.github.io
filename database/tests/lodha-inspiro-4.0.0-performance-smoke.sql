-- Lodha Inspiro 4.0.0 performance regression checks.
-- Run through Supabase SQL Editor with a database-administrator connection.
do $$
declare
  v_index_count integer;
  v_duplicate_policy_pairs integer;
begin
  select count(*) into v_index_count
  from pg_indexes
  where schemaname='public'
    and indexname in (
      'call_rooms_created_by_idx','chats_created_by_idx',
      'classroom_courses_teacher_id_idx','classroom_submissions_student_id_idx',
      'file_manager_folders_parent_id_idx','messages_sender_id_idx',
      'notebook_messages_notebook_id_idx','notebook_notes_notebook_id_idx',
      'notebook_sources_notebook_id_idx','notebooks_owner_id_idx',
      'parent_guardians_guardian_id_idx','parent_link_invites_claimed_by_idx',
      'parent_link_invites_student_id_idx','school_announcements_created_by_idx',
      'school_mail_messages_thread_id_idx','school_user_roles_assigned_by_idx'
    );

  if v_index_count <> 16 then
    raise exception 'Expected 16 4.0.0 foreign-key indexes; found %.', v_index_count;
  end if;

  select count(*) into v_duplicate_policy_pairs
  from pg_policies p1
  join pg_policies p2
    on p1.schemaname=p2.schemaname
   and p1.tablename=p2.tablename
   and p1.roles=p2.roles
   and p1.policyname < p2.policyname
   and p1.permissive='PERMISSIVE'
   and p2.permissive='PERMISSIVE'
   and (p1.cmd='ALL' or p1.cmd=p2.cmd)
  where p1.schemaname='public'
    and p1.tablename in ('school_profiles','school_staff_directory','school_user_roles');

  if v_duplicate_policy_pairs <> 0 then
    raise exception 'Found % duplicate permissive school policy pairs.', v_duplicate_policy_pairs;
  end if;

  if exists (
    select 1 from pg_class c
    join pg_namespace n on n.oid=c.relnamespace
    where n.nspname='public' and c.relkind='r' and not c.relrowsecurity
  ) then
    raise exception 'At least one public table has RLS disabled.';
  end if;
end
$$;
