import test from 'node:test';
import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
const root=path.resolve(path.dirname(fileURLToPath(import.meta.url)),'..');
const read=name=>readFile(path.join(root,name),'utf8');
test('Inspiro Tasks is connected to the application',async()=>{
 const html=await read('index.html'),app=await read('app.js'),sw=await read('sw.js');
 assert.match(html,/data-page="tasks"/);
 assert.match(html,/tasks\.js\?v=8\.0\.0/);
 assert.match(html,/tasks\.css\?v=8\.0\.0/);
 assert.match(app,/case'tasks':window\.InspiroTasks\.mount/);
 assert.match(app,/APP_VERSION = '8\.0\.0'/);
 assert.match(sw,/tasks\.js\?v=8\.0\.0/);
});
test('Tasks contains smart lists and full task properties',async()=>{
 const js=await read('tasks.js');
 for(const term of ["'newTask' in d","'newList' in d","'clearTag' in d","'notifications' in d",'today','scheduled','flagged','completed','Assigned to Me','repeat_rule','parent_id','priority','tags','data-task-form','data-list-form','data-sub-form','data-undo','data-notifications'])assert.ok(js.includes(term),'missing '+term);
});
test('Tasks use owner-scoped database tables and RLS',async()=>{
 const sql=await read('database/20261224090000_lodha_inspiro_6_0_0_tasks.sql');
 for(const term of ['inspiro_task_lists','inspiro_tasks','inspiro_task_attachments','enable row level security','auth.uid()','unique (id, owner_id)'])assert.ok(sql.toLowerCase().includes(term.toLowerCase()),'missing '+term);
 assert.doesNotMatch(sql,/user_metadata/i);
});
test('Files is renamed without changing its existing page route',async()=>{
 const html=await read('index.html'),app=await read('app.js');
 assert.match(html,/data-page="files"[^>]*>[\s\S]*?<span class="nav-label">Files<\/span>/);
 assert.match(app,/pageHeading\('Files'/);
});
