-- Lodha Inspiro 4.0.0 protected-RPC and school-role smoke tests.
-- Run in Supabase SQL Editor using an administrator-capable SQL session.
-- Both transactions roll back, including temporary call rooms and parent links.

begin;
select set_config('request.jwt.claim.sub',(select id::text from auth.users where lower(email)=lower('admin@lws.com') limit 1),true);
set local role authenticated;

do $$
declare
  v_code text;
  v_room uuid;
  v_invite text;
  v_guardian_count integer;
begin
  if private.current_school_role() <> 'admin' then
    raise exception 'Expected admin@lws.com to have the admin role.';
  end if;
  if not private.is_school_admin() then
    raise exception 'Expected private.is_school_admin() to return true.';
  end if;
  if not public.check_email_exists('arijitsharma@lodhainspiro.edu') then
    raise exception 'Expected registered email lookup to return true.';
  end if;
  if not exists(select 1 from public.resolve_school_mail_recipient('arijitsharma@lodhainspiro.edu')) then
    raise exception 'Expected school mail recipient resolution to return one account.';
  end if;

  perform public.admin_upsert_school_staff(
    'admin@lws.com','admin','School Administrator',array['Administration']::text[]
  );

  v_code := public.create_call_room();
  perform set_config('request.jwt.claim.sub','f973b985-4cdc-427e-ad4f-0cc91fa96feb',true);
  v_room := public.join_call_room(v_code);
  perform set_config('request.jwt.claim.sub','bded01ea-905a-4d58-8578-c7baeb2747a1',true);
  perform public.end_call_room(v_room);

  v_invite := public.create_parent_invite();
  perform set_config('request.jwt.claim.sub','f973b985-4cdc-427e-ad4f-0cc91fa96feb',true);
  perform public.accept_parent_invite(v_invite);
  select count(*) into v_guardian_count from public.get_guardian_overview();
  if v_guardian_count < 1 then
    raise exception 'Expected guardian overview to return the newly linked student.';
  end if;
end
$$;

rollback;

begin;
select set_config('request.jwt.claim.sub',(select id::text from auth.users where lower(email)=lower('arijitsharma@lodhainspiro.edu') limit 1),true);
set local role authenticated;

do $$
begin
  if coalesce(private.current_school_role(),'student') = 'admin' then
    raise exception 'Student account unexpectedly has admin role.';
  end if;

  begin
    perform public.admin_upsert_school_staff(
      'admin@lws.com','admin','School Administrator',array['Administration']::text[]
    );
    raise exception 'Non-admin staff assignment unexpectedly succeeded.';
  exception when insufficient_privilege then
    null;
  end;
end
$$;

rollback;
