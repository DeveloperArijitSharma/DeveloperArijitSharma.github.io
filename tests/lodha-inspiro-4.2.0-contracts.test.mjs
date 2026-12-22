import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';

const app = readFileSync(new URL('../app.js', import.meta.url), 'utf8');
const styles = readFileSync(new URL('../styles.css', import.meta.url), 'utf8');
const html = readFileSync(new URL('../index.html', import.meta.url), 'utf8');
const config = readFileSync(new URL('../config.js', import.meta.url), 'utf8');
const browserSmoke = readFileSync(new URL('./lodha-inspiro-4.2.0-browser-smoke.test.mjs', import.meta.url), 'utf8');


test('announcement timestamps and open actions render on separate readable lines', () => {
  assert.match(app, /<small>\x27\+fmtDate\(n\.created_at\)\+\x27<\/small><button class="text-button"/);
  assert.match(styles, /\.notice-row small\{display:block;margin-top:5px/);
  assert.match(styles, /\.notice-row \.text-button\{display:inline-flex[\s\S]*?margin-top:7px/);
});

test('hidden alarm day inputs cannot expand the mobile page width', () => {
  assert.match(styles, /\.alarm-days input\{[\s\S]*?width:1px;[\s\S]*?max-width:1px;[\s\S]*?clip-path:inset\(50%\)/);
});

test('parent and guardian panels keep consistent inner spacing', () => {
  assert.match(app, /class="panel-body family-panel-body"/);
  assert.match(styles, /\.family-link-panel > \.family-panel-body\{padding:16px 18px 18px\}/);
  assert.match(styles, /\.family-link-panel > \.panel-header\{padding:16px 18px\}/);
  assert.match(styles, /\.family-link-panel \.family-panel-body p\{width:100%;overflow-wrap:anywhere\}/);
});

test('4.7.0 release marker is consistent', () => {
  assert.match(app, /APP_VERSION\s*=\s*'4\.7\.0'/);
  assert.match(html, /v4\.7\.0/);
  assert.match(html, /app\.js\?v=4\.7\.0/);
});

test('a valid Supabase session takes priority over stale demo state', () => {
  const bootStart = app.indexOf('async function boot()');
  const authStart = app.indexOf('async function handleAuthSubmit', bootStart);
  assert.notEqual(bootStart, -1);
  const boot = app.slice(bootStart, authStart);
  const sessionLookup = boot.indexOf('supa.auth.getSession()');
  const demoFallback = boot.indexOf("localStorage.getItem('lodha_inspiro_demo')==='1'");
  assert.ok(sessionLookup >= 0, 'boot must inspect the Supabase session');
  assert.ok(demoFallback > sessionLookup, 'demo mode must only be considered after Supabase session lookup');
});

test('live role lookup uses the authenticated session identity and database role', () => {
  const start = app.indexOf('async function getSchoolRole()');
  const end = app.indexOf('async function renderAdmin', start);
  const fn = app.slice(start, end);
  assert.match(fn, /session\?\.user\?\.id/);
  assert.match(fn, /school_user_roles/);
  assert.match(fn, /\.eq\('user_id',activeUserId\)/);
});

test('workspace startup resolves roles and isolates demo users', () => {
  const start = app.indexOf('async function showShell()');
  const end = app.indexOf('function toast(', start);
  const fn = app.slice(start, end);
  assert.match(fn, /schoolRole='student'/);
  assert.match(fn, /getSchoolRole\(\)/);
  assert.match(fn, /await getSchoolRole\(\)/);
  assert.match(fn, /updateWorkspaceNavigation\(\)/);
  assert.ok(fn.indexOf('await getSchoolRole()') < fn.indexOf('await renderPage()'), 'role must resolve before first page render');
  assert.match(fn, /function showAuth\(\)[\s\S]*schoolRole='student'/);
});

test('admin staff assignment uses the atomic database RPC', () => {
  assert.match(app, /supa\.rpc\('admin_upsert_school_staff'/);
  assert.match(app, /case'refresh-school-access'/);
});

test('browser config contains no server-side Supabase secret', () => {
  assert.doesNotMatch(config, /sb_secret_[A-Za-z0-9_-]+/);
  assert.doesNotMatch(config, /service[_-]?role\s*[:=]\s*['"][^'"]+['"]/i);
});

test('teacher classwork workflow is wired end to end', () => {
  assert.match(app, /async function renderClasswork\(root\)/);
  assert.match(app, /async function openCreateClassroomCourseModal\(\)/);
  assert.match(app, /async function openCreateClassroomAssignmentModal\(\)/);
  assert.match(app, /async function openClassroomSubmissionsModal\(assignmentId\)/);
  assert.match(app, /supa\.from\('classroom_courses'\)\.insert\(\{teacher_id:userId\(\)/);
  assert.match(app, /supa\.from\('classroom_assignments'\)\.insert\(\{course_id:courseId/);
  assert.match(app, /supa\.from\('classroom_submissions'\)\.select\('assignment_id,student_id,submitted_at,returned_at'\)\.eq\('student_id',userId\(\)\)/);
  assert.match(app, /case'classwork-submissions'/);
});

test('course review and submission access is scoped in the UI', () => {
  assert.match(app, /course\.teacher_id!==userId\(\)/);
  assert.match(app, /myCourseIds\.has\(a\.course_id\)/);
  assert.match(app, /submissions\.some\(x=>x\.assignment_id===a\.id&&x\.student_id===userId\(\)\)/);
});

test('mail form submission has one reachable compose-mail handler', () => {
  const start = app.indexOf('async function handleForms');
  const end = app.indexOf('async function saveProfilePhoto', start);
  const handler = app.slice(start, end);
  const cases = handler.match(/case'compose-mail':/g) || [];
  assert.equal(cases.length, 1, 'the form handler must not contain duplicate compose-mail cases');
  assert.match(handler, /case'compose-mail':await sendSchoolMail\(form\);break;/);
});

const storageSecurity = readFileSync(new URL('../database/lodha-inspiro-4.0.0-storage-role-security.sql', import.meta.url), 'utf8');
const profileSecurity = readFileSync(new URL('../database/lodha-inspiro-4.0.0-profile-identity-security.sql', import.meta.url), 'utf8');

test('storage object authorization uses database-backed school roles', () => {
  assert.match(storageSecurity, /private\.is_school_staff\(\)/);
  assert.match(storageSecurity, /private\.current_school_role\(\)/);
  assert.doesNotMatch(storageSecurity, /auth\.jwt\(\)[\s\S]{0,120}user_metadata/);
  assert.match(storageSecurity, /students and assigned staff read classroom recordings/);
});

test('school profile identity fields cannot be changed by browser users', () => {
  assert.match(profileSecurity, /revoke insert, update, delete on table public\.school_profiles from authenticated/i);
  assert.match(profileSecurity, /grant update \(display_name\) on table public\.school_profiles to authenticated/i);
});

test('assignment open action opens the response form before submit', () => {
  const start = app.indexOf('async function handleActions');
  const end = app.indexOf('async function handleForms', start);
  const handler = app.slice(start, end);
  assert.match(handler, /case'submit-assignment':await openSubmitAssignmentModal\(id\);break;/);
  assert.doesNotMatch(handler, /case'submit-assignment':await saveSubmission/);
});

test('assignment click and submit handlers are separate and correctly wired', () => {
  const actionStart = app.indexOf('async function handleActions');
  const formStart = app.indexOf('async function handleForms');
  const profileStart = app.indexOf('async function saveProfilePhoto', formStart);
  const actions = app.slice(actionStart, formStart);
  const forms = app.slice(formStart, profileStart);
  assert.match(actions, /case'submit-assignment':await openSubmitAssignmentModal\(id\);break;/);
  assert.match(forms, /case'submit-assignment':await saveSubmission\(\$\('#assignment-id'\)\.value,\$\('#assignment-response'\)\.value\);closeModal\(\);break;/);
});


test('school administrators receive a dedicated administration workspace', () => {
  assert.match(app, /if\(schoolRole==='admin'\)await renderAdminDashboard\(root\)/);
  assert.match(app, /function updateWorkspaceNavigation\(\)/);
  assert.match(app, /document\.body\.classList\.toggle\('admin-mode',admin\)/);
  assert.match(app, /SCHOOL ADMINISTRATION/);
  assert.match(app, /School Control Center/);
});

test('teacher announcements accept file attachments and publish metadata', () => {
  assert.match(app, /id="school-notice-file"[^>]*type="file"/);
  assert.match(app, /supa\.storage\.from\('file-manager'\)\.upload\(path,file/);
  assert.match(app, /attachment_path:path,attachment_name:file\.name/);
  assert.match(app, /createSignedUrl\(announcement\.attachment_path,300\)/);
  assert.match(app, /announcement\.attachment_name/);
});


test('browser smoke test selects one unambiguous create-chat action', () => {
  assert.match(browserSmoke, /locator\('\[data-action="create-chat"\]'\)\.first\(\)\.click\(\)/);
  assert.match(browserSmoke, /getByText\('4\.7\.0 QA Chat', \{ exact: true \}\)\.first\(\)\.waitFor\(\)/);
});


const classroomMigration = readFileSync(new URL('../database/lodha-inspiro-4.1.0-classrooms-mail.sql', import.meta.url), 'utf8');
const classroomJoinFixMigration = readFileSync(new URL('../database/lodha-inspiro-4.2.0-classroom-join-fix.sql', import.meta.url), 'utf8');

test('4.2.0 classrooms are class-scoped and support student membership', () => {
  assert.match(classroomMigration, /create table if not exists public\.classroom_enrollments/i);
  assert.match(classroomMigration, /create table if not exists public\.classroom_announcements/i);
  assert.match(classroomMigration, /join_classroom_by_code/);
  assert.match(classroomMigration, /private\.can_access_classroom_course/);
  assert.match(app, /async function openJoinClassroomModal/);
  assert.match(app, /async function openCreateClassroomAnnouncementModal/);
  assert.match(app, /case'join-classroom'/);
  assert.match(app, /case'create-classroom-announcement'/);
});

test('admin page includes a searchable student directory', () => {
  assert.match(app, /student-directory-search/);
  assert.match(app, /school_profiles'\)\.select\('user_id,display_name,email'\)/);
  assert.match(app, /data-student-search=/);
});

test('mail composer supports recipients, rich text and private attachments', () => {
  assert.match(app, /id="mail-cc"/);
  assert.match(app, /id="mail-bcc"/);
  assert.match(app, /id="mail-editor" class="mail-rich-editor" contenteditable="true"/);
  assert.match(app, /data-command="bold"/);
  assert.match(app, /id="mail-font-size"/);
  assert.match(app, /uploadMailAttachments/);
  assert.match(app, /recipient_type:recipient\.type/);
  assert.match(app, /bcc_emails:\[\]/);
});

test('offline support caches Supabase reads and queues supported database writes', () => {
  assert.match(html, /manifest\.webmanifest/);
  assert.match(app, /global:\{fetch:offlineFirstFetch\}/);
  assert.match(app, /async function flushOfflineQueue/);
  assert.match(app, /registerOfflineSupport/);
  assert.match(app, /OFFLINE_DB_NAME/);
});

test('responsive pass prevents native file controls and actions from overflowing', () => {
  assert.match(html, /app\.js\?v=4\.7\.0/);
  const css = readFileSync(new URL('../styles.css', import.meta.url), 'utf8');
  assert.match(css, /input\[type=file\]\{display:block;width:100%;min-width:0;max-width:100%/);
  assert.match(css, /\.sidebar-collapse,\.mobile-menu\{display:inline-grid;place-items:center/);
});


test('school announcement archive opens a full detail view and contains no product release notices', () => {
  assert.match(app, /case'open-announcement'/);
  assert.match(app, /currentAnnouncementRows/);
  assert.match(app, /async function renderAnnouncements\(root\)/);
  assert.doesNotMatch(app, /Lodha Inspiro 4\.0\.0 is now available/);
  assert.doesNotMatch(app, /const releaseNotes=/);
});

test('class rosters are available only through membership-checked RPC wrappers', () => {
  assert.match(classroomMigration, /private\.get_classroom_roster/);
  assert.match(classroomMigration, /private\.join_classroom_by_code/);
  assert.match(classroomMigration, /language sql\s+security invoker/i);
  assert.match(app, /get_classroom_roster/);
});

test('mobile menus preserve breakpoint visibility while keeping control icons centered', () => {
  const css = readFileSync(new URL('../styles.css', import.meta.url), 'utf8');
  assert.match(css, /\.sidebar-collapse\{display:none\}\s*\.mobile-menu\{display:inline-grid/);
  assert.match(css, /place-items:center/);
});


test('parent overview cards keep their content inside padded body regions', () => {
  assert.match(app, /family-panel-body/);
  assert.match(app, /family-linked-body/);
  assert.match(app, /family-student-card/);
  const css = readFileSync(new URL('../styles.css', import.meta.url), 'utf8');
  assert.match(css, /\.family-panel-body\{\s*display:flex/);
  assert.match(css, /\.family-student-card\{min-width:0;max-width:100%;padding:15px\}/);
});

test('shared feature panels provide gutters to direct content outside form wrappers', () => {
  const css = readFileSync(new URL('../styles.css', import.meta.url), 'utf8');
  assert.match(css, /\.feature-form-panel > :not\(\.panel-header\):not\(\.feature-form\):not\(\.panel-body\):not\(\.feature-list\)/);
  assert.match(css, /max-width:calc\(100% - 32px\)/);
  assert.match(css, /\.feature-form-panel > \.form-stack:not\(\.feature-form\)/);
});

test('browser smoke audit covers all main pages at five viewport widths', () => {
  assert.match(browserSmoke, /const auditWidths = \[360, 390, 768, 1024, 1440\]/);
  assert.match(browserSmoke, /for \(const \[pageId\] of pages\)/);
  assert.match(browserSmoke, /badFeaturePanelChildren/);
});


test('stylesheet and application assets bust the previous service-worker cache', () => {
  assert.match(html, /styles\.css\?v=4\.7\.0-auth1/);
  assert.match(html, /app\.js\?v=4\.7\.0-auth1/);
  const serviceWorker = readFileSync(new URL('../sw.js', import.meta.url), 'utf8');
  assert.match(serviceWorker, /lodha-inspiro-shell-v470-ai2-connect1/);
  assert.match(serviceWorker, /styles\.css\?v=4\.7\.0-auth1/);
  assert.match(serviceWorker, /app\.js\?v=4\.7\.0-auth1/);
});


test('parent overview body cards always have explicit inner padding and cache-busted assets', () => {
  const cssText = readFileSync(new URL('../styles.css', import.meta.url), 'utf8');
  assert.match(cssText, /\.family-link-panel>\.family-panel-body\{[^}]*padding:16px!important/s);
  assert.match(cssText, /\.family-linked-body\{[^}]*padding:16px!important/s);
  assert.match(html, /styles\.css\?v=4\.7\.0-auth1/);
  assert.match(html, /app\.js\?v=4\.7\.0-auth1/);
  const worker = readFileSync(new URL('../sw.js', import.meta.url), 'utf8');
  assert.match(worker, /lodha-inspiro-shell-v470-ai2-connect1/);
});

test('form checkboxes do not inherit full-width text-field sizing', () => {
  const cssText = readFileSync(new URL('../styles.css', import.meta.url), 'utf8');
  assert.match(cssText, /input\[type="checkbox"\],input\[type="radio"\]\{[^}]*width:18px!important/s);
  assert.match(cssText, /\.alarm-days input\[type="checkbox"\]\{[^}]*width:1px!important/s);
  assert.match(cssText, /\.alarm-switch input\[type="checkbox"\]\{[^}]*width:0!important/s);
});


test('visually hidden file pickers cannot widen responsive settings pages', () => {
  const cssText = readFileSync(new URL('../styles.css', import.meta.url), 'utf8');
  assert.match(cssText, /\.visually-hidden-input\{[^}]*width:1px!important/s);
  assert.match(cssText, /\.visually-hidden-input\{[^}]*position:absolute!important/s);
});


test('4.2.0 classroom join RPC avoids the output-parameter ambiguity', () => {
  assert.match(classroomJoinFixMigration, /on conflict on constraint classroom_enrollments_course_id_student_id_key do nothing/i);
  assert.doesNotMatch(classroomJoinFixMigration, /on conflict\s*\(course_id,\s*student_id\)/i);
  assert.match(app, /supa\.rpc\('join_classroom_by_code'/);
});

test('Google OAuth uses an explicit same-project redirect and actionable provider errors', () => {
  const start = app.indexOf('async function handleGoogleSignIn');
  const end = app.indexOf('async function fetchReminders', start);
  const handler = app.slice(start, end);
  assert.match(handler, /provider:'google'/);
  assert.match(handler, /skipBrowserRedirect:true/);
  assert.match(handler, /window\.location\.assign\(authorizationUrl\.href\)/);
  assert.match(handler, /authorizationUrl\.origin!==new URL\(projectUrl\)\.origin/);
  assert.match(handler, /provider is not enabled/i);
  assert.match(handler, /auth\/v1\/callback/);
});

test('short auth screens scroll the complete login card instead of vertically cropping it', () => {
  const cssText = readFileSync(new URL('../styles.css', import.meta.url), 'utf8');
  assert.match(cssText, /\.auth-screen\{\s*align-items:flex-start/);
  assert.match(cssText, /\.auth-card\{\s*flex:0 0 auto;\s*margin-block:auto/);
  assert.match(cssText, /#google-signin:disabled/);
});
