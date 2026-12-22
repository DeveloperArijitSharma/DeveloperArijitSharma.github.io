# Lodha Inspiro 4.7.0 — Connect

- Added threaded replies to the existing real-time Messages screen.
- Added an in-composer reply context and parent-message preview.
- Reuses the existing messages.reply_to_message_id column and keeps the sender/chat ownership trigger unchanged.
- Added the messaging schema to the in-app SQL migration download bundle.

Apply database/supabase_messaging_schema.sql if reply_to_message_id is not present. Existing classmate/teacher/group filters, message list and calls navigation remain in place.
