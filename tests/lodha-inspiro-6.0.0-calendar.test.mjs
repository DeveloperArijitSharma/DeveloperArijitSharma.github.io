import test from 'node:test';
import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
const root=path.resolve(path.dirname(fileURLToPath(import.meta.url)),'..');
const read=name=>readFile(path.join(root,name),'utf8');
test('Calendar is connected and responsive',async()=>{
 const html=await read('index.html'),app=await read('app.js'),css=await read('calendar.css'),js=await read('calendar.js');
 assert.match(html,/data-page="calendar"/);assert.match(html,/calendar\.js\?v=8\.0\.0/);assert.match(app,/case'calendar':window\.InspiroCalendar\.mount/);
 for(const item of ["'calToday' in d","'calPrev' in d","'calNext' in d",'month','week','day','agenda','year','repeat_rule','inspiro_tasks','classroom_assignments','data-cal-form'])assert.ok(js.includes(item),'missing '+item);
 assert.match(css,/@media\(max-width:650px\)/);
});
test('Calendar database has private personal rows and staff-only school creation',async()=>{
 const sql=await read('database/20261224091000_lodha_inspiro_6_0_0_calendar.sql');
 assert.match(sql,/enable row level security/i);assert.match(sql,/owner_id=\(select auth\.uid\(\)\)/i);assert.match(sql,/current_school_role\(\)/i);
});
