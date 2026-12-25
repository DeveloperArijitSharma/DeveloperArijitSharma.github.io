-- Supabase compatibility migration: clear/archived notification history.
-- Applied to the live web application's configured project as migration
-- 20261225144850_lodha_inspiro_8_0_0_notification_archive_compatibility.
begin;

alter table public.inspiro_notifications
  add column if not exists archived_at timestamptz;

create index if not exists inspiro_notifications_active_history_idx
  on public.inspiro_notifications(recipient_id, created_at desc)
  where archived_at is null;

create or replace function public.inspiro_protect_notification_content()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.id is distinct from old.id
     or new.recipient_id is distinct from old.recipient_id
     or new.actor_id is distinct from old.actor_id
     or new.notification_type is distinct from old.notification_type
     or new.title is distinct from old.title
     or new.body is distinct from old.body
     or new.target_page is distinct from old.target_page
     or new.entity_id is distinct from old.entity_id
     or new.metadata is distinct from old.metadata
     or new.created_at is distinct from old.created_at then
    raise exception 'Notification content is read-only.';
  end if;
  if old.read_at is not null and new.read_at is null then
    raise exception 'A notification cannot be marked unread again.';
  end if;
  if old.archived_at is not null and new.archived_at is null then
    raise exception 'An archived notification cannot be restored.';
  end if;
  if new.archived_at is not null and new.read_at is null then
    raise exception 'A notification must be read before it can be archived.';
  end if;
  return new;
end;
$$;

revoke execute on function public.inspiro_create_personal_notification(text, text, text, text, jsonb)
  from public, anon, authenticated;

commit;
