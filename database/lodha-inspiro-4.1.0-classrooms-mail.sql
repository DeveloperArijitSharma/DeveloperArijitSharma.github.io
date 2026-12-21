-- Lodha Inspiro 4.1.0: class membership, classroom announcements and rich school mail.
begin;

alter table public.classroom_courses
  add column if not exists class_code text;
update public.classroom_courses
set class_code = upper(substr(replace(gen_random_uuid()::text, '-', ''), 1, 10))
where class_code is null or btrim(class_code) = '';
alter table public.classroom_courses
  alter column class_code set default upper(substr(replace(gen_random_uuid()::text, '-', ''), 1, 10)),
  alter column class_code set not null;
create unique index if not exists classroom_courses_class_code_uidx
  on public.classroom_courses(class_code);

create table if not exists public.classroom_enrollments (
  id uuid primary key default gen_random_uuid(),
  course_id uuid not null references public.classroom_courses(id) on delete cascade,
  student_id uuid not null references auth.users(id) on delete cascade,
  joined_at timestamptz not null default now(),
  unique(course_id, student_id)
);
create index if not exists classroom_enrollments_student_idx
  on public.classroom_enrollments(student_id, joined_at desc);
create index if not exists classroom_enrollments_course_idx
  on public.classroom_enrollments(course_id, joined_at);

create or replace function private.can_access_classroom_course(p_course_id uuid)
returns boolean
language sql stable security definer set search_path = ''
as $$
  select exists (
    select 1
    from public.classroom_courses c
    where c.id = p_course_id
      and (
        c.teacher_id = (select auth.uid())
        or (select private.is_school_admin())
        or exists (
          select 1 from public.classroom_enrollments e
          where e.course_id = c.id and e.student_id = (select auth.uid())
        )
      )
  );
$$;

create or replace function private.can_manage_classroom_course(p_course_id uuid)
returns boolean
language sql stable security definer set search_path = ''
as $$
  select exists (
    select 1 from public.classroom_courses c
    where c.id = p_course_id
      and (
        c.teacher_id = (select auth.uid())
        or (select private.is_school_admin())
      )
  );
$$;

create or replace function private.can_teacher_view_student(p_student_id uuid)
returns boolean
language sql stable security definer set search_path = ''
as $$
  select coalesce((select private.is_school_admin()), false)
    or exists (
      select 1
      from public.classroom_enrollments e
      join public.classroom_courses c on c.id = e.course_id
      where e.student_id = p_student_id
        and c.teacher_id = (select auth.uid())
    );
$$;

revoke all on function private.can_access_classroom_course(uuid) from public, anon;
revoke all on function private.can_manage_classroom_course(uuid) from public, anon;
revoke all on function private.can_teacher_view_student(uuid) from public, anon;
grant execute on function private.can_access_classroom_course(uuid) to authenticated;
grant execute on function private.can_manage_classroom_course(uuid) to authenticated;
grant execute on function private.can_teacher_view_student(uuid) to authenticated;

alter table public.classroom_enrollments enable row level security;
drop policy if exists "classroom students and teachers read enrollments" on public.classroom_enrollments;
create policy "classroom students and teachers read enrollments"
on public.classroom_enrollments for select to authenticated
using (
  student_id = (select auth.uid())
  or (select private.can_manage_classroom_course(course_id))
);
drop policy if exists "classroom students leave their own course" on public.classroom_enrollments;
create policy "classroom students leave their own course"
on public.classroom_enrollments for delete to authenticated
using (student_id = (select auth.uid()) or (select private.can_manage_classroom_course(course_id)));
grant select, delete on public.classroom_enrollments to authenticated;

drop policy if exists "Authenticated users can read courses" on public.classroom_courses;
drop policy if exists "Classroom members read their courses" on public.classroom_courses;
create policy "Classroom members read their courses"
on public.classroom_courses for select to authenticated
using ((select private.can_access_classroom_course(id)));
grant select on public.classroom_courses to authenticated;

drop policy if exists "Authenticated users can read assignments" on public.classroom_assignments;
drop policy if exists "Classroom members read assignments" on public.classroom_assignments;
create policy "Classroom members read assignments"
on public.classroom_assignments for select to authenticated
using ((select private.can_access_classroom_course(course_id)));

