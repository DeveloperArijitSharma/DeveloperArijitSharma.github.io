-- Lodha Inspiro Web: folder metadata setup
-- Safe to run more than once. Review existing project policies first.

create table if not exists public.file_manager_folders (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references auth.users(id) on delete cascade,
  name text not null,
  parent_id uuid references public.file_manager_folders(id) on delete cascade,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.file_manager_files
  add column if not exists folder_id uuid references public.file_manager_folders(id) on delete set null;

create index if not exists file_manager_folders_owner_parent_idx
  on public.file_manager_folders(owner_id, parent_id, name);

create index if not exists file_manager_files_folder_id_idx
  on public.file_manager_files(folder_id);

alter table public.file_manager_folders enable row level security;

drop policy if exists "file_manager_folders_select_own" on public.file_manager_folders;
drop policy if exists "file_manager_folders_insert_own" on public.file_manager_folders;
drop policy if exists "file_manager_folders_update_own" on public.file_manager_folders;
drop policy if exists "file_manager_folders_delete_own" on public.file_manager_folders;

create policy "file_manager_folders_select_own"
  on public.file_manager_folders for select to authenticated
  using (owner_id = (select auth.uid()));

create policy "file_manager_folders_insert_own"
  on public.file_manager_folders for insert to authenticated
  with check (owner_id = (select auth.uid()));

create policy "file_manager_folders_update_own"
  on public.file_manager_folders for update to authenticated
  using (owner_id = (select auth.uid()))
  with check (owner_id = (select auth.uid()));

create policy "file_manager_folders_delete_own"
  on public.file_manager_folders for delete to authenticated
  using (owner_id = (select auth.uid()));

grant select, insert, update, delete on public.file_manager_folders to authenticated;
