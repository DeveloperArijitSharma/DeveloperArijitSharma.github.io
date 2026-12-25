-- Lodha Inspiro 6.0.0 calendar
create table if not exists public.inspiro_calendar_events (
 id text primary key,
 owner_id uuid references auth.users(id) on delete cascade,
 created_by uuid not null references auth.users(id) on delete cascade,
 scope text not null default 'personal' check(scope in ('personal','school')),
 title text not null check(char_length(title) between 1 and 140),
 description text not null default '',
 location text not null default '',
 start_at timestamptz not null,
 end_at timestamptz not null,
 all_day boolean not null default false,
 repeat_rule text not null default 'none' check(repeat_rule in ('none','daily','weekly','monthly')),
 repeat_until date,
 created_at timestamptz not null default now(),
 updated_at timestamptz not null default now(),
 check(end_at >= start_at),
 check((scope='personal' and owner_id is not null) or (scope='school' and owner_id is null))
);
create index if not exists inspiro_calendar_start_idx on public.inspiro_calendar_events(start_at);
create index if not exists inspiro_calendar_owner_start_idx on public.inspiro_calendar_events(owner_id,start_at);
alter table public.inspiro_calendar_events enable row level security;
drop policy if exists inspiro_calendar_select on public.inspiro_calendar_events;
create policy inspiro_calendar_select on public.inspiro_calendar_events for select to authenticated
 using(owner_id=(select auth.uid()) or scope='school');
drop policy if exists inspiro_calendar_insert on public.inspiro_calendar_events;
create policy inspiro_calendar_insert on public.inspiro_calendar_events for insert to authenticated
 with check(created_by=(select auth.uid()) and ((scope='personal' and owner_id=(select auth.uid())) or (scope='school' and owner_id is null and private.current_school_role() in ('teacher','admin','coordinator','staff','office'))));
drop policy if exists inspiro_calendar_update on public.inspiro_calendar_events;
create policy inspiro_calendar_update on public.inspiro_calendar_events for update to authenticated
 using((scope='personal' and owner_id=(select auth.uid())) or (scope='school' and created_by=(select auth.uid()) and private.current_school_role() in ('teacher','admin','coordinator','staff','office')))
 with check((scope='personal' and owner_id=(select auth.uid()) and created_by=(select auth.uid())) or (scope='school' and owner_id is null and created_by=(select auth.uid()) and private.current_school_role() in ('teacher','admin','coordinator','staff','office')));
drop policy if exists inspiro_calendar_delete on public.inspiro_calendar_events;
create policy inspiro_calendar_delete on public.inspiro_calendar_events for delete to authenticated
 using((scope='personal' and owner_id=(select auth.uid())) or (scope='school' and created_by=(select auth.uid()) and private.current_school_role() in ('teacher','admin','coordinator','staff','office')));
grant select,insert,update,delete on public.inspiro_calendar_events to authenticated;
