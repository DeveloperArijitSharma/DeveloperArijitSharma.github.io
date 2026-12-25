import test from 'node:test';
import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
const root=path.resolve(path.dirname(fileURLToPath(import.meta.url)),'..');
const read=name=>readFile(path.join(root,name),'utf8');
test('8.0.0 role navigation hides admin controls from students',async()=>{
 const app=await read('app.js'),css=await read('styles.css');
 assert.match(app,/if\(item\.dataset\.page==='admin'\)\{item\.hidden=!admin/);
 assert.match(app,/Promise\.all\(\[playInspiroIntro\(\),backendReady\]\)/);
 assert.match(app,/void playInspiroIntro\(\)/);
 assert.match(css,/body:not\(\.admin-mode\) \.nav-item\[data-page="admin"\]\{display:none!important\}/);
});
test('8.0.0 has a minimum ten-second Lodha intro and notification history',async()=>{
 const app=await read('app.js'),html=await read('index.html'),css=await read('styles.css'),logo=await read('assets/brand/supabase-logo.svg');
 assert.match(app,/elapsed\/10000/);
 assert.match(app,/window\.InspiroNotify=notifyInspiro/);
 assert.match(app,/function openNotificationCenter/);
 assert.match(html,/id="inspiro-splash"/);
 assert.match(html,/id="notification-center-open"/);
 assert.match(css,/\.inspiro-splash-progress-track/);
 assert.match(logo,/<svg/);
});
test('8.0.0 uses distinct alarm, calendar, mail and folder icons',async()=>{
 const app=await read('app.js');
 for(const icon of ['calendar-days','calendar-clock','alarm-clock','mail','folder-open'])assert.ok(app.includes("'"+icon+"':"),'missing icon '+icon);
 assert.match(app,/alarm-clock/);
});
test('Tasks, alarms and study reminders feed the common notification centre',async()=>{
 const tasks=await read('tasks.js'),app=await read('app.js');
 assert.match(tasks,/window\.InspiroNotify\('Task reminder'/);
 assert.match(app,/notifyInspiro\('Study reminder'/);
 assert.match(app,/notifyInspiro\('Lodha Inspiro alarm'/);
 assert.match(app,/window\.setInterval\(\(\)=>\{void checkDueAlarms\(\);\},30000\)/);
});
test('the saved Calendar migration uses the private school-role helper',async()=>{
 const sql=await read('database/20261224091000_lodha_inspiro_6_0_0_calendar.sql');
 assert.match(sql,/private\.current_school_role\(\)/);
 assert.doesNotMatch(sql,/public\.current_school_role\(\)/);
});
test('release version and app shell assets are bumped consistently',async()=>{
 const meta=JSON.parse(await read('version.json')),html=await read('index.html'),sw=await read('sw.js'),app=await read('app.js');
 assert.equal(meta.version,'8.0.0');assert.match(app,/APP_VERSION = '8\.0\.0'/);assert.match(html,/v8\.0\.0/);
 assert.match(sw,/lodha-inspiro-shell-v800-inspection3/);assert.match(sw,/lodha-inspiro-mark\.svg/);
});
