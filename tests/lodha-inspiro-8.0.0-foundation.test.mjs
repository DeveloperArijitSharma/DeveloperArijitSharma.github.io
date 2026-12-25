import test from 'node:test';
import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
const root=path.resolve(path.dirname(fileURLToPath(import.meta.url)),'..');
const read=name=>readFile(path.join(root,name),'utf8');

test('8.0.0 keeps the branded intro for both authentication states',async()=>{
 const html=await read('index.html'),app=await read('app.js'),css=await read('styles.css');
 assert.match(html,/id="inspiro-splash"/);
 assert.match(app,/await playInspiroIntro\(\)/);
 assert.match(app,/void playInspiroIntro\(\)/);
 assert.match(app,/now-started\)\/8200/);
 assert.match(css,/\.inspiro-splash-progress-track/);
 assert.match(html,/v8\.0\.0 · INSPECTION/);
});

test('students cannot see School Admin navigation',async()=>{
 const app=await read('app.js'),css=await read('styles.css');
 assert.match(app,/if\(item\.dataset\.page==='admin'\)\{item\.hidden=!admin/);
 assert.match(css,/body:not\(\.admin-mode\) \.nav-item\[data-page="admin"\]\{display:none!important\}/);
});

test('cloud notifications merge into the existing centre and use realtime updates',async()=>{
 const app=await read('app.js'),html=await read('index.html'),sql=await read('database/20261225090000_lodha_inspiro_8_0_0_foundation.sql');
 assert.match(html,/id="notification-center-open"/);
 assert.match(app,/function notificationRows\(\)/);
 assert.match(app,/refreshCloudNotificationHistory/);
 assert.match(app,/from\('inspiro_notifications'\)/);
 assert.match(app,/postgres_changes/);
 assert.match(app,/archived_at/);
 assert.match(sql,/create table if not exists public\.inspiro_notifications/i);
 assert.match(sql,/recipient_id = \(select auth\.uid\(\)\)/i);
 assert.match(sql,/inspiro_notify_classroom_submission_review/i);
});

test('students can see returned classroom scores and teacher feedback',async()=>{
 const app=await read('app.js'),sql=await read('database/20261225090000_lodha_inspiro_8_0_0_foundation.sql');
 assert.match(app,/studentReviews/);
 assert.match(app,/classwork-feedback/);
 assert.match(app,/role!=='admin'&&course\.teacher_id!==userId\(\)/);
 assert.match(sql,/Course teachers and admins create reviews/);
 assert.match(sql,/private\.is_school_admin\(\)/);
});

test('Alarms page has a live analogue and digital clock',async()=>{
 const app=await read('app.js'),css=await read('features-6.css');
 assert.match(app,/data-clock-hand="hour"/);
 assert.match(app,/updateInspiroClock\(\)/);
 assert.match(css,/\.clock-face/);
});

test('release identifiers are consistently bumped to the inspection build',async()=>{
 const meta=JSON.parse(await read('version.json')),pkg=JSON.parse(await read('package.json'));
 const app=await read('app.js'),html=await read('index.html'),sw=await read('sw.js');
 assert.equal(meta.version,'8.0.0');assert.equal(meta.releaseStage,'development-inspection');assert.equal(meta.isFinalRelease,false);
 assert.equal(pkg.version,'8.0.0');
 assert.match(app,/APP_VERSION = '8\.0\.0'/);assert.match(html,/app\.js\?v=8\.0\.0/);
 assert.match(sw,/lodha-inspiro-shell-v800-inspection1/);
});

test('offline cache reconciles queued mutations with null and range filters',async()=>{
 const app=await read('app.js'),sw=await read('sw.js');
 assert.match(app,/function offlineFilterMatch\(row,params\)/);
 assert.match(app,/value==='is\.null'\)matched=current===null\|\|current===undefined/);
 assert.match(app,/value==='is\.not_null'\)matched=current!==null\&\&current!==undefined/);
 assert.match(app,/value\.startsWith\('gte\.'\)/);
 assert.match(app,/rows=rows\.filter\(row=>offlineFilterMatch\(row,target\.searchParams\)\)/);
 assert.match(app,/window\.addEventListener\('online'/);
 assert.match(app,/function flushOfflineQueue\(\)/);
 assert.match(sw,/lodha-inspiro-shell-v800-inspection1/);
});