drop policy if exists "Students insert their submissions" on public.classroom_submissions;
create policy "Enrolled students insert their submissions"
on public.classroom_submissions for insert to authenticated
with check (
  student_id = (select auth.uid())
  and exists (
    select 1 from public.classroom_assignments a
    where a.id = classroom_submissions.assignment_id
      and (select private.can_access_classroom_course(a.course_id))
  )
);
drop policy if exists "Students update their submissions" on public.classroom_submissions;
create policy "Enrolled students update their submissions"
on public.classroom_submissions for update to authenticated
using (
  student_id = (select auth.uid())
  and exists (
    select 1 from public.classroom_assignments a
    where a.id = classroom_submissions.assignment_id
      and (select private.can_access_classroom_course(a.course_id))
  )
)
with check (
  student_id = (select auth.uid())
  and exists (
    select 1 from public.classroom_assignments a
    where a.id = classroom_submissions.assignment_id
      and (select private.can_access_classroom_course(a.course_id))
  )
);

create table if not exists public.classroom_announcements (
  id uuid primary key default gen_random_uuid(),
  course_id uuid not null references public.classroom_courses(id) on delete cascade,
  created_by uuid not null references auth.users(id) on delete cascade,
  title text not null check (char_length(title) between 1 and 140),
  body text not null check (char_length(body) between 1 and 5000),
  attachment_path text,
  attachment_name text,
  attachment_mime_type text,
  attachment_size_bytes bigint,
  created_at timestamptz not null default now()
);
create index if not exists classroom_announcements_course_created_idx
  on public.classroom_announcements(course_id, created_at desc);
alter table public.classroom_announcements enable row level security;
drop policy if exists "Classroom members read class announcements" on public.classroom_announcements;
create policy "Classroom members read class announcements"
on public.classroom_announcements for select to authenticated
using ((select private.can_access_classroom_course(course_id)));
drop policy if exists "Course teachers publish class announcements" on public.classroom_announcements;
create policy "Course teachers publish class announcements"
on public.classroom_announcements for insert to authenticated
with check (
  created_by = (select auth.uid())
  and (select private.can_manage_classroom_course(course_id))
);
drop policy if exists "Course teachers update class announcements" on public.classroom_announcements;
create policy "Course teachers update class announcements"
on public.classroom_announcements for update to authenticated
using (
  created_by = (select auth.uid())
  and (select private.can_manage_classroom_course(course_id))
)
with check (
  created_by = (select auth.uid())
  and (select private.can_manage_classroom_course(course_id))
);
drop policy if exists "Course teachers delete class announcements" on public.classroom_announcements;
create policy "Course teachers delete class announcements"
on public.classroom_announcements for delete to authenticated
using ((select private.can_manage_classroom_course(course_id)));
grant select, insert, update, delete on public.classroom_announcements to authenticated;

drop policy if exists "school profiles read own or admin" on public.school_profiles;
create policy "school profiles read own admin or classroom teacher"
on public.school_profiles for select to authenticated
using (
  user_id = (select auth.uid())
  or (select private.can_teacher_view_student(user_id))
);

alter table public.school_mail_messages
  add column if not exists body_html text,
  add column if not exists to_emails text[] not null default '{}'::text[],
  add column if not exists cc_emails text[] not null default '{}'::text[],
  add column if not exists bcc_emails text[] not null default '{}'::text[],
  add column if not exists message_group_id uuid,
  add column if not exists recipient_type text,
  add column if not exists attachments jsonb not null default '[]'::jsonb;
alter table public.school_mail_messages
  drop constraint if exists school_mail_messages_recipient_type_check;
alter table public.school_mail_messages
  add constraint school_mail_messages_recipient_type_check
  check (recipient_type is null or recipient_type in ('to','cc','bcc'));
create index if not exists school_mail_group_idx
  on public.school_mail_messages(message_group_id, created_at desc);

drop policy if exists "school profiles read own admin or classroom teacher" on public.school_profiles;
create policy "school profiles read own admin or classroom teacher"
on public.school_profiles for select to authenticated
using (
  user_id = (select auth.uid())
  or (select private.can_teacher_view_student(user_id))
);

drop policy if exists "file_manager_storage_select" on storage.objects;
create policy "file_manager_storage_select"
on storage.objects for select to authenticated
using (
  bucket_id = 'file-manager'
  and (
    (
      name like 'school/classrooms/%'
      and exists (
        select 1 from public.classroom_announcements ca
        where ca.attachment_path = objects.name
          and (select private.can_access_classroom_course(ca.course_id))
      )
    )
    or (name like 'school/%' and name not like 'school/classrooms/%')
    or (storage.foldername(name))[1] = (select auth.uid())::text
    or (
      name like 'mail/%'
      and exists (
        select 1 from public.school_mail_messages m
        where m.attachments @> jsonb_build_array(jsonb_build_object('path', objects.name))
          and (m.sender_id = (select auth.uid()) or m.recipient_id = (select auth.uid()))
      )
    )
  )
);

