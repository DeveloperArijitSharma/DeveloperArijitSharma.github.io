-- Lodha Inspiro 4.0.0 security hardening
-- Keep privileged routine bodies out of the exposed public schema.
-- The public RPC names remain SECURITY INVOKER entry points.

create or replace function private.v4_accept_parent_invite(p_code text)
returns void language plpgsql security definer set search_path = ''
as $$
declare v_student uuid;
begin
  if (select auth.uid()) is null then raise exception 'Sign in first.' using errcode='42501'; end if;
  select student_id into v_student
  from public.parent_link_invites
  where token = pg_catalog.upper(pg_catalog.btrim(p_code))
    and expires_at > pg_catalog.now()
    and claimed_by is null
  for update;
  if v_student is null then raise exception 'This invite code is invalid, expired, or already used.' using errcode='P0001'; end if;
  if v_student = (select auth.uid()) then raise exception 'Use a different account for the guardian.' using errcode='P0001'; end if;
  update public.parent_link_invites
  set claimed_by=(select auth.uid())
  where token=pg_catalog.upper(pg_catalog.btrim(p_code));
  insert into public.parent_guardians(student_id,guardian_id)
  values(v_student,(select auth.uid())) on conflict do nothing;
end;
$$;

create or replace function private.v4_check_email_exists(lookup_email text)
returns boolean language plpgsql security definer set search_path = ''
as $$
begin
  if (select auth.uid()) is null then raise exception 'Sign in first.' using errcode='42501'; end if;
  return exists (
    select 1 from auth.users
    where pg_catalog.lower(email) = pg_catalog.lower(pg_catalog.btrim(lookup_email))
  );
end;
$$;

create or replace function private.v4_create_call_room()
returns text language plpgsql security definer set search_path = ''
as $$
declare v_id uuid; v_code text;
begin
  if (select auth.uid()) is null then raise exception 'Sign in first.' using errcode='42501'; end if;
  v_code := pg_catalog.upper(pg_catalog.encode(extensions.gen_random_bytes(5),'hex'));
  insert into public.call_rooms(code,created_by)
  values(v_code,(select auth.uid())) returning id into v_id;
  insert into public.call_room_members(room_id,user_id)
  values(v_id,(select auth.uid()));
  return v_code;
end;
$$;

create or replace function private.v4_create_parent_invite()
returns text language plpgsql security definer set search_path = ''
as $$
declare v_token text;
begin
  if (select auth.uid()) is null then raise exception 'Sign in first.' using errcode='42501'; end if;
  v_token := pg_catalog.upper(pg_catalog.encode(extensions.gen_random_bytes(12),'hex'));
  insert into public.parent_link_invites(token,student_id,expires_at)
  values(v_token,(select auth.uid()),pg_catalog.now()+interval '48 hours');
  return v_token;
end;
$$;

create or replace function private.v4_end_call_room(p_room uuid)
returns void language plpgsql security definer set search_path = ''
as $$
begin
  if (select auth.uid()) is null or not exists (
    select 1 from public.call_room_members
    where room_id=p_room and user_id=(select auth.uid())
  ) then
    raise exception 'You are not a participant in this call.' using errcode='42501';
  end if;
  update public.call_rooms set status='ended' where id=p_room;
end;
$$;

create or replace function private.v4_get_guardian_overview()
returns table(
  student_id uuid,
  display_name text,
  notebook_count bigint,
  file_count bigint,
  test_count bigint,
  average_score numeric,
  completed_reminders bigint
)
language plpgsql stable security definer set search_path = ''
as $$
begin
  if (select auth.uid()) is null then raise exception 'Sign in first.' using errcode='42501'; end if;
  return query
  select pg.student_id,
         coalesce(sp.display_name,'Student'),
         coalesce((select count(*) from public.notebooks n where n.owner_id=pg.student_id),0),
         coalesce((select count(*) from public.file_manager_files f where f.owner_id=pg.student_id),0),
         coalesce((select count(*) from public.ai_mock_tests t where t.owner_id=pg.student_id and t.completed_at is not null),0),
         (select avg(100.0*t.score/nullif(pg_catalog.jsonb_array_length(t.questions),0)) from public.ai_mock_tests t where t.owner_id=pg.student_id and t.completed_at is not null),
         coalesce((select count(*) from public.student_reminders r where r.owner_id=pg.student_id and r.completed),0)
  from public.parent_guardians pg
  left join public.school_profiles sp on sp.user_id=pg.student_id
  where pg.guardian_id=(select auth.uid());
end;
$$;

create or replace function private.v4_join_call_room(p_code text)
returns uuid language plpgsql security definer set search_path = ''
as $$
declare v_id uuid; v_expires timestamptz; v_status text; v_count integer;
begin
  if (select auth.uid()) is null then raise exception 'Sign in first.' using errcode='42501'; end if;
  select id,expires_at,status into v_id,v_expires,v_status
  from public.call_rooms
  where code=pg_catalog.upper(pg_catalog.btrim(p_code))
  for update;
  if v_id is null or v_expires <= pg_catalog.now() or v_status <> 'active' then
    raise exception 'This call room is invalid, expired, or closed.' using errcode='P0001';
  end if;
  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(v_id::text,0));
  if exists(select 1 from public.call_room_members where room_id=v_id and user_id=(select auth.uid())) then
    return v_id;
  end if;
  select count(*) into v_count from public.call_room_members where room_id=v_id;
  if v_count >= 2 then raise exception 'This call already has two participants.' using errcode='P0001'; end if;
  insert into public.call_room_members(room_id,user_id) values(v_id,(select auth.uid()));
  return v_id;
