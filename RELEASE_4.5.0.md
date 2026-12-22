# Lodha Inspiro 4.5.0 — Inspiro AI study context

- Enhanced the existing Inspiro AI composer rather than adding a new page.
- Added text extraction for TXT, MD, CSV, JSON, selectable/scanned PDF, DOCX, PPTX and PNG/JPG/WEBP study files.
- Added browser-local source management and source-aware prompts.
- Added per-file size, source-count and prompt-context limits.
- Kept AI provider keys in the existing Settings flow; the browser sends prompts to the selected provider.

Extracted text is stored in this browser profile and sent to the configured provider only when the user submits an AI prompt. Document-reader libraries for DOCX/PPTX are loaded from their public CDNs.
