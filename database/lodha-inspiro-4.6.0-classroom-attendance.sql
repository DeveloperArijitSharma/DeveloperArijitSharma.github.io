-- Lodha Inspiro 4.6.0: classroom attendance
-- Apply after the base classroom tables, v3.3 private authorization helpers, and database/lodha-inspiro-4.1.0-classrooms-mail.sql (which creates classroom_enrollments and the course membership structure).
-- Review the policies against your school's intended staff roles before production use.

create table if not exists public.classroom_attendance (
  id uuid primary key default gen_random_uuid(),
  course_id uuid not null references public.classroom_courses(id) on delete cascade,
  student_id uuid not null references auth.users(id) on delete cascade,
  attendance_date date not null default current_date,
  status text not null default 'present'
    check (status in ('present','absent','late','excused')),
  marked_by uuid not null references auth.users(id),
  created_at timestamptz not null default now(),
  constraint classroom_attendance_course_student_date_key
    unique (course_id, student_id, attendance_date)
);

create index if not exists classroom_attendance_course_date_idx
  on public.classroom_attendance(course_id, attendance_date);
create index if not exists classroom_attendance_student_date_idx
  on public.classroom_attendance(student_id, attendance_date);

alter table public.classroom_attendance enable row level security;

drop policy if exists "Students and class staff read attendance" on public.classroom_attendance;
create policy "Students and class staff read attendance"
  on public.classroom_attendance for select to authenticated
  using (
    student_id = (select auth.uid())
    or private.is_school_admin()
    or exists (
      select 1 from public.classroom_courses c
      where c.id = classroom_attendance.course_id
        and c.teacher_id = (select auth.uid())
    )
  );

drop policy if exists "Class teachers and admins mark attendance" on public.classroom_attendance;
create policy "Class teachers and admins mark attendance"
  on public.classroom_attendance for insert to authenticated
  with check (
    marked_by = (select auth.uid())
    and (
      private.is_school_admin()
      or exists (
        select 1 from public.classroom_courses c
        where c.id = classroom_attendance.course_id
          and c.teacher_id = (select auth.uid())
      )
    )
    and exists (
      select 1 from public.classroom_enrollments e
      where e.course_id = classroom_attendance.course_id
        and e.student_id = classroom_attendance.student_id
    )
  );

drop policy if exists "Class teachers and admins update attendance" on public.classroom_attendance;
create policy "Class teachers and admins update attendance"
  on public.classroom_attendance for update to authenticated
  using (
    private.is_school_admin()
    or exists (
      select 1 from public.classroom_courses c
      where c.id = classroom_attendance.course_id
        and c.teacher_id = (select auth.uid())
    )
  )
  with check (
    marked_by = (select auth.uid())
    and (
      private.is_school_admin()
      or exists (
        select 1 from public.classroom_courses c
        where c.id = classroom_attendance.course_id
          and c.teacher_id = (select auth.uid())
      )
    )
    and exists (
      select 1 from public.classroom_enrollments e
      where e.course_id = classroom_attendance.course_id
        and e.student_id = classroom_attendance.student_id
    )
  );

drop policy if exists "Class teachers and admins delete attendance" on public.classroom_attendance;
create policy "Class teachers and admins delete attendance"
  on public.classroom_attendance for delete to authenticated
  using (
    private.is_school_admin()
    or exists (
      select 1 from public.classroom_courses c
      where c.id = classroom_attendance.course_id
        and c.teacher_id = (select auth.uid())
    )
  );

grant select, insert, update, delete on public.classroom_attendance to authenticated;


-- Classroom assignment grading and student-visible feedback.
create table if not exists public.classroom_submission_reviews (
  assignment_id uuid not null references public.classroom_assignments(id) on delete cascade,
  student_id uuid not null references auth.users(id) on delete cascade,
  grader_id uuid not null references auth.users(id),
  score numeric(5,2) check (score is null or (score >= 0 and score <= 100)),
  feedback text not null default '',
  graded_at timestamptz not null default now(),
  constraint classroom_submission_reviews_assignment_student_key
    primary key (assignment_id, student_id),
  constraint classroom_submission_reviews_feedback_length
    check (char_length(feedback) <= 4000)
);

create index if not exists classroom_submission_reviews_student_idx
  on public.classroom_submission_reviews(student_id, graded_at desc);

alter table public.classroom_submission_reviews enable row level security;

drop policy if exists "Students read their own classroom feedback" on public.classroom_submission_reviews;
create policy "Students read their own classroom feedback"
  on public.classroom_submission_reviews for select to authenticated
  using (student_id = (select auth.uid()));

drop policy if exists "Course teachers and admins read reviews" on public.classroom_submission_reviews;
create policy "Course teachers and admins read reviews"
  on public.classroom_submission_reviews for select to authenticated
  using (
    private.is_school_admin()
    or exists (
      select 1
      from public.classroom_assignments a
      join public.classroom_courses c on c.id = a.course_id
      where a.id = classroom_submission_reviews.assignment_id
        and c.teacher_id = (select auth.uid())
    )
  );

drop policy if exists "Course teachers and admins create reviews" on public.classroom_submission_reviews;
create policy "Course teachers and admins create reviews"
  on public.classroom_submission_reviews for insert to authenticated
  with check (
    grader_id = (select auth.uid())
    and (
      private.is_school_admin()
      or exists (
        select 1
        from public.classroom_assignments a
        join public.classroom_courses c on c.id = a.course_id
        where a.id = classroom_submission_reviews.assignment_id
          and c.teacher_id = (select auth.uid())
      )
    )
    and exists (
      select 1
      from public.classroom_submissions s
      where s.assignment_id = classroom_submission_reviews.assignment_id
        and s.student_id = classroom_submission_reviews.student_id
    )
  );

drop policy if exists "Course teachers and admins update reviews" on public.classroom_submission_reviews;
create policy "Course teachers and admins update reviews"
  on public.classroom_submission_reviews for update to authenticated
  using (
    private.is_school_admin()
    or exists (
      select 1
      from public.classroom_assignments a
      join public.classroom_courses c on c.id = a.course_id
      where a.id = classroom_submission_reviews.assignment_id
        and c.teacher_id = (select auth.uid())
    )
  )
  with check (
    grader_id = (select auth.uid())
    and (
      private.is_school_admin()
      or exists (
        select 1
        from public.classroom_assignments a
        join public.classroom_courses c on c.id = a.course_id
        where a.id = classroom_submission_reviews.assignment_id
          and c.teacher_id = (select auth.uid())
      )
    )
    and exists (
      select 1
      from public.classroom_submissions s
      where s.assignment_id = classroom_submission_reviews.assignment_id
        and s.student_id = classroom_submission_reviews.student_id
    )
  );

drop policy if exists "Course teachers and admins delete reviews" on public.classroom_submission_reviews;
create policy "Course teachers and admins delete reviews"
  on public.classroom_submission_reviews for delete to authenticated
  using (
    private.is_school_admin()
    or exists (
      select 1
      from public.classroom_assignments a
      join public.classroom_courses c on c.id = a.course_id
      where a.id = classroom_submission_reviews.assignment_id
        and c.teacher_id = (select auth.uid())
    )
  );

grant select, insert, update, delete on public.classroom_submission_reviews to authenticated;
