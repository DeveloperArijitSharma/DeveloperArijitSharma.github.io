
-- Lodha Inspiro v3 feature migration
-- Apply AFTER the existing notebook, classroom and file-manager base migrations.
-- Review this migration in the Supabase SQL Editor before applying.

create extension if not exists pgcrypto;

-- Public school directory profile. Email is visible only to authenticated workspace users.
create table if not exists public.school_profiles (
  user_id uuid primary key references auth.users(id) on delete cascade,
  email text unique not null,
  display_name text not null default 'Student',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
alter table public.school_profiles enable row level security;
drop policy if exists "school profiles visible to authenticated users" on public.school_profiles;
drop policy if exists "users and admins view school profiles" on public.school_profiles;
create policy "users and admins view school profiles"
  on public.school_profiles for select to authenticated
  using (user_id = (select auth.uid()));
drop policy if exists "users update their own school profile" on public.school_profiles;
create policy "users update their own school profile"
  on public.school_profiles for update to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());

create or replace function public.sync_school_profile()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.school_profiles(user_id,email,display_name)
  values (
    new.id,
    coalesce(new.email,''),
    coalesce(new.raw_user_meta_data->>'username',new.raw_user_meta_data->>'name',split_part(coalesce(new.email,''),'@',1),'Student')
  )
  on conflict (user_id) do update set
    email = excluded.email,
    display_name = excluded.display_name,
    updated_at = now();
  return new;
end;
$$;
drop trigger if exists on_auth_user_school_profile on auth.users;
create trigger on_auth_user_school_profile
  after insert or update of email, raw_user_meta_data on auth.users
  for each row execute function public.sync_school_profile();

insert into public.school_profiles(user_id,email,display_name)
select id,coalesce(email,''),coalesce(raw_user_meta_data->>'username',raw_user_meta_data->>'name',split_part(coalesce(email,''),'@',1),'Student')
from auth.users
on conflict (user_id) do update set email=excluded.email,display_name=excluded.display_name,updated_at=now();

-- Roles are assigned by a trusted administrator, never by the signed-in user.
create table if not exists public.school_user_roles (
  user_id uuid primary key references auth.users(id) on delete cascade,
  role text not null default 'student' check (role in ('student','teacher','staff','admin','coordinator','counselor','librarian','office')),
  assigned_by uuid references auth.users(id) on delete set null,
  updated_at timestamptz not null default now()
);
insert into public.school_user_roles(user_id,role)
select id,'student' from auth.users
on conflict(user_id) do nothing;
 
alter table public.school_user_roles drop constraint if exists school_user_roles_role_check;
alter table public.school_user_roles
  add constraint school_user_roles_role_check
  check (role in ('student','teacher','staff','admin','coordinator','counselor','librarian','office'));


create or replace function public.current_school_role()
returns text
language sql
stable
security definer
set search_path = public
as $$
  select coalesce((select role from public.school_user_roles where user_id = auth.uid()),'student');
$$;
create or replace function public.is_school_staff()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select public.current_school_role() in ('teacher','staff','admin','coordinator','counselor','librarian','office');
$$;
create or replace function public.is_school_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select public.current_school_role() = 'admin';
$$;

drop policy if exists "users and admins view school profiles" on public.school_profiles;
create policy "users and admins view school profiles"
  on public.school_profiles for select to authenticated
  using (user_id = (select auth.uid()) or public.is_school_admin());

alter table public.school_user_roles enable row level security;
drop policy if exists "users view their own role or admins view all roles" on public.school_user_roles;
create policy "users view their own role or admins view all roles"
  on public.school_user_roles for select to authenticated
  using (user_id = auth.uid() or public.is_school_admin());
drop policy if exists "admins manage school roles" on public.school_user_roles;
create policy "admins manage school roles"
  on public.school_user_roles for all to authenticated
  using (public.is_school_admin()) with check (public.is_school_admin());

