-- Lodha Inspiro 4.0.0: optional files attached to school announcements.
-- Uploaded objects use the existing private file-manager bucket under school/announcements/.
alter table public.school_announcements
  add column if not exists attachment_path text,
  add column if not exists attachment_name text,
  add column if not exists attachment_mime_type text,
  add column if not exists attachment_size_bytes bigint;

create index if not exists school_announcements_created_at_idx
  on public.school_announcements (created_at desc);
