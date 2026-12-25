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
 assert.match(app,/Promise\.all\(\[playInspiroIntro\(\),backendReady\]\)/);
 assert.match(app,/void playInspiroIntro\(\)/);
 assert.match(app,/elapsed\/10000/);
 assert.match(css,/\.inspiro-splash-card/);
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
 assert.match(sw,/lodha-inspiro-shell-v800-inspection3/);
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
 assert.match(sw,/lodha-inspiro-shell-v800-inspection3/);
});

test('Loading screen reuses the app brand image, font and staged 10-second sequence',async()=>{
 const html=await read('index.html'),app=await read('app.js'),css=await read('styles.css');
 assert.match(html,/id="inspiro-splash"[\s\S]*?class="auth-card inspiro-splash-card"/);
 assert.match(html,/assets\/brand\/supabase-logo\.svg/);
 assert.match(html,/class="brand-name">Lodha <span>Inspiro<\/span>/);
 assert.match(app,/elapsed\/10000/);
 assert.match(app,/start:0,end:2000,label:'LOADING UI'/);
 assert.match(app,/start:2000,end:4000,label:'APPLYING SETTINGS'/);
 assert.match(app,/start:4000,end:8000,label:'LOADING BACKEND'/);
 assert.match(app,/start:8000,end:10000,label:'LOADING'/);
 assert.match(css,/\.inspiro-splash-card \.auth-brand/);
});
test('Liquid cursor stays visible in performance-lite mode',async()=>{
 const app=await read('app.js'),css=await read('styles.css');
 assert.match(app,/liquid-cursor-off',prefs\.liquidCursor===false/);
 assert.doesNotMatch(app,/if\(performanceLite\|\|!orb/);
 assert.match(css,/body\.performance-lite \.liquid-cursor\{display:block!important/);
 assert.doesNotMatch(css,/body\.performance-lite \.liquid-cursor,[\s\S]{0,80}display:none!important/);
});
test('Planner forms and Messages panes have explicit mobile-safe layout regions',async()=>{
 const app=await read('app.js'),css=await read('styles.css');
 assert.match(app,/class="conversation-items"/);
 assert.match(css,/\.conversation-list\{[\s\S]{0,180}grid-template-rows:auto auto minmax\(0,1fr\)/);
 assert.match(css,/\.message-composer\{display:grid;grid-template-columns:minmax\(0,1fr\) auto auto/);
 assert.match(css,/@media\(max-width:650px\)[\s\S]*?grid-template-rows:150px minmax\(280px,1fr\)/);
 assert.match(css,/\.form-row\{grid-template-columns:repeat\(2,minmax\(0,1fr\)\)/);
});