-- School staff directory and announcements.
create table if not exists public.school_staff_directory (
  user_id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null,
  role_title text not null,
  subjects text[] not null default '{}',
  updated_at timestamptz not null default now()
);
alter table public.school_staff_directory enable row level security;
drop policy if exists "school staff directory visible to authenticated users" on public.school_staff_directory;
create policy "school staff directory visible to authenticated users"
  on public.school_staff_directory for select to authenticated using (true);
drop policy if exists "admins manage school staff directory" on public.school_staff_directory;
create policy "admins manage school staff directory"
  on public.school_staff_directory for all to authenticated
  using (public.is_school_admin()) with check (public.is_school_admin());

create table if not exists public.school_announcements (
  id uuid primary key default gen_random_uuid(),
  title text not null check (char_length(title) between 1 and 120),
  body text not null check (char_length(body) between 1 and 3000),
  created_by uuid not null references auth.users(id) on delete restrict,
  created_at timestamptz not null default now()
);
alter table public.school_announcements enable row level security;
drop policy if exists "authenticated users read school announcements" on public.school_announcements;
create policy "authenticated users read school announcements"
  on public.school_announcements for select to authenticated using (true);
drop policy if exists "staff publish school announcements" on public.school_announcements;
create policy "staff publish school announcements"
  on public.school_announcements for insert to authenticated
  with check (created_by = auth.uid() and public.is_school_staff());
drop policy if exists "staff update school announcements" on public.school_announcements;
create policy "staff update school announcements"
  on public.school_announcements for update to authenticated
  using (public.is_school_staff()) with check (public.is_school_staff());
drop policy if exists "admins delete school announcements" on public.school_announcements;
create policy "admins delete school announcements"
  on public.school_announcements for delete to authenticated using (public.is_school_admin());

-- Student reminders.
create table if not exists public.student_reminders (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references auth.users(id) on delete cascade,
  title text not null check (char_length(title) between 1 and 120),
  note text not null default '',
  due_at timestamptz not null,
  completed boolean not null default false,
  notification_sent boolean not null default false,
  created_at timestamptz not null default now()
);
create index if not exists student_reminders_owner_due_idx on public.student_reminders(owner_id,due_at);
alter table public.student_reminders enable row level security;
drop policy if exists "students manage their reminders" on public.student_reminders;
create policy "students manage their reminders"
  on public.student_reminders for all to authenticated
  using (owner_id = auth.uid()) with check (owner_id = auth.uid());

-- Groq-generated mock tests. Answers are visible only to the owning student.
create table if not exists public.ai_mock_tests (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references auth.users(id) on delete cascade,
  title text not null,
  subject text not null,
  topic text not null,
  frequency text not null check (frequency in ('daily','weekly','monthly')),
  difficulty text not null default 'mixed',
  questions jsonb not null default '[]'::jsonb,
  answers jsonb not null default '{}'::jsonb,
  score integer,
  completed_at timestamptz,
  created_at timestamptz not null default now(),
  check (score is null or score >= 0)
);
create index if not exists ai_mock_tests_owner_created_idx on public.ai_mock_tests(owner_id,created_at desc);
alter table public.ai_mock_tests enable row level security;
drop policy if exists "students manage their own mock tests" on public.ai_mock_tests;
create policy "students manage their own mock tests"
  on public.ai_mock_tests for all to authenticated
  using (owner_id = auth.uid()) with check (owner_id = auth.uid());

-- Parent / guardian linking uses an expiring one-time invite token.
create table if not exists public.parent_link_invites (
  token text primary key,
  student_id uuid not null references auth.users(id) on delete cascade,
  expires_at timestamptz not null,
  claimed_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now()
);
create table if not exists public.parent_guardians (
  student_id uuid not null references auth.users(id) on delete cascade,
  guardian_id uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key(student_id,guardian_id),
  check(student_id <> guardian_id)
);
alter table public.parent_link_invites enable row level security;
alter table public.parent_guardians enable row level security;
drop policy if exists "students view their parent invites" on public.parent_link_invites;
create policy "students view their parent invites"
  on public.parent_link_invites for select to authenticated using (student_id = auth.uid());