end;
$$;

create or replace function private.v4_mark_school_mail_read(p_mail_id uuid)
returns void language plpgsql security definer set search_path = ''
as $$
begin
  if (select auth.uid()) is null then raise exception 'Sign in first.' using errcode='42501'; end if;
  update public.school_mail_messages
  set read_at=coalesce(read_at,pg_catalog.now())
  where id=p_mail_id and recipient_id=(select auth.uid()) and status='sent';
  if not found then raise exception 'Message was not found in your inbox.' using errcode='P0002'; end if;
end;
$$;

create or replace function private.v4_resolve_school_mail_recipient(p_email text)
returns table(user_id uuid,email text)
language plpgsql security definer set search_path = ''
as $$
begin
  if (select auth.uid()) is null then raise exception 'Sign in first.' using errcode='42501'; end if;
  if p_email is null or pg_catalog.length(pg_catalog.btrim(p_email))=0 then
    raise exception 'Enter a registered school email address.' using errcode='22023';
  end if;
  return query
    select sp.user_id,sp.email
    from public.school_profiles sp
    where pg_catalog.lower(sp.email)=pg_catalog.lower(pg_catalog.btrim(p_email))
    limit 1;
end;
$$;

revoke all on function private.v4_accept_parent_invite(text) from public, anon;
revoke all on function private.v4_check_email_exists(text) from public, anon;
revoke all on function private.v4_create_call_room() from public, anon;
revoke all on function private.v4_create_parent_invite() from public, anon;
revoke all on function private.v4_end_call_room(uuid) from public, anon;
revoke all on function private.v4_get_guardian_overview() from public, anon;
revoke all on function private.v4_join_call_room(text) from public, anon;
revoke all on function private.v4_mark_school_mail_read(uuid) from public, anon;
revoke all on function private.v4_resolve_school_mail_recipient(text) from public, anon;

grant execute on function private.v4_accept_parent_invite(text) to authenticated;
grant execute on function private.v4_check_email_exists(text) to authenticated;
grant execute on function private.v4_create_call_room() to authenticated;
grant execute on function private.v4_create_parent_invite() to authenticated;
grant execute on function private.v4_end_call_room(uuid) to authenticated;
grant execute on function private.v4_get_guardian_overview() to authenticated;
grant execute on function private.v4_join_call_room(text) to authenticated;
grant execute on function private.v4_mark_school_mail_read(uuid) to authenticated;
grant execute on function private.v4_resolve_school_mail_recipient(text) to authenticated;

create or replace function public.accept_parent_invite(p_code text)
returns void language plpgsql security invoker set search_path = ''
as $$ begin perform private.v4_accept_parent_invite(p_code); end; $$;
create or replace function public.check_email_exists(lookup_email text)
returns boolean language sql security invoker set search_path = ''
as $$ select private.v4_check_email_exists(lookup_email); $$;
create or replace function public.create_call_room()
returns text language sql security invoker set search_path = ''
as $$ select private.v4_create_call_room(); $$;
create or replace function public.create_parent_invite()
returns text language sql security invoker set search_path = ''
as $$ select private.v4_create_parent_invite(); $$;
create or replace function public.end_call_room(p_room uuid)
returns void language plpgsql security invoker set search_path = ''
as $$ begin perform private.v4_end_call_room(p_room); end; $$;
create or replace function public.get_guardian_overview()
returns table(student_id uuid,display_name text,notebook_count bigint,file_count bigint,test_count bigint,average_score numeric,completed_reminders bigint)
language sql stable security invoker set search_path = ''
as $$ select * from private.v4_get_guardian_overview(); $$;
create or replace function public.join_call_room(p_code text)
returns uuid language sql security invoker set search_path = ''
as $$ select private.v4_join_call_room(p_code); $$;
create or replace function public.mark_school_mail_read(p_mail_id uuid)
returns void language plpgsql security invoker set search_path = ''
as $$ begin perform private.v4_mark_school_mail_read(p_mail_id); end; $$;
create or replace function public.resolve_school_mail_recipient(p_email text)
returns table(user_id uuid,email text)
language sql security invoker set search_path = ''
as $$ select * from private.v4_resolve_school_mail_recipient(p_email); $$;

revoke all on function public.accept_parent_invite(text) from public, anon;
revoke all on function public.check_email_exists(text) from public, anon;
revoke all on function public.create_call_room() from public, anon;
revoke all on function public.create_parent_invite() from public, anon;
revoke all on function public.end_call_room(uuid) from public, anon;
revoke all on function public.get_guardian_overview() from public, anon;
revoke all on function public.join_call_room(text) from public, anon;
revoke all on function public.mark_school_mail_read(uuid) from public, anon;
revoke all on function public.resolve_school_mail_recipient(text) from public, anon;
grant execute on function public.accept_parent_invite(text) to authenticated;
grant execute on function public.check_email_exists(text) to authenticated;
grant execute on function public.create_call_room() to authenticated;
grant execute on function public.create_parent_invite() to authenticated;
grant execute on function public.end_call_room(uuid) to authenticated;
grant execute on function public.get_guardian_overview() to authenticated;
grant execute on function public.join_call_room(text) to authenticated;
grant execute on function public.mark_school_mail_read(uuid) to authenticated;
grant execute on function public.resolve_school_mail_recipient(text) to authenticated;
