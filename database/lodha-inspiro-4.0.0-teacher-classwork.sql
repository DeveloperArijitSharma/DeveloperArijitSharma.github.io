-- Lodha Inspiro 4.0.0 teacher-owned classroom workflow.
-- Apply after the classroom base schema and school-role helper migrations.

drop policy if exists "Teachers create their courses" on public.classroom_courses;
create policy "Teachers create their courses"
on public.classroom_courses for insert to authenticated
with check (
  teacher_id = (select auth.uid())
  and (select private.current_school_role()) in ('teacher','coordinator','admin')
);

drop policy if exists "Teachers update their courses" on public.classroom_courses;
create policy "Teachers update their courses"
on public.classroom_courses for update to authenticated
using (
  teacher_id = (select auth.uid())
  and (select private.current_school_role()) in ('teacher','coordinator','admin')
)
with check (
  teacher_id = (select auth.uid())
  and (select private.current_school_role()) in ('teacher','coordinator','admin')
);

drop policy if exists "Teachers delete their courses" on public.classroom_courses;
create policy "Teachers delete their courses"
on public.classroom_courses for delete to authenticated
using (
  teacher_id = (select auth.uid())
  and (select private.current_school_role()) in ('teacher','coordinator','admin')
);

drop policy if exists "Teachers create assignments in their courses" on public.classroom_assignments;
create policy "Teachers create assignments in their courses"
on public.classroom_assignments for insert to authenticated
with check (
  (select private.current_school_role()) in ('teacher','coordinator','admin')
  and exists (
    select 1 from public.classroom_courses c
    where c.id = classroom_assignments.course_id
      and c.teacher_id = (select auth.uid())
  )
);

drop policy if exists "Teachers update assignments in their courses" on public.classroom_assignments;
create policy "Teachers update assignments in their courses"
on public.classroom_assignments for update to authenticated
using (
  (select private.current_school_role()) in ('teacher','coordinator','admin')
  and exists (
    select 1 from public.classroom_courses c
    where c.id = classroom_assignments.course_id
      and c.teacher_id = (select auth.uid())
  )
)
with check (
  (select private.current_school_role()) in ('teacher','coordinator','admin')
  and exists (
    select 1 from public.classroom_courses c
    where c.id = classroom_assignments.course_id
      and c.teacher_id = (select auth.uid())
  )
);

drop policy if exists "Teachers delete assignments in their courses" on public.classroom_assignments;
create policy "Teachers delete assignments in their courses"
on public.classroom_assignments for delete to authenticated
using (
  (select private.current_school_role()) in ('teacher','coordinator','admin')
  and exists (
    select 1 from public.classroom_courses c
    where c.id = classroom_assignments.course_id
      and c.teacher_id = (select auth.uid())
  )
);

drop policy if exists "Students manage their submissions" on public.classroom_submissions;
drop policy if exists "Students and course teachers read submissions" on public.classroom_submissions;
create policy "Students and course teachers read submissions"
on public.classroom_submissions for select to authenticated
using (
  student_id = (select auth.uid())
  or exists (
    select 1
    from public.classroom_assignments a
    join public.classroom_courses c on c.id = a.course_id
    where a.id = classroom_submissions.assignment_id
      and c.teacher_id = (select auth.uid())
      and (select private.current_school_role()) in ('teacher','coordinator','admin')
  )
);

drop policy if exists "Students insert their submissions" on public.classroom_submissions;
create policy "Students insert their submissions"
on public.classroom_submissions for insert to authenticated
with check (student_id = (select auth.uid()));

drop policy if exists "Students update their submissions" on public.classroom_submissions;
create policy "Students update their submissions"
on public.classroom_submissions for update to authenticated
using (student_id = (select auth.uid()))
with check (student_id = (select auth.uid()));

drop policy if exists "Students delete their submissions" on public.classroom_submissions;
create policy "Students delete their submissions"
on public.classroom_submissions for delete to authenticated
using (student_id = (select auth.uid()));
