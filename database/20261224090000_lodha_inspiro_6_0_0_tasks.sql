-- Lodha Inspiro 6.0.0: Tasks
-- Owner-scoped task data. Run after the existing File Manager migration.
create table if not exists public.inspiro_task_lists (
  id text primary key,
  owner_id uuid not null references auth.users(id) on delete cascade,
  name text not null check (char_length(name) between 1 and 60),
  color text not null default '#16845d',
  position integer not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (id, owner_id)
);
create table if not exists public.inspiro_tasks (
  id text primary key,
  owner_id uuid not null references auth.users(id) on delete cascade,
  list_id text,
  parent_id text,
  title text not null check (char_length(title) between 1 and 140),
  notes text not null default '',
  due_at timestamptz,
  priority smallint not null default 0 check (priority between 0 and 3),
  flagged boolean not null default false,
  completed boolean not null default false,
  completed_at timestamptz,
  repeat_rule text not null default 'none' check (repeat_rule in ('none','daily','weekly','monthly')),
  tags text[] not null default '{}',
  sort_order bigint not null default 0,
  due_notification_sent_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (id, owner_id),
  constraint inspiro_tasks_list_owner_fk foreign key (list_id, owner_id)
    references public.inspiro_task_lists(id, owner_id) on delete restrict,
  constraint inspiro_tasks_parent_owner_fk foreign key (parent_id, owner_id)
    references public.inspiro_tasks(id, owner_id) on delete cascade,
  constraint inspiro_tasks_parent_not_self check (parent_id is null or parent_id <> id)
);
create table if not exists public.inspiro_task_attachments (
  id text primary key,
  owner_id uuid not null references auth.users(id) on delete cascade,
  task_id text not null,
  file_id uuid not null references public.file_manager_files(id) on delete cascade,
  created_at timestamptz not null default now(),
  unique (task_id, file_id),
  constraint inspiro_task_attachment_task_owner_fk foreign key (task_id, owner_id)
    references public.inspiro_tasks(id, owner_id) on delete cascade
);
create index if not exists inspiro_task_lists_owner_position_idx on public.inspiro_task_lists(owner_id, position);
create index if not exists inspiro_tasks_owner_due_idx on public.inspiro_tasks(owner_id, due_at);
create index if not exists inspiro_tasks_owner_sort_idx on public.inspiro_tasks(owner_id, sort_order);
create index if not exists inspiro_tasks_owner_parent_idx on public.inspiro_tasks(owner_id, parent_id);
create index if not exists inspiro_task_attachments_owner_task_idx on public.inspiro_task_attachments(owner_id, task_id);
alter table public.inspiro_task_lists enable row level security;
alter table public.inspiro_tasks enable row level security;
alter table public.inspiro_task_attachments enable row level security;
drop policy if exists inspiro_task_lists_select_owner on public.inspiro_task_lists;
create policy inspiro_task_lists_select_owner on public.inspiro_task_lists for select to authenticated using ((select auth.uid()) = owner_id);
drop policy if exists inspiro_task_lists_insert_owner on public.inspiro_task_lists;
create policy inspiro_task_lists_insert_owner on public.inspiro_task_lists for insert to authenticated with check ((select auth.uid()) = owner_id);
drop policy if exists inspiro_task_lists_update_owner on public.inspiro_task_lists;
create policy inspiro_task_lists_update_owner on public.inspiro_task_lists for update to authenticated using ((select auth.uid()) = owner_id) with check ((select auth.uid()) = owner_id);
drop policy if exists inspiro_task_lists_delete_owner on public.inspiro_task_lists;
create policy inspiro_task_lists_delete_owner on public.inspiro_task_lists for delete to authenticated using ((select auth.uid()) = owner_id);
drop policy if exists inspiro_tasks_select_owner on public.inspiro_tasks;
create policy inspiro_tasks_select_owner on public.inspiro_tasks for select to authenticated using ((select auth.uid()) = owner_id);
drop policy if exists inspiro_tasks_insert_owner on public.inspiro_tasks;
create policy inspiro_tasks_insert_owner on public.inspiro_tasks for insert to authenticated with check ((select auth.uid()) = owner_id);
drop policy if exists inspiro_tasks_update_owner on public.inspiro_tasks;
create policy inspiro_tasks_update_owner on public.inspiro_tasks for update to authenticated using ((select auth.uid()) = owner_id) with check ((select auth.uid()) = owner_id);
drop policy if exists inspiro_tasks_delete_owner on public.inspiro_tasks;
create policy inspiro_tasks_delete_owner on public.inspiro_tasks for delete to authenticated using ((select auth.uid()) = owner_id);
drop policy if exists inspiro_task_attachments_select_owner on public.inspiro_task_attachments;
create policy inspiro_task_attachments_select_owner on public.inspiro_task_attachments for select to authenticated using ((select auth.uid()) = owner_id);
drop policy if exists inspiro_task_attachments_insert_owner on public.inspiro_task_attachments;
create policy inspiro_task_attachments_insert_owner on public.inspiro_task_attachments for insert to authenticated with check (
  (select auth.uid()) = owner_id
  and exists (select 1 from public.file_manager_files f where f.id = file_id and (f.owner_id = (select auth.uid()) or f.visibility = 'school'))
);
drop policy if exists inspiro_task_attachments_delete_owner on public.inspiro_task_attachments;
create policy inspiro_task_attachments_delete_owner on public.inspiro_task_attachments for delete to authenticated using ((select auth.uid()) = owner_id);
revoke all on public.inspiro_task_lists, public.inspiro_tasks, public.inspiro_task_attachments from anon;
grant select, insert, update, delete on public.inspiro_task_lists, public.inspiro_tasks, public.inspiro_task_attachments to authenticated;
