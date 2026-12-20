
-- Lodha Inspiro v3.2: least-privilege execution grants for SECURITY DEFINER helpers.
-- Trigger functions are not public RPC endpoints.
revoke all on function public.sync_school_profile() from public, anon, authenticated;
revoke all on function public.set_school_mail_addresses() from public, anon, authenticated;
revoke all on function public.enforce_file_manager_100mb_quota() from public, anon, authenticated;
revoke all on function public.enforce_file_manager_storage_object_quota() from public, anon, authenticated;

-- These routines are intended RPC endpoints, but never anonymous endpoints.
revoke all on function public.create_parent_invite() from public, anon;
revoke all on function public.accept_parent_invite(text) from public, anon;
revoke all on function public.get_guardian_overview() from public, anon;
revoke all on function public.create_call_room() from public, anon;
revoke all on function public.join_call_room(text) from public, anon;
revoke all on function public.end_call_room(uuid) from public, anon;
revoke all on function public.resolve_school_mail_recipient(text) from public, anon;
revoke all on function public.mark_school_mail_read(uuid) from public, anon;

grant execute on function public.create_parent_invite() to authenticated;
grant execute on function public.accept_parent_invite(text) to authenticated;
grant execute on function public.get_guardian_overview() to authenticated;
grant execute on function public.create_call_room() to authenticated;
grant execute on function public.join_call_room(text) to authenticated;
grant execute on function public.end_call_room(uuid) to authenticated;
grant execute on function public.resolve_school_mail_recipient(text) to authenticated;
grant execute on function public.mark_school_mail_read(uuid) to authenticated;
