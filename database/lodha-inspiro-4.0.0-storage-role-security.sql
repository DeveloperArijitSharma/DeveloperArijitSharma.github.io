-- Applied to Supabase project orsarmmwvjkltpditpnt as
-- storage_authorization_uses_database_roles.
-- Never trust user-editable user_metadata.role for authorization.

begin;

alter policy "file_manager_storage_delete_own_or_teacher_school"
on storage.objects
using (
  bucket_id = 'file-manager'
  and (
    (storage.foldername(name))[1] = (select auth.uid())::text
    or (
      (storage.foldername(name))[1] = 'school'
      and (select private.is_school_staff())
    )
  )
);

alter policy "file_manager_storage_insert_own_or_teacher_school"
on storage.objects
with check (
  bucket_id = 'file-manager'
  and (
    (storage.foldername(name))[1] = (select auth.uid())::text
    or (
      (storage.foldername(name))[1] = 'school'
      and (select private.is_school_staff())
    )
  )
);

alter policy "file_manager_storage_update_own_or_teacher_school"
on storage.objects
using (
  bucket_id = 'file-manager'
  and (
    (storage.foldername(name))[1] = (select auth.uid())::text
    or (
      (storage.foldername(name))[1] = 'school'
      and (select private.is_school_staff())
    )
  )
)
with check (
  bucket_id = 'file-manager'
  and (
    (storage.foldername(name))[1] = (select auth.uid())::text
    or (
      (storage.foldername(name))[1] = 'school'
      and (select private.is_school_staff())
    )
  )
);

drop policy if exists "teachers can download classwork recordings" on storage.objects;

create policy "students and assigned staff read classroom recordings"
on storage.objects
for select
to authenticated
using (
  bucket_id = 'classroom-recordings'
  and exists (
    select 1
    from public.classroom_recordings as cr
    left join public.classroom_assignments as a
      on a.id = cr.assignment_id
    left join public.classroom_courses as c
      on c.id = a.course_id
    where cr.storage_path = storage.objects.name
      and (
        cr.student_id = (select auth.uid())
        or (
          c.teacher_id = (select auth.uid())
          and (select private.current_school_role()) in ('teacher','coordinator','admin')
        )
        or (select private.is_school_admin())
      )
  )
);

commit;