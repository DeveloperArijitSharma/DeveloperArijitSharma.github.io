import test from 'node:test';
import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
const root=path.resolve(path.dirname(fileURLToPath(import.meta.url)),'..');
const read=name=>readFile(path.join(root,name),'utf8');
test('Files enhancements preserve the existing storage implementation',async()=>{
 const app=await read('app.js'),css=await read('features-6.css');
 for(const term of ["fileFilter==='recent'","fileFilter==='starred'","files-view-list","files-view-gallery","previewInspiroFile","files-delete-selected","files-download-selected","data-file-select"])assert.ok(app.includes(term),'missing '+term);
 assert.match(css,/files-view-list/);assert.match(css,/files-preview-frame/);
});
test('Messages adds actions using the existing message fields',async()=>{
 const app=await read('app.js'),schema=await read('database/supabase_messaging_schema.sql'),css=await read('features-6.css');
 for(const term of ['message-react','message-edit','message-delete','chat-search','message-search','reactions','deleted_at','edited_at'])assert.ok(app.includes(term),'missing '+term);
 assert.match(schema,/reactions jsonb/i);assert.match(schema,/deleted_at/i);assert.match(schema,/edited_at/i);
 assert.match(css,/message-reactions/);
});
