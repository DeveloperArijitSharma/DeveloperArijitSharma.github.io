# Lodha Inspiro 4.6.0 — Classroom attendance

- Added an attendance action to teacher/admin course cards in the existing Classrooms page.
- Added Present, Absent, Late and Excused statuses and an upsert flow for the class roster.
- Added a dedicated Supabase table with row-level policies: students can read their own records; class teachers and school admins can manage attendance.
- Added teacher grading (0–100) and written feedback to the existing submissions review modal.
- Students can read only their own review; the class teacher and school admin can create/update review records through row-level policies.
- Added the migration to the in-app SQL download bundle.

Before using live attendance, apply database/lodha-inspiro-4.6.0-classroom-attendance.sql after the base classroom schema, v3.3 private-helper migration, and `database/lodha-inspiro-4.1.0-classrooms-mail.sql`. The code being committed does not apply SQL to the hosted Supabase project.