drop policy if exists "linked users view parent guardian links" on public.parent_guardians;
create policy "linked users view parent guardian links"
  on public.parent_guardians for select to authenticated
  using (student_id = auth.uid() or guardian_id = auth.uid());
drop policy if exists "students unlink guardians" on public.parent_guardians;
create policy "students unlink guardians"
  on public.parent_guardians for delete to authenticated using (student_id = auth.uid());

create or replace function public.create_parent_invite()
returns text
language plpgsql
security definer
set search_path = public
as $$
declare v_token text;
begin
  if auth.uid() is null then raise exception 'Sign in first.'; end if;
  v_token := upper(encode(extensions.gen_random_bytes(12),'hex'));
  insert into public.parent_link_invites(token,student_id,expires_at)
  values(v_token,auth.uid(),now()+interval '48 hours');
  return v_token;
end;
$$;

create or replace function public.accept_parent_invite(p_code text)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare v_student uuid;
begin
  if auth.uid() is null then raise exception 'Sign in first.'; end if;
  select student_id into v_student
  from public.parent_link_invites
  where token = upper(trim(p_code)) and expires_at > now() and claimed_by is null
  for update;
  if v_student is null then raise exception 'This invite code is invalid, expired, or already used.'; end if;
  if v_student = auth.uid() then raise exception 'Use a different account for the guardian.'; end if;
  update public.parent_link_invites set claimed_by=auth.uid() where token=upper(trim(p_code));
  insert into public.parent_guardians(student_id,guardian_id)
  values(v_student,auth.uid()) on conflict do nothing;
end;
$$;

create or replace function public.get_guardian_overview()
returns table(
  student_id uuid,
  display_name text,
  notebook_count bigint,
  file_count bigint,
  test_count bigint,
  average_score numeric,
  completed_reminders bigint
)
language plpgsql
stable
security definer
set search_path = public
as $$
begin
  if auth.uid() is null then raise exception 'Sign in first.'; end if;
  return query
  select pg.student_id,
         coalesce(sp.display_name,'Student'),
         coalesce((select count(*) from public.notebooks n where n.owner_id=pg.student_id),0),
         coalesce((select count(*) from public.file_manager_files f where f.owner_id=pg.student_id),0),
         coalesce((select count(*) from public.ai_mock_tests t where t.owner_id=pg.student_id and t.completed_at is not null),0),
         (select avg(100.0*t.score/nullif(jsonb_array_length(t.questions),0)) from public.ai_mock_tests t where t.owner_id=pg.student_id and t.completed_at is not null),
         coalesce((select count(*) from public.student_reminders r where r.owner_id=pg.student_id and r.completed),0)
  from public.parent_guardians pg
  left join public.school_profiles sp on sp.user_id=pg.student_id
  where pg.guardian_id=auth.uid();
end;
$$;

