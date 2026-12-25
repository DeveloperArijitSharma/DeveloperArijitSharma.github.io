import test from 'node:test';
import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
const root=path.resolve(path.dirname(fileURLToPath(import.meta.url)),'..');
const read=name=>readFile(path.join(root,name),'utf8');

test('8.0.0 inspection startup is branded and held for eight seconds',async()=>{
 const html=await read('index.html'),app=await read('app.js'),css=await read('features-6.css');
 assert.match(html,/id="inspiro-startup"/);
 assert.match(html,/assets\/brand\/inspiro-pwa\.svg/);
 assert.match(app,/sleep\(Math\.max\(0,8000-/);
 assert.match(css,/startupProgress 8s linear/);
 assert.match(html,/v8\.0\.0 · INSPECTION/);
});

test('student navigation hides school administration',async()=>{
 const app=await read('app.js'),css=await read('features-6.css');
 assert.match(app,/hasSchoolWorkspaceAccess\(\)/);
 assert.match(app,/adminNav\.classList\.toggle\('role-hidden',!canSeeSchoolTools\)/);
 assert.match(css,/\.role-hidden\{display:none!important\}/);
});

test('notification centre is persisted, role-scoped and live-updated',async()=>{
 const html=await read('index.html'),app=await read('app.js'),sql=await read('database/20261225090000_lodha_inspiro_8_0_0_foundation.sql');
 assert.match(html,/id="notifications-button"/);
 assert.match(app,/from\('inspiro_notifications'\)/);
 assert.match(app,/postgres_changes/);
 assert.match(sql,/enable row level security/i);
 assert.match(sql,/recipient_id = \(select auth\.uid\(\)\)/i);
 assert.match(sql,/inspiro_notify_classroom_submission_review/i);
});

test('Classroom student and admin feedback flows are wired',async()=>{
 const app=await read('app.js'),sql=await read('database/20261225090000_lodha_inspiro_8_0_0_foundation.sql');
 assert.match(app,/studentReviews/);
 assert.match(app,/classwork-feedback/);
 assert.match(app,/role!=='admin'&&course\.teacher_id!==userId\(\)/);
 assert.match(sql,/Course teachers and admins create reviews/);
 assert.match(sql,/private\.is_school_admin\(\)/);
});

test('Alarms show a live analogue and digital local clock',async()=>{
 const app=await read('app.js'),css=await read('features-6.css');
 assert.match(app,/data-clock-hand="hour"/);
 assert.match(app,/updateInspiroClock\(\)/);
 assert.match(css,/\.clock-face/);
});
