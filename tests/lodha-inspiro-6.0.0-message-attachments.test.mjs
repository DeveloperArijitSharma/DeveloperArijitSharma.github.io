import test from 'node:test';
import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
const root=path.resolve(path.dirname(fileURLToPath(import.meta.url)),'..');
const read=name=>readFile(path.join(root,name),'utf8');
test('Messages attach only school-shared Files using existing storage permissions',async()=>{
 const app=await read('app.js'),sql=await read('database/20261224092000_lodha_inspiro_6_0_0_message_attachments.sql');
 assert.match(app,/message-attach-file/);assert.match(app,/visibility==='school'/);assert.match(app,/open-message-attachment/);assert.match(app,/attachments/);
 assert.match(sql,/add column if not exists attachments jsonb/i);assert.match(sql,/jsonb_typeof\(attachments\)='array'/i);
});
