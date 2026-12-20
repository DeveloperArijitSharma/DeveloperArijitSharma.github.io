
-- Lodha Inspiro v3.1 mail and alarms
-- Requires database/lodha-inspiro-v3-features.sql.

create table if not exists public.school_mail_messages (
  id uuid primary key default gen_random_uuid(),
  sender_id uuid not null references auth.users(id) on delete cascade,
  sender_email text not null,
  recipient_id uuid references auth.users(id) on delete cascade,
  recipient_email text,
  subject text not null default '',
  body text not null default '',
  thread_id uuid references public.school_mail_messages(id) on delete set null,
  status text not null default 'draft' check (status in ('draft','sent')),
  read_at timestamptz,
  sent_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (sender_id is distinct from recipient_id),
  check (status <> 'sent' or (recipient_id is not null and sent_at is not null))
);
create index if not exists school_mail_inbox_idx
  on public.school_mail_messages(recipient_id,status,created_at desc);
create index if not exists school_mail_sender_idx
  on public.school_mail_messages(sender_id,status,created_at desc);
alter table public.school_mail_messages enable row level security;
drop policy if exists "mail participants read their own messages" on public.school_mail_messages;
create policy "mail participants read their own messages"
  on public.school_mail_messages for select to authenticated
  using (
    sender_id = (select auth.uid())
    or (recipient_id = (select auth.uid()) and status = 'sent')
  );
drop policy if exists "users create their own school mail" on public.school_mail_messages;
create policy "users create their own school mail"
  on public.school_mail_messages for insert to authenticated
  with check (
    sender_id = (select auth.uid())
    and (
      (status = 'draft' and recipient_id is null)
      or (status = 'sent' and recipient_id is not null and sent_at is not null)
    )
  );
drop policy if exists "users update their own drafts" on public.school_mail_messages;
create policy "users update their own drafts"
  on public.school_mail_messages for update to authenticated
  using (sender_id = (select auth.uid()) and status = 'draft')
  with check (
    sender_id = (select auth.uid())
    and (
      (status = 'draft' and recipient_id is null)
      or (status = 'sent' and recipient_id is not null and sent_at is not null)
    )
  );
drop policy if exists "users delete their own drafts" on public.school_mail_messages;
create policy "users delete their own drafts"
  on public.school_mail_messages for delete to authenticated
  using (sender_id = (select auth.uid()) and status = 'draft');
grant select, insert, update, delete on public.school_mail_messages to authenticated;

create or replace function public.set_school_mail_addresses()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_sender_email text;
  v_recipient_email text;
begin
  select email into v_sender_email
    from public.school_profiles
    where user_id = new.sender_id;
  if v_sender_email is null then
    raise exception 'Sender profile is not available.';
  end if;
  new.sender_email := v_sender_email;
  if new.status = 'sent' then
    select email into v_recipient_email
      from public.school_profiles
      where user_id = new.recipient_id;
    if v_recipient_email is null then
      raise exception 'Recipient must be a registered Lodha Inspiro account.';
    end if;
    new.recipient_email := v_recipient_email;
    if new.sent_at is null then new.sent_at := now(); end if;
  end if;
  new.updated_at := now();
  return new;
end;
$$;
drop trigger if exists set_school_mail_addresses on public.school_mail_messages;
create trigger set_school_mail_addresses
  before insert or update on public.school_mail_messages
  for each row execute function public.set_school_mail_addresses();

create or replace function public.mark_school_mail_read(p_mail_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  if auth.uid() is null then raise exception 'Sign in first.'; end if;
  update public.school_mail_messages
     set read_at = coalesce(read_at,now())
   where id = p_mail_id
     and recipient_id = auth.uid()
     and status = 'sent';
  if not found then
    raise exception 'Message was not found in your inbox.';
  end if;
end;
$$;
revoke all on function public.mark_school_mail_read(uuid) from public, anon;
grant execute on function public.mark_school_mail_read(uuid) to authenticated;

create table if not exists public.student_alarms (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references auth.users(id) on delete cascade,
  label text not null check (char_length(label) between 1 and 80),
  time_local text not null check (time_local ~ '^([01][0-9]|2[0-3]):[0-5][0-9]$'),
  days smallint[] not null default array[1,2,3,4,5]::smallint[],
  enabled boolean not null default true,
  last_triggered_on date,
  created_at timestamptz not null default now(),
  check (cardinality(days) between 1 and 7),
  check (days <@ array[0,1,2,3,4,5,6]::smallint[])
);
create index if not exists student_alarms_owner_time_idx
  on public.student_alarms(owner_id,time_local);
alter table public.student_alarms enable row level security;
drop policy if exists "users manage their own alarms" on public.student_alarms;
create policy "users manage their own alarms"
  on public.student_alarms for all to authenticated
  using (owner_id = (select auth.uid()))
  with check (owner_id = (select auth.uid()));
grant select, insert, update, delete on public.student_alarms to authenticated;
