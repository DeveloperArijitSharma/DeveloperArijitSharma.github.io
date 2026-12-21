-- Lodha Inspiro 4.0.0 teacher-owned classwork workflow smoke test.
-- Run from a database-admin SQL session. Entire test is rolled back.

begin;
set local role authenticated;

do $$
declare
  v_admin constant uuid := 'bded01ea-905a-4d58-8578-c7baeb2747a1';
  v_teacher constant uuid := '3668d980-d8bf-4f26-a7a6-a0f82d1bbf2f';
  v_student constant uuid := 'f973b985-4cdc-427e-ad4f-0cc91fa96feb';
  v_other_student constant uuid := 'c8059c77-4a9b-4d89-b480-65415c5d531f';
  v_course uuid;
  v_assignment uuid;
  v_submission_count integer;
  v_denied boolean := false;
begin
  perform set_config('request.jwt.claim.sub',v_admin::text,true);
  perform public.admin_upsert_school_staff(
    'aryan@lws.com','teacher','Science Teacher',array['Science']::text[]
  );

  perform set_config('request.jwt.claim.sub',v_teacher::text,true);
  if private.current_school_role() <> 'teacher' then
    raise exception 'Teacher role assignment failed.';
  end if;

  insert into public.classroom_courses(teacher_id,name,section,description)
  values(v_teacher,'4.0.0 regression course','QA','Transactional classwork smoke test')
  returning id into v_course;

  insert into public.classroom_assignments(course_id,title,description,due_at)
  values(v_course,'4.0.0 regression assignment','Temporary test assignment',now()+interval '1 day')
  returning id into v_assignment;

  perform set_config('request.jwt.claim.sub',v_student::text,true);
  if not exists(select 1 from public.classroom_assignments where id=v_assignment) then
    raise exception 'Student could not read a published assignment.';
  end if;

  insert into public.classroom_submissions(assignment_id,student_id,text,submitted_at)
  values(v_assignment,v_student,'Temporary student answer',now());

  perform set_config('request.jwt.claim.sub',v_teacher::text,true);
  select count(*) into v_submission_count
  from public.classroom_submissions
  where assignment_id=v_assignment and student_id=v_student;
  if v_submission_count <> 1 then
    raise exception 'Course teacher could not read the student submission.';
  end if;

  perform set_config('request.jwt.claim.sub',v_other_student::text,true);
  select count(*) into v_submission_count
  from public.classroom_submissions
  where assignment_id=v_assignment;
  if v_submission_count <> 0 then
    raise exception 'An unrelated student could read another student response.';
  end if;

  begin
    insert into public.classroom_courses(teacher_id,name)
    values(v_other_student,'Unauthorized test course');
    raise exception 'A student unexpectedly created a classroom course.';
  exception when insufficient_privilege then
    null;
  end;

  begin
    insert into public.classroom_submissions(assignment_id,student_id,text)
    values(v_assignment,v_student,'Impersonated submission');
    raise exception 'A student unexpectedly inserted another student response.';
  exception when insufficient_privilege then
    null;
  end;
end
$$;

rollback;
