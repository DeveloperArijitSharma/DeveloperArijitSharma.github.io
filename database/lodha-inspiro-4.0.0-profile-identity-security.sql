-- Applied to Supabase project orsarmmwvjkltpditpnt as
-- protect_school_profile_identity_columns.
-- school_profiles.email is the canonical address used by school mail.
-- Browser users may read profiles and update their display name only.

begin;
revoke all on table public.school_profiles from anon;
revoke insert, update, delete on table public.school_profiles from authenticated;
grant select on table public.school_profiles to authenticated;
grant update (display_name) on table public.school_profiles to authenticated;
commit;