drop policy if exists "file_manager_storage_insert_mail_own" on storage.objects;
create policy "file_manager_storage_insert_mail_own"
on storage.objects for insert to authenticated
with check (
  bucket_id = 'file-manager'
  and name like 'mail/%'
  and (storage.foldername(name))[2] = (select auth.uid())::text
);
drop policy if exists "file_manager_storage_delete_mail_own" on storage.objects;
create policy "file_manager_storage_delete_mail_own"
on storage.objects for delete to authenticated
using (
  bucket_id = 'file-manager'
  and name like 'mail/%'
  and (storage.foldername(name))[2] = (select auth.uid())::text
);

create or replace function public.join_classroom_by_code(p_join_code text)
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
  if coalesce(btrim(p_join_code), '') = '' then
    raise exception 'Enter a classroom code.' using errcode = '22023';
  end if;

  select c.id into v_course_id
  from public.classroom_courses c
  where upper(c.class_code) = upper(btrim(p_join_code))
  limit 1;

  if v_course_id is null then
    raise exception 'That classroom code was not found. Check it with your teacher.' using errcode = 'P0002';
  end if;

  insert into public.classroom_enrollments(course_id, student_id)
  values (v_course_id, (select auth.uid()))
  on conflict (course_id, student_id) do nothing;

  return query
  select c.id, c.name, c.section, c.teacher_id
  from public.classroom_courses c where c.id = v_course_id;
end;
$$;
revoke all on function public.join_classroom_by_code(text) from public, anon;
grant execute on function public.join_classroom_by_code(text) to authenticated;

commit;


-- Expose only the student names in an accessible class roster (not email addresses).
create or replace function public.get_classroom_roster(p_course_id uuid)
returns table(student_id uuid, display_name text)
language plpgsql
security definer
set search_path = ''
as $$
begin
  if (select auth.uid()) is null then
    raise exception 'Sign in to view a classroom roster.' using errcode = '42501';
  end if;
  if not (select private.can_access_classroom_course(p_course_id)) then
    raise exception 'You are not a member of this classroom.' using errcode = '42501';
  end if;
  return query
    select e.student_id, coalesce(sp.display_name, 'Student')::text
    from public.classroom_enrollments e
    join public.school_profiles sp on sp.user_id = e.student_id
    where e.course_id = p_course_id
    order by sp.display_name;
end;
$$;
revoke all on function public.get_classroom_roster(uuid) from public, anon;
grant execute on function public.get_classroom_roster(uuid) to authenticated;

-- Keep the API entry points SECURITY INVOKER; privileged operations live in the private schema.
create or replace function private.get_classroom_roster(p_course_id uuid)
returns table(student_id uuid, display_name text)
language plpgsql
security definer
set search_path = ''
as $$
begin
  if (select auth.uid()) is null then
    raise exception 'Sign in to view a classroom roster.' using errcode = '42501';
  end if;
  if not (select private.can_access_classroom_course(p_course_id)) then
    raise exception 'You are not a member of this classroom.' using errcode = '42501';
  end if;
  return query
    select e.student_id, coalesce(sp.display_name, 'Student')::text
    from public.classroom_enrollments e
    join public.school_profiles sp on sp.user_id = e.student_id
    where e.course_id = p_course_id
    order by sp.display_name;
end;
$$;
revoke all on function private.get_classroom_roster(uuid) from public, anon;
grant usage on schema private to authenticated;
grant execute on function private.get_classroom_roster(uuid) to authenticated;

create or replace function private.join_classroom_by_code(p_join_code text)
returns table(course_id uuid, course_name text, section text, teacher_id uuid)
language plpgsql
security definer
set search_path = ''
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
  if coalesce(btrim(p_join_code), '') = '' then
    raise exception 'Enter a classroom code.' using errcode = '22023';
  end if;
  select c.id into v_course_id
  from public.classroom_courses c
  where upper(c.class_code) = upper(btrim(p_join_code))
  limit 1;
  if v_course_id is null then
    raise exception 'That classroom code was not found. Check it with your teacher.' using errcode = 'P0002';
  end if;
  insert into public.classroom_enrollments(course_id, student_id)
  values (v_course_id, (select auth.uid()))
  on conflict (course_id, student_id) do nothing;
  return query
    select c.id, c.name, c.section, c.teacher_id
    from public.classroom_courses c where c.id = v_course_id;
