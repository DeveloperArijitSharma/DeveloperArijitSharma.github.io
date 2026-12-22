import test from 'node:test';
import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import { fileURLToPath } from 'node:url';
import path from 'node:path';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const read = name => readFile(path.join(root, name), 'utf8');

test('release metadata and visible version agree', async () => {
  const app = await read('app.js');
  const html = await read('index.html');
  const sw = await read('sw.js');
  const meta = JSON.parse(await read('version.json'));
  assert.equal(meta.version, '4.7.0');
  assert.match(app, /APP_VERSION\s*=\s*'4\.7\.0'/);
  assert.match(html, /Student Workspace · v4\.7\.0/);
  assert.match(sw, /lodha-inspiro-shell-v470/);
});

test('existing navigation remains present', async () => {
  const html = await read('index.html');
  for (const page of ['overview', 'ai-tools', 'notebooks', 'classwork', 'files', 'messages', 'mail', 'announcements', 'planner', 'alarms', 'family', 'admin', 'settings']) {
    assert.match(html, new RegExp('data-page="' + page + '"'));
  }
});

test('AI 2.0 file extraction stays in the existing AI page', async () => {
  const app = await read('app.js');
  for (const extension of ['txt', 'md', 'csv', 'json', 'pdf', 'docx', 'pptx', 'png', 'jpg', 'jpeg', 'webp']) {
    assert.ok(app.includes("'" + extension + "'"), 'missing AI format ' + extension);
  }
  assert.match(app, /function extractAiStudyFile/);
  assert.match(app, /function aiStudyContext/);
  assert.match(app, /data-action="choose-ai-files"/);
});

test('attendance migration and client hooks are present', async () => {
  const app = await read('app.js');
  const sql = await read('database/lodha-inspiro-4.6.0-classroom-attendance.sql');
  assert.match(app, /openAttendanceModal/);
  assert.match(app, /from\('classroom_attendance'\)\.upsert/);
  assert.match(sql, /enable row level security/i);
  assert.match(sql, /private\.is_school_admin/);
  assert.match(sql, /classroom_enrollments/);
  assert.match(app, /classroom_submission_reviews/);
  assert.ok(app.includes('data-form="review-classroom-submissions"'));
  assert.ok(app.includes('classroom_submission_reviews'));
  assert.ok(sql.includes('create table if not exists public.classroom_submission_reviews'));
  assert.match(sql, /Students read their own classroom feedback/);
});

test('messages use the reply field and preserve the ownership trigger', async () => {
  const app = await read('app.js');
  const schema = await read('database/supabase_messaging_schema.sql');
  assert.match(app, /reply_to_message_id/);
  assert.match(app, /data-action="reply-to-message"/);
  assert.match(schema, /prevent_message_owner_changes/);
});

test('Electron renderer security and OAuth protocol are configured', async () => {
  const main = await read('electron/main.cjs');
  const preload = await read('electron/preload.cjs');
  const pkg = JSON.parse(await read('package.json'));
  assert.match(main, /contextIsolation:\s*true/);
  assert.match(main, /nodeIntegration:\s*false/);
  assert.match(main, /sandbox:\s*true/);
  assert.match(main, /app\.requestSingleInstanceLock\(\)/);
  assert.match(main, /lodhainspiro/);
  assert.match(preload, /contextBridge\.exposeInMainWorld/);
  assert.equal(pkg.devDependencies.electron, '45.8.2');
});
