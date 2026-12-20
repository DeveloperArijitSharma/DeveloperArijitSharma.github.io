-- Lodha Inspiro v3.4: pin the search path on existing trigger routines.
-- These functions use only pg_catalog built-ins and trigger records.
alter function public.set_file_manager_updated_at() set search_path = pg_catalog;
alter function public.touch_file_manager_folder_updated_at() set search_path = pg_catalog;
