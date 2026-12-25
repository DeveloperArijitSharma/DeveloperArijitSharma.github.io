(()=> {
'use strict';
const esc=v=>String(v==null?'':v).replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
const uid=()=>globalThis.crypto?.randomUUID?.()||'cal-'+Date.now()+'-'+Math.random().toString(36).slice(2);
const key=d=>[d.getFullYear(),String(d.getMonth()+1).padStart(2,'0'),String(d.getDate()).padStart(2,'0')].join('-');
const parse=k=>{const [y,m,d]=k.split('-').map(Number);return new Date(y,m-1,d)};
const plus=(d,n)=>{const x=new Date(d);x.setDate(x.getDate()+n);return x};
const startOfWeek=d=>plus(d,-d.getDay());
const monthTitle=d=>new Intl.DateTimeFormat(undefined,{month:'long',year:'numeric'}).format(d);
const dayTitle=d=>new Intl.DateTimeFormat(undefined,{weekday:'long',month:'long',day:'numeric'}).format(d);
const time=v=>v?new Intl.DateTimeFormat(undefined,{hour:'numeric',minute:'2-digit'}).format(new Date(v)):'';
const dateKey=v=>v?key(new Date(v)):'';
const colors={personal:'#16845d',school:'#5487d8',classroom:'#b58a43',tasks:'#8b78d1'};
function mount(root,ctx={}){
 const s={root,ctx,events:[],tasks:[],assignments:[],pending:[],selected:key(new Date()),anchor:new Date(),view:'month',filter:'all',editor:null,detail:null,query:'',error:'',info:'',loading:true,cloudBroken:false};
 root.__inspiroCalendarState=s;bind(root);readCache(s);draw(s);load(s);
}
function current(root){return root.__inspiroCalendarState||null}
function isCloud(s){return !!(s.ctx.live&&s.ctx.client&&s.ctx.userId&&!s.cloudBroken)}
function cacheKey(s){return 'lodha-inspiro-calendar-v1:'+s.ctx.userId}
function saveCache(s){try{localStorage.setItem(cacheKey(s),JSON.stringify({events:s.events,pending:s.pending}))}catch(e){s.info='Device storage is full.'}}
function readCache(s){try{const x=JSON.parse(localStorage.getItem(cacheKey(s))||'{}');s.events=x.events||[];s.pending=x.pending||[]}catch(e){}}
function queue(s,op){s.pending=s.pending.filter(x=>!(x.id===op.id||x.row?.id===op.row?.id));s.pending.push(op);saveCache(s);s.info='Saved on this device. It will sync when you reconnect.'}
async function write(s,row){
 const record={...row,created_by:s.ctx.userId,updated_at:new Date().toISOString()};
 if(isCloud(s)&&navigator.onLine){const r=await s.ctx.client.from('inspiro_calendar_events').upsert(record);if(r.error){if(/fetch|network|timeout|offline/i.test(r.error.message||'')){queue(s,{kind:'upsert',row:record});return record}throw r.error}}
 else if(isCloud(s))queue(s,{kind:'upsert',row:record});
 return record;
}
async function remove(s,id){
 if(isCloud(s)&&navigator.onLine){const r=await s.ctx.client.from('inspiro_calendar_events').delete().eq('id',id);if(r.error){if(/fetch|network|timeout|offline/i.test(r.error.message||'')){queue(s,{kind:'delete',id});return}throw r.error}}
 else if(isCloud(s))queue(s,{kind:'delete',id});
}
async function sync(s){if(!isCloud(s)||!navigator.onLine)return;for(const op of s.pending){const r=op.kind==='upsert'?await s.ctx.client.from('inspiro_calendar_events').upsert(op.row):await s.ctx.client.from('inspiro_calendar_events').delete().eq('id',op.id);if(r.error)throw r.error}s.pending=[];saveCache(s)}
async function load(s){
 if(isCloud(s)&&navigator.onLine){
  try{await sync(s);const r=await s.ctx.client.from('inspiro_calendar_events').select('*').order('start_at');if(r.error)throw r.error;s.events=r.data||[];s.error='';s.info='Calendar synced.';saveCache(s);
   const [tr,cr]=await Promise.all([
    s.ctx.client.from('inspiro_tasks').select('id,title,due_at,completed').eq('owner_id',s.ctx.userId).eq('completed',false).not('due_at','is',null).limit(250),
    s.ctx.client.from('classroom_courses').select('id,name')
   ]);
   if(!tr.error)s.tasks=(tr.data||[]).map(x=>({...x,source:'task'}));
   if(!cr.error){const ids=(cr.data||[]).map(x=>x.id);if(ids.length){const rs=await Promise.all([s.ctx.client.from('classroom_enrollments').select('course_id').eq('student_id',s.ctx.userId).in('course_id',ids),s.ctx.client.from('classroom_assignments').select('id,course_id,title,due_at').in('course_id',ids).not('due_at','is',null)]);if(!rs[0].error&&!rs[1].error){const enrolled=new Set((rs[0].data||[]).map(x=>x.course_id));s.assignments=(rs[1].data||[]).filter(x=>enrolled.has(x.course_id)).map(x=>({...x,course_name:cr.data.find(c=>c.id===x.course_id)?.name||'Classroom',source:'classroom'}))}}}
  }catch(e){if(/schema cache|could not find the table|does not exist|relation .* does not exist/i.test(e.message||'')){s.cloudBroken=true;s.error='Calendar cloud tables are not set up yet.';s.info='You can still create personal events on this device.'}else{s.error='Could not sync calendar: '+e.message;s.info='Showing the saved copy on this device.'}}
 }else s.info=isCloud(s)?'Offline calendar copy.':'Saved in this browser.';
 s.loading=false;draw(s);
}
function isStaff(s){return ['teacher','admin','coordinator','staff','office'].includes(s.ctx.role)}
function occurs(event,dayKey){
 const start=dateKey(event.start_at),target=parse(dayKey),first=parse(start);if(!start||target<first)return false;
 if(event.repeat_until&&dayKey>event.repeat_until)return false;
 if(!event.repeat_rule||event.repeat_rule==='none')return start===dayKey;
 const days=Math.round((target-first)/86400000);
 if(event.repeat_rule==='daily')return true;
 if(event.repeat_rule==='weekly')return days%7===0;
 if(event.repeat_rule==='monthly')return target.getDate()===first.getDate();
 return false;
}
function entries(s,dayKey){
 const ev=s.events.filter(e=>occurs(e,dayKey)).map(e=>({...e,source:e.scope==='school'?'school':'personal',virtual:false}));
 const task=s.tasks.filter(t=>dateKey(t.due_at)===dayKey).map(t=>({id:'task:'+t.id,title:t.title,start_at:t.due_at,source:'tasks',virtual:true}));
 const ass=s.assignments.filter(a=>dateKey(a.due_at)===dayKey).map(a=>({id:'classroom:'+a.id,title:a.title,start_at:a.due_at,description:a.course_name,source:'classroom',virtual:true}));
 return [...ev,...task,...ass].filter(e=>s.filter==='all'||e.source===s.filter).filter(e=>!s.query||((e.title+' '+(e.description||'')).toLowerCase().includes(s.query.toLowerCase()))).sort((a,b)=>(a.start_at||'').localeCompare(b.start_at||''));
}
function chip(e){return '<button class="in-cal-chip '+(e.source==='tasks'?'is-task':e.source==='classroom'?'is-classroom':e.source==='school'?'is-school':'')+'" data-cal-open="'+esc(e.id)+'"><span></span>'+esc(e.title)+'</button>'}
function dayCell(s,d,month){
 const k=key(d),inside=d.getMonth()===month,rows=entries(s,k),max=s.view==='month'?3:6;
 return '<div class="in-cal-day '+(!inside?'outside':'')+' '+(k===key(new Date())?'today':'')+' '+(k===s.selected?'selected':'')+'" data-cal-day="'+k+'"><button class="in-cal-daynum" data-cal-select="'+k+'">'+d.getDate()+'</button><button class="in-cal-add" data-cal-new="'+k+'" aria-label="Add event">+</button><div class="in-cal-dayitems">'+rows.slice(0,max).map(chip).join('')+(rows.length>max?'<small>+'+(rows.length-max)+' more</small>':'')+'</div></div>';
}
function monthGrid(s){
 const d=parse(s.selected),first=new Date(d.getFullYear(),d.getMonth(),1),begin=startOfWeek(first);
 const cells=Array.from({length:42},(_,i)=>dayCell(s,plus(begin,i),d.getMonth())).join('');
 return '<div class="in-cal-month"><div class="in-cal-weekdays">'+['Sun','Mon','Tue','Wed','Thu','Fri','Sat'].map(x=>'<span>'+x+'</span>').join('')+'</div><div class="in-cal-monthgrid">'+cells+'</div></div>';
}
function weekGrid(s){
 const week=startOfWeek(parse(s.selected));
 return '<div class="in-cal-week">'+Array.from({length:7},(_,i)=>{const d=plus(week,i),k=key(d),rows=entries(s,k);return '<section class="in-cal-weekday '+(k===s.selected?'selected':'')+'"><header><button data-cal-select="'+k+'"><small>'+new Intl.DateTimeFormat(undefined,{weekday:'short'}).format(d)+'</small><strong>'+d.getDate()+'</strong></button><button data-cal-new="'+k+'">+</button></header><div>'+rows.map(chip).join('')+'</div></section>'}).join('')+'</div>';
}
function dayAgenda(s){
 const d=parse(s.selected),rows=entries(s,s.selected);
 const items=rows.length?rows.map(e=>{
  const timeText=e.all_day?'All day':time(e.start_at);
  const detail=esc(e.description||e.location||(e.source==='tasks'?'Task due':e.source==='classroom'?'Classroom assignment':e.source==='school'?'School event':'Personal event'));
  const open=e.virtual?'':'<button data-cal-open="'+esc(e.id)+'">Open</button>';
  return '<article class="in-cal-agenda-row"><time>'+esc(timeText)+'</time><div class="in-cal-agenda-dot '+esc(e.source)+'"></div><div><strong>'+esc(e.title)+'</strong><small>'+detail+'</small></div>'+open+'</article>';
 }).join(''):'<div class="in-cal-empty">Nothing scheduled for this day.</div>';
 return '<div class="in-cal-agenda"><div class="in-cal-agenda-heading"><div><small>SELECTED DAY</small><h2>'+esc(dayTitle(d))+'</h2></div><button class="in-task-primary" data-cal-new="'+s.selected+'">+ Add event</button></div>'+items+'</div>';
}
function agendaView(s){
 const start=parse(s.selected),parts=[];
 for(let i=0;i<31;i++){const d=plus(start,i),rows=entries(s,key(d));if(rows.length)parts.push('<section class="in-cal-agenda-group"><h3>'+esc(dayTitle(d))+'</h3>'+rows.map(e=>'<article class="in-cal-agenda-row"><time>'+esc(e.all_day?'All day':time(e.start_at))+'</time><div class="in-cal-agenda-dot '+esc(e.source)+'"></div><div><strong>'+esc(e.title)+'</strong><small>'+esc(e.description||e.location||e.source)+'</small></div>'+(e.virtual?'':'<button data-cal-open="'+esc(e.id)+'">Open</button>')+'</article>').join('')+'</section>')}
 return '<div class="in-cal-agenda">'+(parts.join('')||'<div class="in-cal-empty">No events in the next 31 days.</div>')+'</div>';
}
function yearView(s){
 const year=parse(s.selected).getFullYear();
 return '<div class="in-cal-year">'+Array.from({length:12},(_,m)=>{const d=new Date(year,m,1),begin=startOfWeek(d);return '<section><h3>'+new Intl.DateTimeFormat(undefined,{month:'long'}).format(d)+'</h3><div>'+['S','M','T','W','T','F','S'].map(x=>'<i>'+x+'</i>').join('')+Array.from({length:42},(_,i)=>{const x=plus(begin,i),inside=x.getMonth()===m;return '<button class="'+(inside?'':'outside')+'" data-cal-select="'+key(x)+'" '+(!inside?'tabindex="-1"':'')+'>'+x.getDate()+'</button>'}).join('')+'</div></section>'}).join('')+'</div>';
}
function draw(s){
 const title=s.view==='year'?String(parse(s.selected).getFullYear()):s.view==='month'?monthTitle(parse(s.selected)):s.view==='week'?'Week of '+new Intl.DateTimeFormat(undefined,{month:'short',day:'numeric'}).format(startOfWeek(parse(s.selected))):dayTitle(parse(s.selected));
 const views=[['month','Month'],['week','Week'],['day','Day'],['agenda','Agenda'],['year','Year']];
 const filters=[['all','All'],['personal','Personal'],['school','School'],['classroom','Classroom'],['tasks','Tasks']];
 s.root.innerHTML='<div class="in-cal-page"><header class="in-cal-head"><div><small>LODHA INSPIRO · SCHEDULE</small><h1>Inspiro Calendar</h1><p>Keep school events, deadlines and personal plans together.</p></div><button class="in-task-primary" data-cal-new="'+s.selected+'">+ New event</button></header>'+(s.error?'<div class="in-cal-alert">'+esc(s.error)+'</div>':'')+(s.info?'<div class="in-cal-info">'+esc(s.info)+'</div>':'')+
 '<section class="in-cal-panel"><div class="in-cal-toolbar"><div class="in-cal-nav"><button data-cal-today>Today</button><button data-cal-prev aria-label="Previous">‹</button><button data-cal-next aria-label="Next">›</button><h2>'+esc(title)+'</h2></div><div class="in-cal-viewbuttons">'+views.map(x=>'<button class="'+(s.view===x[0]?'active':'')+'" data-cal-view="'+x[0]+'">'+x[1]+'</button>').join('')+'</div></div><div class="in-cal-filters">'+filters.map(x=>'<button class="'+(s.filter===x[0]?'active':'')+'" data-cal-filter="'+x[0]+'">'+x[1]+'</button>').join('')+'<input type="search" data-cal-search placeholder="Search calendar…" value="'+esc(s.query)+'"></div>'+
 (s.view==='month'?monthGrid(s):s.view==='week'?weekGrid(s):s.view==='year'?yearView(s):s.view==='agenda'?agendaView(s):dayAgenda(s))+'</section>'+
 '<div class="in-cal-legend"><span><i class="personal"></i>Personal</span><span><i class="school"></i>School</span><span><i class="classroom"></i>Classroom</span><span><i class="tasks"></i>Tasks</span></div>'+(s.editor!==null?editor(s):'')+(s.detail?detail(s):'')+'</div>';
}
function editor(s){
 const e=s.editor||{},start=e.start_at?new Date(e.start_at).toLocaleString('sv-SE').replace(' ','T').slice(0,16):s.selected+'T09:00',end=e.end_at?new Date(e.end_at).toLocaleString('sv-SE').replace(' ','T').slice(0,16):s.selected+'T10:00';
 return '<div class="in-cal-backdrop" data-cal-close="editor"><form class="in-cal-modal" data-cal-form><header><div><small>'+(e.id?'EDIT EVENT':'NEW EVENT')+'</small><h2>'+(e.id?'Event details':'Create an event')+'</h2></div><button type="button" data-cal-close="editor">×</button></header><label>Event title<input name="title" maxlength="140" required value="'+esc(e.title||'')+'" placeholder="What is happening?"></label><label>Description<textarea name="description" rows="3">'+esc(e.description||'')+'</textarea></label><div class="in-cal-formgrid"><label>Start<input type="datetime-local" name="start_at" value="'+esc(start)+'" required></label><label>End<input type="datetime-local" name="end_at" value="'+esc(end)+'" required></label></div><label>Location<input name="location" maxlength="160" value="'+esc(e.location||'')+'" placeholder="Optional"></label><div class="in-cal-formgrid"><label>Calendar<select name="scope"><option value="personal" '+((e.scope||'personal')==='personal'?'selected':'')+'>Personal</option>'+(isStaff(s)?'<option value="school" '+(e.scope==='school'?'selected':'')+'>School-wide</option>':'')+'</select></label><label>Repeat<select name="repeat_rule">'+[['none','Never'],['daily','Daily'],['weekly','Weekly'],['monthly','Monthly']].map(x=>'<option value="'+x[0]+'" '+((e.repeat_rule||'none')===x[0]?'selected':'')+'>'+x[1]+'</option>').join('')+'</select></label></div><label class="in-cal-check"><input type="checkbox" name="all_day" '+(e.all_day?'checked':'')+'> All-day event</label><footer>'+(e.id?'<button type="button" class="in-task-danger" data-cal-delete="'+esc(e.id)+'">Delete</button>':'')+'<button type="button" class="in-task-secondary" data-cal-close="editor">Cancel</button><button class="in-task-primary">Save event</button></footer></form></div>';
}
function detail(s){
 const e=s.detail;return '<div class="in-cal-backdrop" data-cal-close="detail"><section class="in-cal-modal"><header><div><small>EVENT</small><h2>'+esc(e.title)+'</h2></div><button data-cal-close="detail">×</button></header><p>'+esc(e.description||'No description')+'</p><p><strong>'+esc(dayTitle(parse(dateKey(e.start_at))))+'</strong><br>'+esc(e.all_day?'All day':time(e.start_at)+' – '+time(e.end_at))+'</p>'+(e.location?'<p>'+esc(e.location)+'</p>':'')+'<footer><button data-cal-close="detail" class="in-task-secondary">Close</button>'+(e.created_by===s.ctx.userId||e.scope==='personal'?'<button class="in-task-primary" data-cal-edit="'+esc(e.id)+'">Edit event</button>':'')+'</footer></section></div>';
}
function bind(root){
 if(root.dataset.inspiroCalendarBound)return;root.dataset.inspiroCalendarBound='1';
 root.addEventListener('click',e=>{const s=current(root);if(s)click(s,e)});
 root.addEventListener('submit',e=>{const s=current(root);if(s)submit(s,e)});
 root.addEventListener('input',e=>{const s=current(root);if(s&&e.target.matches('[data-cal-search]')){s.query=e.target.value;draw(s)}});
 window.addEventListener('online',()=>{const s=current(root);if(s&&isCloud(s))sync(s).then(()=>load(s)).catch(x=>{s.error=x.message;draw(s)})});
}
async function click(s,e){
 if(e.target.classList?.contains('in-cal-backdrop')){if(e.target.dataset.calClose==='editor')s.editor=null;if(e.target.dataset.calClose==='detail')s.detail=null;draw(s);return}
 const b=e.target.closest('button');if(!b)return;const d=b.dataset;
 if(d.calView){s.view=d.calView;draw(s)}
 else if(d.calFilter){s.filter=d.calFilter;draw(s)}
 else if(d.calSelect){s.selected=d.calSelect;s.anchor=parse(d.calSelect);if(s.view==='year')s.view='month';if(s.view==='day'||s.view==='agenda')draw(s);else draw(s)}
 else if(d.calNew){s.selected=d.calNew;s.editor={};draw(s)}
 else if('calToday' in d){s.selected=todayKey();s.anchor=new Date();draw(s)}
 else if('calPrev' in d||'calNext' in d){const dir='calPrev' in d?-1:1,base=parse(s.selected);if(s.view==='year')base.setFullYear(base.getFullYear()+dir);else if(s.view==='month')base.setMonth(base.getMonth()+dir);else if(s.view==='week')base.setDate(base.getDate()+dir*7);else base.setDate(base.getDate()+dir);s.selected=key(base);draw(s)}
 else if(d.calClose){if(d.calClose==='editor')s.editor=null;if(d.calClose==='detail')s.detail=null;draw(s)}
 else if(d.calOpen){const found=s.events.find(x=>x.id===d.calOpen);if(found){s.detail=found;draw(s)}}
 else if(d.calEdit){const found=s.events.find(x=>x.id===d.calEdit);s.detail=null;s.editor=found||null;draw(s)}
 else if(d.calDelete){if(confirm('Delete this event?')){try{await remove(s,d.calDelete);s.events=s.events.filter(x=>x.id!==d.calDelete);s.editor=null;s.detail=null;saveCache(s);draw(s)}catch(err){s.error=err.message;draw(s)}}}
}
async function submit(s,e){
 if(!e.target.matches('[data-cal-form]'))return;e.preventDefault();const f=e.target,d=new FormData(f),start=new Date(d.get('start_at')),end=new Date(d.get('end_at'));
 if(!String(d.get('title')||'').trim())return;
 if(Number.isNaN(start.getTime())||Number.isNaN(end.getTime())||end<start){s.error='Please choose a valid start and end time.';draw(s);return}
 const old=s.editor||{},scope=String(d.get('scope')||'personal');if(scope==='school'&&!isStaff(s)){s.error='Only school staff can create school-wide events.';draw(s);return}
 const row={...old,id:old.id||uid(),owner_id:scope==='personal'?s.ctx.userId:null,created_by:s.ctx.userId,scope,title:String(d.get('title')).trim(),description:String(d.get('description')||''),location:String(d.get('location')||''),start_at:start.toISOString(),end_at:end.toISOString(),all_day:d.has('all_day'),repeat_rule:String(d.get('repeat_rule')||'none'),repeat_until:null};
 try{const saved=await write(s,row);s.events=s.events.some(x=>x.id===saved.id)?s.events.map(x=>x.id===saved.id?saved:x):[...s.events,saved];s.editor=null;s.error='';s.info=s.pending.length?'Saved locally; waiting to sync.':'Event saved.';saveCache(s);draw(s)}catch(err){s.error=err.message;draw(s)}
}
window.InspiroCalendar={mount};
})();