-- Lodha Inspiro 8.0.0 foundation: persistent notifications and resilient classroom feedback.
-- Apply after the existing 4.x classroom/auth migrations and the 6.0.0 Tasks/Calendar migrations.
begin;

create table if not exists public.classroom_submission_reviews (
  assignment_id uuid not null references public.classroom_assignments(id) on delete cascade,
  student_id uuid not null references auth.users(id) on delete cascade,
  grader_id uuid not null references auth.users(id),
  score numeric(5,2) check (score is null or (score >= 0 and score <= 100)),
  feedback text not null default '',
  graded_at timestamptz not null default now(),
  constraint classroom_submission_reviews_assignment_student_key primary key (assignment_id, student_id),
  constraint classroom_submission_reviews_feedback_length check (char_length(feedback) <= 4000)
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
      select 1 from public.classroom_assignments a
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
        select 1 from public.classroom_assignments a
        join public.classroom_courses c on c.id = a.course_id
        where a.id = classroom_submission_reviews.assignment_id
          and c.teacher_id = (select auth.uid())
      )
    )
    and exists (
      select 1 from public.classroom_submissions s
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
      select 1 from public.classroom_assignments a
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
        select 1 from public.classroom_assignments a
        join public.classroom_courses c on c.id = a.course_id
        where a.id = classroom_submission_reviews.assignment_id
          and c.teacher_id = (select auth.uid())
      )
    )
    and exists (
      select 1 from public.classroom_submissions s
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
      select 1 from public.classroom_assignments a
      join public.classroom_courses c on c.id = a.course_id
      where a.id = classroom_submission_reviews.assignment_id
        and c.teacher_id = (select auth.uid())
    )
  );
grant select, insert, update, delete on public.classroom_submission_reviews to authenticated;

create table if not exists public.inspiro_notifications (
  id uuid primary key default gen_random_uuid(),
  recipient_id uuid not null references auth.users(id) on delete cascade,
  actor_id uuid references auth.users(id) on delete set null,
  notification_type text not null default 'general' check (
    notification_type in ('classroom_assignment','classroom_announcement','classroom_feedback','general')
  ),
  title text not null check (char_length(title) between 1 and 180),
  body text not null default '' check (char_length(body) <= 2000),
  target_page text not null default 'overview' check (
    target_page in ('overview','classwork','tasks','files','calendar','messages','announcements','mail')
  ),
  entity_id text,
  metadata jsonb not null default '{}'::jsonb check (jsonb_typeof(metadata) = 'object'),
  read_at timestamptz,
  archived_at timestamptz,
  created_at timestamptz not null default now()
);
create index if not exists inspiro_notifications_recipient_created_idx
  on public.inspiro_notifications(recipient_id, created_at desc);
create index if not exists inspiro_notifications_unread_idx
  on public.inspiro_notifications(recipient_id, created_at desc) where read_at is null;

alter table public.inspiro_notifications enable row level security;
drop policy if exists "Users read their own Inspiro notifications" on public.inspiro_notifications;
create policy "Users read their own Inspiro notifications"
  on public.inspiro_notifications for select to authenticated
  using (recipient_id = (select auth.uid()));
drop policy if exists "Users mark their own Inspiro notifications read" on public.inspiro_notifications;
create policy "Users mark their own Inspiro notifications read"
  on public.inspiro_notifications for update to authenticated
  using (recipient_id = (select auth.uid()))
  with check (recipient_id = (select auth.uid()));
grant select, update on public.inspiro_notifications to authenticated;
revoke insert, delete on public.inspiro_notifications from anon, authenticated;

create or replace function public.inspiro_protect_notification_content()
returns trigger language plpgsql security definer set search_path = ''
as $$
begin
  if new.id is distinct from old.id
     or new.recipient_id is distinct from old.recipient_id
     or new.actor_id is distinct from old.actor_id
     or new.notification_type is distinct from old.notification_type
     or new.title is distinct from old.title
     or new.body is distinct from old.body
     or new.target_page is distinct from old.target_page
     or new.entity_id is distinct from old.entity_id
     or new.metadata is distinct from old.metadata
     or new.created_at is distinct from old.created_at
     or (new.archived_at is distinct from old.archived_at and (old.archived_at is not null or new.archived_at is null)) then
    raise exception 'Notification content is read-only.';
  end if;
  if old.read_at is not null and new.read_at is null then
    raise exception 'A notification cannot be marked unread again.';
  end if;
  return new;
