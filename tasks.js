(()=> {
'use strict';
const esc=v=>String(v==null?'':v).replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
const uid=()=>crypto&&crypto.randomUUID?crypto.randomUUID():'task-'+Date.now()+'-'+Math.random().toString(36).slice(2);
const day=v=>{if(!v)return'';const d=new Date(v);return isNaN(d)?'':[d.getFullYear(),String(d.getMonth()+1).padStart(2,'0'),String(d.getDate()).padStart(2,'0')].join('-')};
const today=()=>day(new Date()),labelDate=v=>v?new Intl.DateTimeFormat(undefined,{month:'short',day:'numeric'}).format(new Date(v)):'No due date';
const priority=['None','Low','Medium','High'],storeKey=u=>'lodha-inspiro-tasks-v1:'+u;
let activeRoot=null,activeState=null,reminderTimer=null;
function cloud(s){return !!(s.ctx.live&&s.ctx.client&&s.ctx.userId&&!s.cloudBroken)}
function persist(s){try{localStorage.setItem(storeKey(s.ctx.userId),JSON.stringify({lists:s.lists,tasks:s.tasks,pending:s.pending}))}catch(e){s.info='Device storage is full. Remove older tasks to free space.'}}
function read(s){try{const x=JSON.parse(localStorage.getItem(storeKey(s.ctx.userId))||'{}');s.lists=x.lists||[];s.tasks=x.tasks||[];s.pending=x.pending||[]}catch(e){}}
function queue(s,op){s.pending=s.pending.filter(x=>!(x.table===op.table&&(x.id===op.id||x.row&&op.row&&x.row.id===op.row.id)));s.pending.push(op);s.info='Saved on this device. Changes will sync when you reconnect.';persist(s)}
async function write(s,table,row){
 const record=Object.assign({},row,{owner_id:s.ctx.userId});
 if(cloud(s)&&navigator.onLine){const r=await s.ctx.client.from(table).upsert(record);if(r.error){const message=r.error.message||'';if(/schema cache|could not find the table|does not exist|relation .* does not exist/i.test(message)){s.cloudBroken=true;s.error='Cloud Tasks setup is pending. This task is saved on this device only.';return record}if(/network|fetch|timeout|offline/i.test(message)){queue(s,{kind:'upsert',table,row:record});return record}throw r.error}}
 else if(cloud(s))queue(s,{kind:'upsert',table,row:record});
 return record;
}
async function remove(s,table,id){
 if(cloud(s)&&navigator.onLine){const r=await s.ctx.client.from(table).delete().eq('id',id).eq('owner_id',s.ctx.userId);if(r.error){if(/network|fetch|timeout|offline/i.test(r.error.message||'')){queue(s,{kind:'delete',table,id});return}throw r.error}}
 else if(cloud(s))queue(s,{kind:'delete',table,id});
}
async function sync(s){
 if(!cloud(s)||!navigator.onLine)return;
 for(const op of s.pending){const r=op.kind==='upsert'?await s.ctx.client.from(op.table).upsert(op.row):await s.ctx.client.from(op.table).delete().eq('id',op.id).eq('owner_id',s.ctx.userId);if(r.error)throw r.error}
 s.pending=[];persist(s);
}
function loadCache(s){read(s);draw(s)}
async function load(s){
 s.loading=true;draw(s);
 if(cloud(s)&&navigator.onLine){
  try{await sync(s);
   const pair=await Promise.all([s.ctx.client.from('inspiro_task_lists').select('*').eq('owner_id',s.ctx.userId).order('position'),s.ctx.client.from('inspiro_tasks').select('*').eq('owner_id',s.ctx.userId).order('sort_order'),s.ctx.client.from('inspiro_task_attachments').select('*').eq('owner_id',s.ctx.userId)]);
   if(pair[0].error)throw pair[0].error;if(pair[1].error)throw pair[1].error;if(pair[2].error)throw pair[2].error;
   s.lists=pair[0].data||[];s.tasks=pair[1].data||[];s.attachments=pair[2].data||[];
   const fr=await s.ctx.client.from('file_manager_files').select('id,name,storage_path').order('created_at',{ascending:false}).limit(100);
   s.files=fr.error?[]:(fr.data||[]);
   if(s.ctx.role==='student')await assignments(s);
   s.info='Tasks synced with your workspace.';persist(s);
  }catch(e){if(/schema cache|could not find the table|does not exist|relation .* does not exist/i.test(e.message||'')){s.cloudBroken=true;s.error='Tasks database setup is pending.';s.info='Tasks are available in local mode for now. Cloud sync starts after the 6.0.0 database migration is applied.'}else{s.error='Cloud sync could not finish: '+e.message;s.info='Your saved copy is still available on this device.'}}
 }else s.info=cloud(s)?'Offline mode — showing saved tasks.':'Demo mode — saved in this browser.';
 s.loading=false;persist(s);draw(s);
}
async function assignments(s){
 const c=s.ctx.client,u=s.ctx.userId,cr=await c.from('classroom_courses').select('id,name');if(cr.error)throw cr.error;
 const ids=(cr.data||[]).map(x=>x.id);if(!ids.length){s.assignments=[];return}
 const rs=await Promise.all([c.from('classroom_enrollments').select('course_id').eq('student_id',u).in('course_id',ids),c.from('classroom_assignments').select('id,course_id,title,description,due_at').in('course_id',ids).order('due_at'),c.from('classroom_submissions').select('assignment_id').eq('student_id',u)]);
 rs.forEach(x=>{if(x.error)throw x.error});const enrolled=new Set((rs[0].data||[]).map(x=>x.course_id));s.submitted=new Set((rs[2].data||[]).map(x=>x.assignment_id));s.assignments=(rs[1].data||[]).filter(x=>enrolled.has(x.course_id)).map(x=>Object.assign({},x,{course_name:(cr.data.find(c=>c.id===x.course_id)||{}).name||'Classroom'}));
}
function filtered(s){
 let a=s.tasks.filter(x=>!x.parent_id);
 if(s.view==='today')a=a.filter(x=>!x.completed&&day(x.due_at)===today());
 if(s.view==='scheduled')a=a.filter(x=>!x.completed&&x.due_at);
 if(s.view==='all')a=a.filter(x=>!x.completed);
 if(s.view==='flagged')a=a.filter(x=>!x.completed&&x.flagged);
 if(s.view==='completed')a=a.filter(x=>x.completed);
 if(s.view.indexOf('list:')===0)a=a.filter(x=>!x.completed&&x.list_id===s.view.slice(5));
 if(s.query){const q=s.query.toLowerCase();a=a.filter(x=>(x.title+' '+(x.notes||'')+' '+(x.tags||[]).join(' ')).toLowerCase().includes(q))}
 if(s.tag)a=a.filter(x=>(x.tags||[]).includes(s.tag));
 if(s.sort==='priority')a.sort((x,y)=>Number(y.priority)-Number(x.priority));
 else if(s.sort==='title')a.sort((x,y)=>x.title.localeCompare(y.title));
 else a.sort((x,y)=>(x.due_at||'9999').localeCompare(y.due_at||'9999')||Number(x.sort_order)-Number(y.sort_order));
 return a;
}
function listTitle(s){const names={today:'Today',scheduled:'Scheduled',all:'All',flagged:'Flagged',completed:'Completed',assigned:'Assigned to Me'};return names[s.view]||(s.lists.find(x=>x.id===s.view.slice(5))||{}).name||'Tasks'}
function count(s,v){const old=s.view;s.view=v;const n=filtered(s).length;s.view=old;return n}
function taskCard(s,t){
 const kids=s.tasks.filter(x=>x.parent_id===t.id),files=(s.attachments||[]).filter(x=>x.task_id===t.id).map(x=>s.files.find(f=>f.id===x.file_id)).filter(Boolean),over=t.due_at&&new Date(t.due_at)<new Date()&&!t.completed;
 let out='<article class="in-task-card" draggable="true" data-drop="'+esc(t.id)+'"><button class="in-task-check '+(t.completed?'checked':'')+'" data-done="'+esc(t.id)+'" aria-label="Complete task">'+(t.completed?'✓':'')+'</button><div class="in-task-main"><button class="in-task-title" data-edit="'+esc(t.id)+'">'+esc(t.title)+'</button><div class="in-task-meta"><span class="'+(over?'overdue':'')+'">'+esc(labelDate(t.due_at))+'</span>'+(t.priority?'<span class="in-task-priority p'+t.priority+'">'+priority[t.priority]+'</span>':'')+(kids.length?'<button data-expand="'+esc(t.id)+'">'+kids.filter(x=>x.completed).length+'/'+kids.length+' subtasks</button>':'')+'</div>'+(t.notes?'<p class="in-task-notes">'+esc(t.notes)+'</p>':'')+((t.tags||[]).length?'<div class="in-task-tags">'+t.tags.map(x=>'<button data-tag="'+esc(x)+'">#'+esc(x)+'</button>').join('')+'</div>':'')+(files.length?'<div class="in-task-files">'+files.map(x=>'<button data-file="'+esc(x.id)+'">'+esc(x.name)+'</button>').join('')+'</div>':'');
 if(s.expanded.has(t.id))out+='<div class="in-task-subtasks">'+kids.map(k=>'<div><button class="in-task-check mini '+(k.completed?'checked':'')+'" data-done="'+esc(k.id)+'">'+(k.completed?'✓':'')+'</button><span class="'+(k.completed?'subdone':'')+'">'+esc(k.title)+'</span><button data-edit="'+esc(k.id)+'">Edit</button></div>').join('')+'<button class="in-task-add-sub" data-add-sub="'+esc(t.id)+'">+ Add subtask</button></div>';
 return out+'</div><div class="in-task-actions"><button data-flag="'+esc(t.id)+'" aria-label="Flag task">'+(t.flagged?'⚑':'⚐')+'</button><button data-expand="'+esc(t.id)+'" aria-label="Toggle subtasks">⌄</button><button data-edit="'+esc(t.id)+'" aria-label="Edit task">···</button><button data-delete="'+esc(t.id)+'" aria-label="Delete task">×</button></div></article>';
}
function draw(s){
 const views=[['today','Today'],['scheduled','Scheduled'],['all','All'],['flagged','Flagged'],['completed','Completed']];if(s.ctx.role==='student')views.push(['assigned','Assigned to Me']);
 const nav=views.map(x=>'<button class="in-task-sideitem '+(s.view===x[0]?'active':'')+'" data-view="'+x[0]+'"><span>'+x[1]+'</span><b>'+(x[0]==='assigned'?s.assignments.filter(a=>!s.submitted.has(a.id)).length:count(s,x[0]))+'</b></button>').join('');
 const lists=s.lists.map(l=>'<div class="in-task-listrow"><button class="in-task-sideitem '+(s.view==='list:'+l.id?'active':'')+'" data-view="list:'+esc(l.id)+'"><i style="--list-color:'+esc(l.color||'#16845d')+'"></i><span>'+esc(l.name)+'</span><b>'+s.tasks.filter(t=>!t.completed&&!t.parent_id&&t.list_id===l.id).length+'</b></button><button data-list-edit="'+esc(l.id)+'" aria-label="Edit list">···</button></div>').join('');
 const rows=filtered(s),assigned=s.assignments.filter(x=>!s.submitted.has(x.id)),body=s.view==='assigned'?assigned.map(a=>'<article class="in-task-assignment"><div><strong>'+esc(a.title)+'</strong><small>'+esc(a.course_name)+' · Due '+esc(labelDate(a.due_at))+'</small><p>'+esc(a.description||'Open Classroom for instructions and submission.')+'</p></div><button class="in-task-secondary" data-open-classroom>Open Classroom</button></article>').join(''):rows.map(t=>taskCard(s,t)).join('');
 const empty=body?'':'<div class="in-task-empty"><strong>'+(s.view==='assigned'?'You are all caught up.':'Nothing here yet')+'</strong><p>'+(s.view==='assigned'?'New classroom assignments will appear here.':'Add a task or choose another list.')+'</p><button class="in-task-primary" data-new-task>+ New task</button></div>';
 s.root.innerHTML='<div class="in-tasks-page"><header class="in-tasks-heading"><div><small>LODHA INSPIRO · PERSONAL PRODUCTIVITY</small><h1>Inspiro Tasks</h1><p>Plan your work, remember the details and keep moving.</p></div><div><button class="in-task-secondary" data-notifications>Enable reminders</button><button class="in-task-primary" data-new-task>+ New task</button></div></header>'+(s.error?'<div class="in-task-alert">'+esc(s.error)+'</div>':'')+(s.info?'<div class="in-task-info">'+esc(s.info)+'</div>':'')+(s.undo?'<div class="in-task-undo">Task changed. <button data-undo>Undo</button></div>':'')+'<div class="in-tasks-layout"><aside><div class="in-task-side-label">SMART LISTS</div>'+nav+'<div class="in-task-lists-heading">MY LISTS <button data-new-list>+</button></div>'+(lists||'<p class="in-task-muted">Create a list for a subject or project.</p>')+'<button class="in-task-new-list" data-new-list>+ Create a list</button><div class="in-task-sync">'+(s.loading?'Loading…':s.pending.length?s.pending.length+' changes waiting to sync':cloud(s)?'Cloud sync enabled':'Saved on this device')+'</div></aside><section class="in-tasks-content"><div class="in-tasks-toolbar"><div><h2>'+esc(listTitle(s))+'</h2><p>'+(s.view==='assigned'?'Assignments from your enrolled classes':rows.length+' tasks')+'</p></div><div><input type="search" data-search placeholder="Search tasks…" value="'+esc(s.query)+'"><select data-sort><option value="due" '+(s.sort==='due'?'selected':'')+'>Due date</option><option value="priority" '+(s.sort==='priority'?'selected':'')+'>Priority</option><option value="title" '+(s.sort==='title'?'selected':'')+'>Name</option></select></div></div>'+(s.tag?'<div class="in-task-filter">Tag: #'+esc(s.tag)+' <button data-clear-tag>×</button></div>':'')+body+empty+'</section></div>'+(s.editor!==null?editor(s):'')+(s.listEditor!==null?listEditor(s):'')+(s.subParent?subEditor():'')+'</div>';
}
function editor(s){
 const t=s.editor||{},files=s.files||[],attached=(s.attachments||[]).filter(x=>x.task_id===t.id).map(x=>x.file_id),kids=t.id?s.tasks.filter(x=>x.parent_id===t.id):[];
 return '<div class="in-task-backdrop" data-backdrop="task"><form class="in-task-modal" data-task-form><header><div><small>'+ (t.id?'TASK DETAILS':'NEW TASK')+'</small><h2>'+(t.id?'Edit task':'Create a task')+'</h2></div><button type="button" data-close="task">×</button></header><label>Title<input name="title" required maxlength="140" value="'+esc(t.title||'')+'" placeholder="What do you need to do?"></label><label>Notes<textarea name="notes" rows="3">'+esc(t.notes||'')+'</textarea></label><div class="in-task-form-grid"><label>List<select name="list_id"><option value="">Tasks</option>'+s.lists.map(l=>'<option value="'+esc(l.id)+'" '+(t.list_id===l.id?'selected':'')+'>'+esc(l.name)+'</option>').join('')+'</select></label><label>Due date and time<input type="datetime-local" name="due_at" value="'+esc(t.due_at?new Date(t.due_at).toLocaleString('sv-SE').replace(' ','T').slice(0,16):'')+'"></label><label>Priority<select name="priority">'+priority.map((p,i)=>'<option value="'+i+'" '+(Number(t.priority||0)===i?'selected':'')+'>'+p+'</option>').join('')+'</select></label><label>Repeat<select name="repeat_rule">'+[['none','Never'],['daily','Daily'],['weekly','Weekly'],['monthly','Monthly']].map(x=>'<option value="'+x[0]+'" '+((t.repeat_rule||'none')===x[0]?'selected':'')+'>'+x[1]+'</option>').join('')+'</select></label></div><label>Tags<input name="tags" value="'+esc((t.tags||[]).join(', '))+'" placeholder="homework, science, revision"></label>'+(files.length?'<label>Attach from Files<select name="attachments" multiple size="4">'+files.map(f=>'<option value="'+esc(f.id)+'" '+(attached.includes(f.id)?'selected':'')+'>'+esc(f.name)+'</option>').join('')+'</select></label>':'')+'<label class="in-task-flag-label"><input name="flagged" type="checkbox" '+(t.flagged?'checked':'')+'> Flag this task</label>'+(kids.length?'<div class="in-task-kids"><strong>Subtasks</strong>'+kids.map(k=>'<div>'+esc(k.title)+' <button type="button" data-done="'+esc(k.id)+'">'+(k.completed?'Reopen':'Complete')+'</button></div>').join('')+'</div>':'')+'<footer><button type="button" class="in-task-secondary" data-close="task">Cancel</button><button type="submit" class="in-task-primary">Save task</button></footer></form></div>';
}
function listEditor(s){const l=s.listEditor||{};return '<div class="in-task-backdrop" data-backdrop="list"><form class="in-task-modal" data-list-form><header><div><small>MY LISTS</small><h2>'+(l.id?'Edit list':'Create a list')+'</h2></div><button type="button" data-close="list">×</button></header><label>List name<input name="name" required maxlength="60" value="'+esc(l.name||'')+'"></label><label>List colour<input name="color" type="color" value="'+esc(l.color||'#16845d')+'"></label><footer>'+(l.id?'<button type="button" class="in-task-danger" data-delete-list="'+esc(l.id)+'">Delete list</button>':'')+'<button type="button" class="in-task-secondary" data-close="list">Cancel</button><button class="in-task-primary">Save list</button></footer></form></div>'}
function subEditor(){return '<div class="in-task-backdrop" data-backdrop="sub"><form class="in-task-modal" data-sub-form><header><h2>Add subtask</h2><button type="button" data-close="sub">×</button></header><label>Subtask title<input name="title" required maxlength="140"></label><footer><button type="button" data-close="sub">Cancel</button><button class="in-task-primary">Add subtask</button></footer></form></div>'}
function bind(root){
 if(root.dataset.tasksBound)return;root.dataset.tasksBound='1';
 root.addEventListener('click',e=>{const s=stateFor(root);if(s)click(s,e)});
 root.addEventListener('submit',e=>{const s=stateFor(root);if(s)submit(s,e)});
 root.addEventListener('change',e=>{const s=stateFor(root);if(s&&e.target.matches('[data-sort]')){s.sort=e.target.value;draw(s)}});
 root.addEventListener('input',e=>{const s=stateFor(root);if(s&&e.target.matches('[data-search]')){s.query=e.target.value;drawSearch(s)}});
 root.addEventListener('dragstart',e=>{const s=stateFor(root),a=e.target.closest('[data-drop]');if(s&&a){s.drag=a.dataset.drop;e.dataTransfer.effectAllowed='move'}});
 root.addEventListener('dragover',e=>{if(e.target.closest('[data-drop]'))e.preventDefault()});
 root.addEventListener('drop',e=>{const s=stateFor(root);if(s)drop(s,e)});
 window.addEventListener('online',()=>{const s=stateFor(root);if(s&&cloud(s))sync(s).then(()=>load(s)).catch(x=>{s.error=x.message;draw(s)})});
}
function stateFor(root){return root.__inspiroTasksState||null}
function drawSearch(s){const q=s.query.toLowerCase();s.root.querySelectorAll('.in-task-card').forEach(card=>{const t=s.tasks.find(x=>x.id===card.dataset.drop);card.hidden=!!q&&!(t.title+' '+(t.notes||'')+' '+(t.tags||[]).join(' ')).toLowerCase().includes(q)})}
async function click(s,e){
 const back=e.target.classList&&e.target.classList.contains('in-task-backdrop')?e.target:null;
 if(back){if(back.dataset.backdrop==='task')s.editor=null;if(back.dataset.backdrop==='list')s.listEditor=null;if(back.dataset.backdrop==='sub')s.subParent=null;draw(s);return}
 const b=e.target.closest('button');if(!b)return;const d=b.dataset;
 try{
 if(d.view){s.view=d.view;s.query='';s.tag='';draw(s)}
 else if(d.newTask){s.editor={list_id:s.view.startsWith('list:')?s.view.slice(5):null};draw(s)}
 else if(d.newList){s.listEditor={};draw(s)}
 else if(d.close){if(d.close==='task')s.editor=null;if(d.close==='list')s.listEditor=null;if(d.close==='sub')s.subParent=null;draw(s)}
 else if(d.edit){s.editor=s.tasks.find(x=>x.id===d.edit)||null;draw(s)}
 else if(d.done)await toggle(s,d.done)
 else if(d.flag){const t=s.tasks.find(x=>x.id===d.flag);if(t){t.flagged=!t.flagged;await update(s,t)}}
 else if(d.expand){s.expanded.has(d.expand)?s.expanded.delete(d.expand):s.expanded.add(d.expand);draw(s)}
 else if(d.addSub){s.subParent=d.addSub;draw(s)}
 else if(d.tag){s.tag=d.tag;draw(s)}
 else if(d.clearTag){s.tag='';draw(s)}
 else if(d.listEdit){s.listEditor=s.lists.find(x=>x.id===d.listEdit)||{};draw(s)}
 else if(d.delete){if(confirm('Delete this task and its subtasks?'))await deleteTask(s,d.delete)}
 else if(d.deleteList)await deleteList(s,d.deleteList)
 else if(d.undo)await undo(s)
 else if(d.notifications){if(!('Notification'in window))throw Error('Notifications are not supported in this browser.');const p=await Notification.requestPermission();s.info=p==='granted'?'Browser reminders enabled.':'Notification permission was not granted.';draw(s)}
 else if(d.openClassroom)document.querySelector('.nav-item[data-page="classwork"]')?.click()
 else if(d.file)await openFile(s,d.file)
 }catch(x){s.error=x.message||'That action could not be completed.';draw(s)}
}
async function submit(s,e){
 const f=e.target;if(f.matches('[data-task-form]')){
  e.preventDefault();const d=new FormData(f),old=s.editor||{},id=old.id||uid(),raw=d.get('due_at');
  const row={...old,id,title:String(d.get('title')||'').trim(),notes:String(d.get('notes')||''),list_id:d.get('list_id')||null,due_at:raw?new Date(raw).toISOString():null,priority:Number(d.get('priority')||0),flagged:d.has('flagged'),repeat_rule:d.get('repeat_rule')||'none',tags:String(d.get('tags')||'').split(',').map(x=>x.trim().replace(/^#/,'')).filter(Boolean).slice(0,15),parent_id:old.parent_id||null,completed:!!old.completed,completed_at:old.completed_at||null,sort_order:Number(old.sort_order||Date.now()),updated_at:new Date().toISOString()};
  if(!row.title)return;try{const saved=await write(s,'inspiro_tasks',row);s.tasks=s.tasks.some(x=>x.id===id)?s.tasks.map(x=>x.id===id?saved:x):[saved].concat(s.tasks);const ids=Array.from(f.querySelector('[name=attachments]')?.selectedOptions||[]).map(x=>x.value);await attachments(s,id,ids);s.editor=null;s.info=s.cloudBroken?'Saved on this device only.':'Task saved.';persist(s);draw(s)}catch(x){s.error=x.message;draw(s)}
 }else if(f.matches('[data-list-form]')){
  e.preventDefault();const d=new FormData(f),old=s.listEditor||{},row={...old,id:old.id||uid(),name:String(d.get('name')||'').trim(),color:d.get('color')||'#16845d',position:Number(old.position==null?s.lists.length:old.position)};if(!row.name)return;try{const saved=await write(s,'inspiro_task_lists',row);s.lists=s.lists.some(x=>x.id===row.id)?s.lists.map(x=>x.id===row.id?saved:x):s.lists.concat(saved);s.view='list:'+row.id;s.listEditor=null;persist(s);draw(s)}catch(x){s.error=x.message;draw(s)}
 }else if(f.matches('[data-sub-form]')){
  e.preventDefault();const title=String(new FormData(f).get('title')||'').trim(),parent=s.tasks.find(x=>x.id===s.subParent);if(!title||!parent)return;try{const row={id:uid(),title,notes:'',list_id:parent.list_id,parent_id:parent.id,due_at:null,priority:0,flagged:false,repeat_rule:'none',tags:[],sort_order:s.tasks.filter(x=>x.parent_id===parent.id).length,completed:false};s.tasks.push(await write(s,'inspiro_tasks',row));s.expanded.add(parent.id);s.subParent=null;persist(s);draw(s)}catch(x){s.error=x.message;draw(s)}
 }
}
async function attachments(s,taskId,fileIds){if(!cloud(s))return;const existing=await s.ctx.client.from('inspiro_task_attachments').select('*').eq('owner_id',s.ctx.userId).eq('task_id',taskId);if(existing.error)throw existing.error;const rows=existing.data||[],wanted=new Set(fileIds);for(const a of rows.filter(x=>!wanted.has(x.file_id)))await remove(s,'inspiro_task_attachments',a.id);for(const fid of wanted)if(!rows.some(x=>x.file_id===fid))await write(s,'inspiro_task_attachments',{id:uid(),task_id:taskId,file_id:fid})}
async function toggle(s,id){
 const t=s.tasks.find(x=>x.id===id);if(!t)return;const old={...t};t.completed=!t.completed;t.completed_at=t.completed?new Date().toISOString():null;await update(s,t);
 if(t.completed&&t.repeat_rule&&t.repeat_rule!=='none'&&t.due_at){const d=new Date(t.due_at);if(t.repeat_rule==='daily')d.setDate(d.getDate()+1);if(t.repeat_rule==='weekly')d.setDate(d.getDate()+7);if(t.repeat_rule==='monthly')d.setMonth(d.getMonth()+1);const copy={...t,id:uid(),completed:false,completed_at:null,due_at:d.toISOString(),sort_order:Date.now(),created_at:new Date().toISOString()};s.tasks.unshift(await write(s,'inspiro_tasks',copy))}
 s.undo={kind:'restore',row:old};persist(s);draw(s)
}
async function update(s,t){const x=await write(s,'inspiro_tasks',{...t,updated_at:new Date().toISOString()});s.tasks=s.tasks.map(a=>a.id===t.id?x:a);persist(s);draw(s)}
async function deleteTask(s,id){const rows=s.tasks.filter(x=>x.id===id||x.parent_id===id);for(const x of rows)await remove(s,'inspiro_tasks',x.id);s.tasks=s.tasks.filter(x=>!rows.some(y=>y.id===x.id));s.undo={kind:'restoreMany',rows};persist(s);draw(s)}
async function undo(s){if(!s.undo)return;const u=s.undo;if(u.kind==='restore'){const row=await write(s,'inspiro_tasks',u.row);s.tasks=s.tasks.map(x=>x.id===row.id?row:x)}else for(const row of u.rows)s.tasks.unshift(await write(s,'inspiro_tasks',row));s.undo=null;persist(s);draw(s)}
async function deleteList(s,id){if(!confirm('Delete this list? Its tasks will move to All.'))return;for(const t of s.tasks.filter(x=>x.list_id===id)){t.list_id=null;await write(s,'inspiro_tasks',t)}await remove(s,'inspiro_task_lists',id);s.tasks=s.tasks.map(x=>x.list_id===id?{...x,list_id:null}:x);s.lists=s.lists.filter(x=>x.id!==id);s.view='all';s.listEditor=null;persist(s);draw(s)}
async function openFile(s,id){const f=s.files.find(x=>x.id===id);if(!f)throw Error('File not found.');const r=await s.ctx.client.storage.from('file-manager').createSignedUrl(f.storage_path,120);if(r.error)throw r.error;window.open(r.data.signedUrl,'_blank','noopener,noreferrer')}
async function drop(s,e){if(!s.drag)return;const target=e.target.closest('[data-drop]');if(!target||target.dataset.drop===s.drag)return;e.preventDefault();const arr=filtered(s),a=arr.findIndex(x=>x.id===s.drag),b=arr.findIndex(x=>x.id===target.dataset.drop);if(a<0||b<0)return;const item=arr.splice(a,1)[0];arr.splice(b,0,item);for(let i=0;i<arr.length;i++){arr[i].sort_order=i;await write(s,'inspiro_tasks',arr[i])}s.drag=null;persist(s);draw(s)}
async function checkDue(s){if(!('Notification'in window)||Notification.permission!=='granted')return;for(const t of s.tasks){if(t.completed||!t.due_at||t.due_notification_sent_at||new Date(t.due_at)>new Date())continue;new Notification('Inspiro Tasks',{body:t.title,tag:'in-tasks-'+t.id});t.due_notification_sent_at=new Date().toISOString();if(cloud(s))await write(s,'inspiro_tasks',t)}persist(s)}
function mount(root,ctx){const s={root,ctx:ctx||{},lists:[],tasks:[],files:[],attachments:[],assignments:[],submitted:new Set(),pending:[],view:'today',query:'',sort:'due',tag:'',expanded:new Set(),editor:null,listEditor:null,subParent:null,undo:null,info:'',error:'',loading:true,cloudBroken:false};activeRoot=root;activeState=s;root.__inspiroTasksState=s;bind(root);loadCache(s);load(s);if(!reminderTimer)reminderTimer=setInterval(()=>{if(activeState)checkDue(activeState).catch(()=>{})},60000)}
window.InspiroTasks={mount};
})();