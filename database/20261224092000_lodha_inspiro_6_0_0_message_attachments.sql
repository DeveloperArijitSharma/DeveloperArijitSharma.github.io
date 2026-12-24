-- Lodha Inspiro 6.0.0 Messages attachments
-- Attachments are references to files already visible to the school, not new public URLs.
alter table public.messages
  add column if not exists attachments jsonb not null default '[]'::jsonb;
update public.messages set attachments='[]'::jsonb where attachments is null;
do $$
begin
  if not exists (
    select 1 from pg_constraint
    where conname='messages_attachments_array_check'
      and conrelid='public.messages'::regclass
  ) then
    alter table public.messages
      add constraint messages_attachments_array_check
      check (jsonb_typeof(attachments)='array');
  end if;
end $$;
