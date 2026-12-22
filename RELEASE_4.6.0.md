# Lodha Inspiro 4.6.0 — Classroom attendance

- Added an attendance action to teacher/admin course cards in the existing Classrooms page.
- Added Present, Absent, Late and Excused statuses and an upsert flow for the class roster.
- Added a dedicated Supabase table with row-level policies: students can read their own records; class teachers and school admins can manage attendance.
- Added the migration to the in-app SQL download bundle.

Before using live attendance, apply database/lodha-inspiro-4.6.0-classroom-attendance.sql after the base classroom schema and v3.3 private-helper migration. The code being committed does not apply SQL to the hosted Supabase project.