end;
$$;
drop trigger if exists inspiro_notifications_protect_content on public.inspiro_notifications;
create trigger inspiro_notifications_protect_content
before update on public.inspiro_notifications
for each row execute function public.inspiro_protect_notification_content();

create or replace function public.inspiro_notify_classroom_submission_review()
returns trigger language plpgsql security definer set search_path = ''
as $$
declare
  v_assignment_title text;
  v_body text;
begin
  if tg_op = 'UPDATE'
     and new.score is not distinct from old.score
     and new.feedback is not distinct from old.feedback then
    return new;
  end if;
  if new.student_id is not null and new.student_id is distinct from new.grader_id then
    select a.title into v_assignment_title
    from public.classroom_assignments a where a.id = new.assignment_id;
    v_body := case when new.score is null then 'Your teacher has returned feedback.'
                   else 'Your score: ' || trim(to_char(new.score, 'FM999990D00')) || ' / 100.' end;
    if coalesce(new.feedback, '') <> '' then
      v_body := v_body || ' ' || left(new.feedback, 1500);
    end if;
    insert into public.inspiro_notifications(recipient_id, actor_id, notification_type, title, body, target_page, entity_id, metadata)
    values (new.student_id, new.grader_id, 'classroom_feedback',
      'Your assignment has been reviewed',
      coalesce(v_assignment_title, 'Classroom assignment') || ' — ' || v_body,
      'classwork', new.assignment_id::text,
      jsonb_build_object('assignment_id', new.assignment_id, 'score', new.score));
  end if;
  return new;
end;
$$;

create or replace function public.inspiro_notify_classroom_assignment()
returns trigger language plpgsql security definer set search_path = ''
as $$
declare
  v_teacher uuid;
  v_course_name text;
begin
  select c.teacher_id, c.name into v_teacher, v_course_name
  from public.classroom_courses c where c.id = new.course_id;
  insert into public.inspiro_notifications(recipient_id, actor_id, notification_type, title, body, target_page, entity_id, metadata)
  select e.student_id, v_teacher, 'classroom_assignment',
    'New classroom assignment',
    coalesce(v_course_name, 'Your class') || ': ' || new.title,
    'classwork', new.id::text,
    jsonb_build_object('course_id', new.course_id, 'assignment_id', new.id)
  from public.classroom_enrollments e
  where e.course_id = new.course_id
    and e.student_id is distinct from v_teacher;
  return new;
end;
$$;

create or replace function public.inspiro_notify_classroom_announcement()
returns trigger language plpgsql security definer set search_path = ''
as $$
declare
  v_course_name text;
begin
  select c.name into v_course_name from public.classroom_courses c where c.id = new.course_id;
  insert into public.inspiro_notifications(recipient_id, actor_id, notification_type, title, body, target_page, entity_id, metadata)
  select e.student_id, new.created_by, 'classroom_announcement',
    new.title,
    coalesce(v_course_name, 'Your class') || ': ' || left(new.body, 1700),
    'classwork', new.id::text,
    jsonb_build_object('course_id', new.course_id, 'announcement_id', new.id)
  from public.classroom_enrollments e
  where e.course_id = new.course_id
    and e.student_id is distinct from new.created_by;
  return new;
end;
$$;

drop trigger if exists inspiro_notify_classroom_submission_review on public.classroom_submission_reviews;
create trigger inspiro_notify_classroom_submission_review
after insert or update of score, feedback on public.classroom_submission_reviews
for each row execute function public.inspiro_notify_classroom_submission_review();
drop trigger if exists inspiro_notify_classroom_assignment on public.classroom_assignments;
create trigger inspiro_notify_classroom_assignment after insert on public.classroom_assignments
for each row execute function public.inspiro_notify_classroom_assignment();
drop trigger if exists inspiro_notify_classroom_announcement on public.classroom_announcements;
create trigger inspiro_notify_classroom_announcement after insert on public.classroom_announcements
for each row execute function public.inspiro_notify_classroom_announcement();

revoke all on function public.inspiro_protect_notification_content() from public, anon, authenticated;
revoke all on function public.inspiro_notify_classroom_submission_review() from public, anon, authenticated;
revoke all on function public.inspiro_notify_classroom_assignment() from public, anon, authenticated;
revoke all on function public.inspiro_notify_classroom_announcement() from public, anon, authenticated;

do $$
begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime')
     and not exists (
       select 1 from pg_publication_tables
       where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'inspiro_notifications'
     ) then
    execute 'alter publication supabase_realtime add table public.inspiro_notifications';
  end if;
end;
$$;

commit;