-- Two-person WebRTC call rooms. Realtime broadcasts carry SDP and ICE signalling.
create table if not exists public.call_rooms (
  id uuid primary key default gen_random_uuid(),
  code text unique not null,
  created_by uuid not null references auth.users(id) on delete cascade,
  status text not null default 'active' check (status in ('active','ended')),
  created_at timestamptz not null default now(),
  expires_at timestamptz not null default now()+interval '30 minutes'
);
create table if not exists public.call_room_members (
  room_id uuid not null references public.call_rooms(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  joined_at timestamptz not null default now(),
  primary key(room_id,user_id)
);
create index if not exists call_room_members_user_idx on public.call_room_members(user_id,room_id);
alter table public.call_rooms enable row level security;
alter table public.call_room_members enable row level security;

create or replace function public.is_call_room_member(p_room uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists(select 1 from public.call_room_members m where m.room_id=p_room and m.user_id=auth.uid());
$$;
create or replace function public.can_access_call_topic(p_topic text)
returns boolean
language plpgsql
stable
security definer
set search_path = public
as $$
declare v_room uuid;
begin
  if p_topic is null or p_topic !~ '^call-room:[0-9a-fA-F-]{36}$' then return false; end if;
  begin v_room := substring(p_topic from 11)::uuid;
  exception when others then return false;
  end;
  return public.is_call_room_member(v_room);
end;
$$;
drop policy if exists "call participants read their rooms" on public.call_rooms;
create policy "call participants read their rooms"
  on public.call_rooms for select to authenticated using (public.is_call_room_member(id));
drop policy if exists "call participants view room members" on public.call_room_members;
create policy "call participants view room members"
  on public.call_room_members for select to authenticated using (public.is_call_room_member(room_id));

create or replace function public.create_call_room()
returns text
language plpgsql
security definer
set search_path = public
as $$
declare v_id uuid; v_code text;
begin
  if auth.uid() is null then raise exception 'Sign in first.'; end if;
  v_code := upper(encode(extensions.gen_random_bytes(5),'hex'));
  insert into public.call_rooms(code,created_by) values(v_code,auth.uid()) returning id into v_id;
  insert into public.call_room_members(room_id,user_id) values(v_id,auth.uid());
  return v_code;
end;
$$;

create or replace function public.join_call_room(p_code text)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare v_id uuid; v_expires timestamptz; v_status text; v_count integer;
begin
  if auth.uid() is null then raise exception 'Sign in first.'; end if;
  select id,expires_at,status into v_id,v_expires,v_status
  from public.call_rooms where code=upper(trim(p_code)) for update;
  if v_id is null or v_expires <= now() or v_status <> 'active' then raise exception 'This call room is invalid, expired, or closed.'; end if;
  perform pg_advisory_xact_lock(hashtextextended(v_id::text,0));
  if exists(select 1 from public.call_room_members where room_id=v_id and user_id=auth.uid()) then return v_id; end if;
  select count(*) into v_count from public.call_room_members where room_id=v_id;
  if v_count >= 2 then raise exception 'This call already has two participants.'; end if;
  insert into public.call_room_members(room_id,user_id) values(v_id,auth.uid());
  return v_id;
end;
$$;

create or replace function public.end_call_room(p_room uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  if auth.uid() is null or not public.is_call_room_member(p_room) then raise exception 'You are not a participant in this call.'; end if;
  update public.call_rooms set status='ended' where id=p_room;
end;
$$;

-- Realtime Broadcast is restricted to authenticated users who joined that room.
drop policy if exists "call room members receive realtime broadcasts" on realtime.messages;
create policy "call room members receive realtime broadcasts"
  on realtime.messages for select to authenticated
  using (extension = 'broadcast' and public.can_access_call_topic(realtime.topic()));
drop policy if exists "call room members send realtime broadcasts" on realtime.messages;
create policy "call room members send realtime broadcasts"
  on realtime.messages for insert to authenticated
  with check (extension = 'broadcast' and public.can_access_call_topic(realtime.topic()));

-- Server-enforced 100 MB per-user quota for the existing File Manager table.
create or replace function public.enforce_file_manager_100mb_quota()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare v_used bigint;
begin
  if new.owner_id is null then raise exception 'File owner is required.'; end if;
  perform pg_advisory_xact_lock(hashtextextended(new.owner_id::text,0));
  execute 'select coalesce(sum(size_bytes),0) from public.file_manager_files where owner_id=$1 and ($2 is null or id <> $2)'
    into v_used using new.owner_id,new.id;
  if v_used + coalesce(new.size_bytes,0) > 104857600 then
    raise exception 'Your account storage quota is 100 MB. Delete files or upload a smaller file.';
  end if;
  return new;
end;
$$;
do $$
begin
  if to_regclass('public.file_manager_files') is not null
     and exists(select 1 from information_schema.columns where table_schema='public' and table_name='file_manager_files' and column_name='owner_id')
     and exists(select 1 from information_schema.columns where table_schema='public' and table_name='file_manager_files' and column_name='size_bytes') then
    execute 'drop trigger if exists enforce_file_manager_100mb_quota on public.file_manager_files';
    execute 'create trigger enforce_file_manager_100mb_quota before insert or update of size_bytes, owner_id on public.file_manager_files for each row execute function public.enforce_file_manager_100mb_quota()';
  else
    raise notice 'file_manager_files not found. Apply the original File Manager migration, then rerun this quota trigger section.';
  end if;
end $$;

-- Admin bootstrap: after the migration, look up the intended administrator's auth.users.id
-- in Supabase Dashboard → Authentication → Users, then run this statement manually:
-- insert into public.school_user_roles(user_id,role)
-- values ('REPLACE-WITH-AUTH-USER-UUID','admin')
-- on conflict (user_id) do update set role='admin',assigned_by=auth.uid(),updated_at=now();

-- Restrict these helper functions to authenticated callers.
revoke all on function public.create_parent_invite() from public;
revoke all on function public.accept_parent_invite(text) from public;
revoke all on function public.get_guardian_overview() from public;
revoke all on function public.create_call_room() from public;
revoke all on function public.join_call_room(text) from public;
revoke all on function public.end_call_room(uuid) from public;
grant execute on function public.create_parent_invite() to authenticated;
grant execute on function public.accept_parent_invite(text) to authenticated;
grant execute on function public.get_guardian_overview() to authenticated;
grant execute on function public.create_call_room() to authenticated;
grant execute on function public.join_call_room(text) to authenticated;
grant execute on function public.end_call_room(uuid) to authenticated;


-- Enforce the same allowance at the Storage object layer when Supabase exposes size metadata.
-- The File Manager metadata trigger above remains as a second guard.
create or replace function public.enforce_file_manager_storage_object_quota()
returns trigger
language plpgsql
security definer
set search_path = public, storage
as $$
declare
  v_owner text;
  v_size bigint;
  v_used bigint;
begin
  if new.bucket_id <> 'file-manager' then return new; end if;
  if auth.uid() is null then raise exception 'Sign in before uploading files.'; end if;
  v_owner := coalesce(new.owner_id::text,auth.uid()::text);
  if v_owner <> auth.uid()::text then raise exception 'You can only upload files to your own storage quota.'; end if;
  v_size := coalesce(nullif(new.metadata->>'size','')::bigint,0);
  if v_size <= 0 then return new; end if;
  perform pg_advisory_xact_lock(hashtextextended(v_owner,0));
  execute 'select coalesce(sum(nullif(metadata->>''size'','''')::bigint),0) from storage.objects where bucket_id=$1 and owner_id::text=$2 and id <> $3'
    into v_used using new.bucket_id,v_owner,new.id;
  if v_used + v_size > 104857600 then
    raise exception 'Your account storage quota is 100 MB. Delete files or upload a smaller file.';
  end if;
  return new;
end;
$$;
do $$
begin
  if to_regclass('storage.objects') is not null
     and exists(select 1 from information_schema.columns where table_schema='storage' and table_name='objects' and column_name='metadata')
     and exists(select 1 from information_schema.columns where table_schema='storage' and table_name='objects' and column_name='owner_id') then
    execute 'drop trigger if exists enforce_file_manager_storage_object_quota on storage.objects';
    execute 'create trigger enforce_file_manager_storage_object_quota before insert or update of metadata, owner_id on storage.objects for each row execute function public.enforce_file_manager_storage_object_quota()';
  else
    raise notice 'Storage object quota trigger was skipped because required Storage columns were not found.';
  end if;
end $$;


-- Authorization must use the server-managed school_user_roles table.
-- Never trust editable Auth raw_user_meta_data / JWT user_metadata for staff privileges.
drop policy if exists "teachers can view classroom recordings" on public.classroom_recordings;
create policy "teachers can view classroom recordings"
  on public.classroom_recordings for select to authenticated
  using (
    public.is_school_admin()
    or exists (
      select 1
      from public.classroom_assignments a
      join public.classroom_courses c on c.id = a.course_id
      where a.id = classroom_recordings.assignment_id
        and c.teacher_id = (select auth.uid())
    )
  );

drop policy if exists "file_manager_delete_own_or_teacher_school" on public.file_manager_files;
create policy "file_manager_delete_own_or_teacher_school"
  on public.file_manager_files for delete to authenticated
  using (
    owner_id = (select auth.uid())
    or (visibility = 'school' and public.is_school_admin())
  );

drop policy if exists "file_manager_insert_own" on public.file_manager_files;
create policy "file_manager_insert_own"
  on public.file_manager_files for insert to authenticated
  with check (
    owner_id = (select auth.uid())
    and (
      visibility = 'personal'
      or (visibility = 'school' and public.is_school_staff())
    )
  );

drop policy if exists "file_manager_update_own_or_teacher_school" on public.file_manager_files;
create policy "file_manager_update_own_or_teacher_school"
  on public.file_manager_files for update to authenticated
  using (owner_id = (select auth.uid()))
  with check (owner_id = (select auth.uid()));

grant select, update on public.school_profiles to authenticated;
grant select on public.school_user_roles to authenticated;
grant select on public.school_staff_directory to authenticated;
grant select on public.school_announcements to authenticated;
grant select, insert, update, delete on public.student_reminders to authenticated;
grant select, insert, update, delete on public.ai_mock_tests to authenticated;
grant select on public.parent_link_invites to authenticated;
grant select, delete on public.parent_guardians to authenticated;
grant select on public.call_rooms to authenticated;
grant select on public.call_room_members to authenticated;

revoke all on function public.current_school_role() from public, anon;
revoke all on function public.is_school_staff() from public, anon;
revoke all on function public.is_school_admin() from public, anon;
revoke all on function public.is_call_room_member(uuid) from public, anon;
revoke all on function public.can_access_call_topic(text) from public, anon;
grant execute on function public.current_school_role() to authenticated;
grant execute on function public.is_school_staff() to authenticated;
grant execute on function public.is_school_admin() to authenticated;
grant execute on function public.is_call_room_member(uuid) to authenticated;
grant execute on function public.can_access_call_topic(text) to authenticated;


create or replace function public.resolve_school_mail_recipient(p_email text)
returns table(user_id uuid,email text)
language plpgsql
security definer
set search_path = public
as $$
begin
  if auth.uid() is null then raise exception 'Sign in first.'; end if;
  if p_email is null or length(trim(p_email)) = 0 then
    raise exception 'Enter a registered school email address.';
  end if;
  return query
    select sp.user_id,sp.email
    from public.school_profiles sp
    where lower(sp.email) = lower(trim(p_email))
    limit 1;
end;
$$;
revoke all on function public.resolve_school_mail_recipient(text) from public, anon;
grant execute on function public.resolve_school_mail_recipient(text) to authenticated;

-- Lodha Inspiro v3.2: least-privilege execution grants for SECURITY DEFINER helpers.
-- Trigger functions are not public RPC endpoints.
revoke all on function public.sync_school_profile() from public, anon, authenticated;
revoke all on function public.set_school_mail_addresses() from public, anon, authenticated;
revoke all on function public.enforce_file_manager_100mb_quota() from public, anon, authenticated;
revoke all on function public.enforce_file_manager_storage_object_quota() from public, anon, authenticated;

-- These routines are intended RPC endpoints, but never anonymous endpoints.
revoke all on function public.create_parent_invite() from public, anon;
revoke all on function public.accept_parent_invite(text) from public, anon;
revoke all on function public.get_guardian_overview() from public, anon;
revoke all on function public.create_call_room() from public, anon;
revoke all on function public.join_call_room(text) from public, anon;
revoke all on function public.end_call_room(uuid) from public, anon;
revoke all on function public.resolve_school_mail_recipient(text) from public, anon;
revoke all on function public.mark_school_mail_read(uuid) from public, anon;

grant execute on function public.create_parent_invite() to authenticated;
grant execute on function public.accept_parent_invite(text) to authenticated;
grant execute on function public.get_guardian_overview() to authenticated;
grant execute on function public.create_call_room() to authenticated;
grant execute on function public.join_call_room(text) to authenticated;
grant execute on function public.end_call_room(uuid) to authenticated;
grant execute on function public.resolve_school_mail_recipient(text) to authenticated;
grant execute on function public.mark_school_mail_read(uuid) to authenticated;
