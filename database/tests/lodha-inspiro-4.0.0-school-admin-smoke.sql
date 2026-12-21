-- Lodha Inspiro 4.0.0 school-admin permission smoke test.
-- Run in Supabase SQL Editor with a role that can read auth.users.
-- Each transaction is rolled back; the admin RPC call is a no-persist test.

begin;
select set_config(
  'request.jwt.claim.sub',
  (select id::text from auth.users where lower(email)=lower('admin@lws.com') limit 1),
  true
);
set local role authenticated;

do $$
begin
  if public.current_school_role() <> 'admin' then
    raise exception 'Expected admin role for admin@lws.com.';
  end if;
  if not public.is_school_admin() then
    raise exception 'Expected is_school_admin() to return true.';
  end if;
end
$$;

select public.admin_upsert_school_staff(
  'admin@lws.com',
  'admin',
  'School Administrator',
  array['Administration']::text[]
) as admin_rpc_test_user_id;

rollback;

begin;
select set_config(
  'request.jwt.claim.sub',
  (select id::text from auth.users where lower(email)=lower('arijitsharma@lodhainspiro.edu') limit 1),
  true
);
set local role authenticated;

do $$
begin
  if coalesce(public.current_school_role(), 'student') = 'admin' then
    raise exception 'Student account unexpectedly has admin role.';
  end if;

  begin
    perform public.admin_upsert_school_staff(
      'admin@lws.com',
      'admin',
      'School Administrator',
      array['Administration']::text[]
    );
    raise exception 'Non-admin RPC unexpectedly succeeded.';
  exception
    when insufficient_privilege then
      null;
  end;
end
$$;

rollback;
