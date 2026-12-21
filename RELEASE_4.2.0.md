# Lodha Inspiro 4.2.0

## Classroom join repair
- Fixed the production join_classroom_by_code RPC. Its returned course_id output parameter collided with the ON CONFLICT (course_id, student_id) target. The function now targets the named unique constraint classroom_enrollments_course_id_student_id_key.
- Preserved duplicate-enrolment protection, student-only role validation, and the SECURITY INVOKER public wrapper.
- Applied the migration to the production Supabase database and verified a real classroom join in a transaction that was rolled back.

## Authentication and login layout
- Made Google OAuth redirect explicit: request the authorization URL from Supabase, validate its origin against the configured project, then navigate to it.
- Added a visible progress state and an actionable explanation when the Google provider is disabled.
- Changed auth-card vertical centering to safe flex auto margins. Short viewports now scroll from the top rather than cropping the sign-in card.
- Improved Google button alignment and disabled/loading state.

## External Google provider requirement
The Supabase Auth logs showed "provider is not enabled" for Google OAuth. Google sign-in cannot complete until a project administrator enables the Google provider in Supabase and supplies the Google OAuth Web Client ID and Client Secret in the provider settings. These secrets must stay in Supabase, never in browser files. The code now explains this requirement rather than silently appearing to do nothing.

## Verification
- JavaScript syntax and release contracts.
- Browser smoke workflows and responsive page audit at 360, 390, 768, 1024 and 1440 px.
- Production classroom join RPC exercised against a real class/student pair inside a transaction and rolled back; no membership record was left behind.
- No 4.2.0 release announcement was inserted into school announcements.
