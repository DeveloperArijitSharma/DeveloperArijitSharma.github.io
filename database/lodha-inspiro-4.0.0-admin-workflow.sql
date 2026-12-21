-- Lodha Inspiro 4.0.0
-- Atomic staff-role and directory assignment. Runs as the invoking user.
-- Admin access is checked inside the database and enforced again by RLS.

create or replace function public.admin_upsert_school_staff(
  p_email text,
  p_role text,
  p_role_title text,
  p_subjects text[] default '{}'::text[]
)
returns uuid
language plpgsql
security invoker
set search_path = ''
as $$
declare
  v_user_id uuid;
  v_title text;
begin
  if (select auth.uid()) is null then
    raise exception 'Authentication required.' using errcode = '42501';
  end if;

  if coalesce((select public.current_school_role()), 'student') <> 'admin' then
    raise exception 'Only a school administrator can manage staff.' using errcode = '42501';
  end if;

  if coalesce(btrim(p_email), '') = '' then
    raise exception 'Enter a registered account email.' using errcode = '22023';
  end if;

  if p_role not in ('teacher','staff','admin','coordinator','counselor','librarian','office') then
    raise exception 'The selected school role is not valid.' using errcode = '22023';
  end if;

  v_title := left(btrim(coalesce(p_role_title, '')), 120);
  if v_title = '' then
    raise exception 'Enter a staff role title.' using errcode = '22023';
  end if;

  select sp.user_id
    into v_user_id
  from public.school_profiles as sp
  where lower(sp.email) = lower(btrim(p_email))
  limit 1;

  if v_user_id is null then
    raise exception 'No registered account was found for that email.' using errcode = 'P0002';
  end if;

  insert into public.school_user_roles(user_id, role, assigned_by)
  values (v_user_id, p_role, (select auth.uid()))
  on conflict (user_id) do update
    set role = excluded.role,
        assigned_by = excluded.assigned_by,
        updated_at = now();

  insert into public.school_staff_directory(user_id, display_name, role_title, subjects)
  select v_user_id, sp.display_name, v_title,
         coalesce(p_subjects, '{}'::text[])
  from public.school_profiles as sp
  where sp.user_id = v_user_id
  on conflict (user_id) do update
    set display_name = excluded.display_name,
        role_title = excluded.role_title,
        subjects = excluded.subjects,
        updated_at = now();

  return v_user_id;
end;
$$;

revoke all on function public.admin_upsert_school_staff(text,text,text,text[]) from public, anon;
grant execute on function public.admin_upsert_school_staff(text,text,text,text[]) to authenticated;

update public.school_profiles
set display_name = 'School Administrator',
    updated_at = now()
where user_id = (
  select id from auth.users
  where lower(email) = lower('admin@lws.com')
  limit 1
);
