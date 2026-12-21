-- Lodha Inspiro 4.2.0: fix ambiguous course_id in student join RPC.
create or replace function private.join_classroom_by_code(p_join_code text)
returns table(course_id uuid, course_name text, section text, teacher_id uuid)
language plpgsql security definer set search_path = ''
as $$
declare
  v_course_id uuid;
begin
  if (select auth.uid()) is null then
    raise exception 'Sign in to join a classroom.' using errcode = '42501';
  end if;
  if coalesce((select private.current_school_role()), 'student') <> 'student' then
    raise exception 'Only student accounts can join a classroom using a class code.' using errcode = '42501';
  end if;
  if coalesce(pg_catalog.btrim(p_join_code), '') = '' then
    raise exception 'Enter a classroom code.' using errcode = '22023';
  end if;
  select c.id into v_course_id
  from public.classroom_courses as c
  where pg_catalog.upper(c.class_code) = pg_catalog.upper(pg_catalog.btrim(p_join_code))
  limit 1;
  if v_course_id is null then
    raise exception 'That classroom code was not found. Check it with your teacher.' using errcode = 'P0002';
  end if;
  insert into public.classroom_enrollments as enrollment(course_id, student_id)
  values (v_course_id, (select auth.uid()))
  on conflict on constraint classroom_enrollments_course_id_student_id_key do nothing;
  return query
  select c.id, c.name, c.section, c.teacher_id
  from public.classroom_courses as c
  where c.id = v_course_id;
end;
$$;
revoke all on function private.join_classroom_by_code(text) from public, anon;
grant usage on schema private to authenticated;
grant execute on function private.join_classroom_by_code(text) to authenticated;
create or replace function public.join_classroom_by_code(p_join_code text)
returns table(course_id uuid, course_name text, section text, teacher_id uuid)
language sql security invoker set search_path = ''
as $$
  select * from private.join_classroom_by_code(p_join_code);
$$;
revoke all on function public.join_classroom_by_code(text) from public, anon;
grant execute on function public.join_classroom_by_code(text) to authenticated;
