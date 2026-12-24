# Lodha Inspiro 6.0.0 — First milestone

## Inspiro Tasks
- Smart Lists: Today, Scheduled, All, Flagged and Completed.
- Student-only Assigned to Me view reads active Classroom assignments and submission status.
- Custom task lists with editable names and colours.
- Tasks support notes, due date/time, priority, flags, tags, recurring schedules and subtasks.
- Attach files from the existing Files workspace.
- Task completion, delete/undo, search, sorting and drag reordering.
- Optional browser notifications while the site is open and permitted by the browser.
- Local-first cache and retry queue for changes made offline.

## Files
The existing File Manager navigation and page heading are renamed to **Files**. This milestone does not replace its established storage implementation.

## Database setup
Run \`database/20261224090000_lodha_inspiro_6_0_0_tasks.sql\` in the Lodha Inspiro Supabase SQL editor after confirming the existing File Manager table is present. Until the tables are available, Tasks keeps a browser-local copy and explicitly reports that cloud sync is not active.

## Release scope
This is the first 6.0.0 milestone focused on Tasks. Calendar and Messages redesign/functionality remain separate 6.0.0 work and are not claimed as complete in this release note.

## Inspiro Calendar
- Month, week, day, agenda and year views with date navigation.
- Personal events and staff-created school-wide events.
- Event titles, descriptions, locations, all-day schedules and recurring rules.
- Classroom assignment deadlines and personal task due dates appear as read-only calendar entries when accessible.
- Event data is cached locally; cloud persistence requires the calendar migration to be applied.

## Files — Finder-inspired workflows
- Renamed in navigation and page heading to Files.
- Recents and Starred locations.
- Grid, List and Gallery presentation modes.
- Quick previews for images and PDFs, with an open/download fallback for other formats.
- Select multiple files, then download or delete in one action.
- Uses the existing file-manager tables, storage bucket and access checks.

## Messages — iMessage-inspired workflows
- Conversation search and search within an open conversation.
- Quick reactions (thumbs-up, heart and laugh) using the existing reactions field.
- Edit and soft-delete controls for the sender's own messages, using the existing edited_at and deleted_at fields.
- Existing conversation types, reply threads, real-time refresh and call area are retained.
- Message attachment sharing is not included in this milestone because the current repository does not expose a verified attachment/participant policy for the existing chats schema.

- Messages can attach existing school-shared Files; recipients open them using the existing private storage bucket permissions.
- A small SQL migration adds the message attachments array while preserving existing conversation-level security.