end;
$$;
revoke all on function private.join_classroom_by_code(text) from public, anon;
grant execute on function private.join_classroom_by_code(text) to authenticated;

drop function if exists public.get_classroom_roster(uuid);
create function public.get_classroom_roster(p_course_id uuid)
returns table(student_id uuid, display_name text)
language sql
security invoker
set search_path = ''
as $$
  select * from private.get_classroom_roster(p_course_id);
$$;
revoke all on function public.get_classroom_roster(uuid) from public, anon;
grant execute on function public.get_classroom_roster(uuid) to authenticated;

drop function if exists public.join_classroom_by_code(text);
create function public.join_classroom_by_code(p_join_code text)
returns table(course_id uuid, course_name text, section text, teacher_id uuid)
language sql
security invoker
set search_path = ''
as $$
  select * from private.join_classroom_by_code(p_join_code);
$$;
revoke all on function public.join_classroom_by_code(text) from public, anon;
grant execute on function public.join_classroom_by_code(text) to authenticated;

-- Give verified school administrators the same classroom assignment management ability.
drop policy if exists "Teachers create assignments in their courses" on public.classroom_assignments;
create policy "Teachers and admins create classroom assignments"
on public.classroom_assignments for insert to authenticated
with check (
  coalesce((select private.current_school_role()), 'student') in ('teacher','coordinator','admin')
  and (select private.can_manage_classroom_course(course_id))
);

drop policy if exists "Teachers update assignments in their courses" on public.classroom_assignments;
create policy "Teachers and admins update classroom assignments"
on public.classroom_assignments for update to authenticated
using (
  coalesce((select private.current_school_role()), 'student') in ('teacher','coordinator','admin')
  and (select private.can_manage_classroom_course(course_id))
)
with check (
  coalesce((select private.current_school_role()), 'student') in ('teacher','coordinator','admin')
  and (select private.can_manage_classroom_course(course_id))
);

drop policy if exists "Teachers delete assignments in their courses" on public.classroom_assignments;
create policy "Teachers and admins delete classroom assignments"
on public.classroom_assignments for delete to authenticated
using (
  coalesce((select private.current_school_role()), 'student') in ('teacher','coordinator','admin')
  and (select private.can_manage_classroom_course(course_id))
);

-- Allow verified school administrators to manage any classroom in their school.
drop policy if exists "Teachers update their courses" on public.classroom_courses;
create policy "Teachers and admins update classroom courses"
on public.classroom_courses for update to authenticated
using (
  coalesce((select private.current_school_role()), 'student') in ('teacher','coordinator','admin')
  and (select private.can_manage_classroom_course(id))
)
with check (
  coalesce((select private.current_school_role()), 'student') in ('teacher','coordinator','admin')
  and (select private.can_manage_classroom_course(id))
);

drop policy if exists "Teachers delete their courses" on public.classroom_courses;
create policy "Teachers and admins delete classroom courses"
on public.classroom_courses for delete to authenticated
using (
  coalesce((select private.current_school_role()), 'student') in ('teacher','coordinator','admin')
  and (select private.can_manage_classroom_course(id))
);

drop policy if exists "Students and course teachers read submissions" on public.classroom_submissions;
create policy "Classroom teachers and admins read submissions"
on public.classroom_submissions for select to authenticated
using (
  student_id = (select auth.uid())
  or exists (
    select 1
    from public.classroom_assignments a
    where a.id = classroom_submissions.assignment_id
      and (select private.can_manage_classroom_course(a.course_id))
  )
);

-- 4.2.0: qualify the classroom enrollment conflict target.
-- The function returns a TABLE column named course_id; ON CONFLICT (course_id,...)
-- therefore conflicts with the PL/pgSQL output parameter name.
create or replace function private.join_classroom_by_code(p_join_code text)
returns table(course_id uuid, course_name text, section text, teacher_id uuid)
language plpgsql
security definer
set search_path = ''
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
language sql
security invoker
set search_path = ''
as $$
  select * from private.join_classroom_by_code(p_join_code);
$$;
revoke all on function public.join_classroom_by_code(text) from public, anon;
grant execute on function public.join_classroom_by_code(text) to authenticated;
