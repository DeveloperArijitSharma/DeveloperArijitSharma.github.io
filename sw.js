const CACHE_NAME='lodha-inspiro-shell-v800-inspection3';
const APP_SHELL=[
  './',
  './index.html',
  './styles.css?v=8.0.0',
  './assets/brand/lodha-inspiro-mark.svg',
  './tasks.css?v=8.0.0',
  './tasks.js?v=8.0.0',
  './calendar.css?v=8.0.0',
  './features-6.css?v=8.0.0',
  './calendar.js?v=8.0.0',
  './app.js?v=8.0.0',
  './config.js',
  './manifest.webmanifest',
  './assets/brand/supabase-logo.svg',
  './assets/brand/inspiro-pwa.svg'
];
const STATIC_ASSET=/\.(?:css|js|mjs|woff2?|ttf|otf|svg|png|jpe?g|webp|ico)$/i;
const isSupabaseApi=url=>url.pathname.includes('/rest/v1/')||url.pathname.includes('/storage/v1/')||url.pathname.includes('/auth/v1/');
self.addEventListener('install',event=>{
  event.waitUntil((async()=>{
    const cache=await caches.open(CACHE_NAME);
    await Promise.allSettled(APP_SHELL.map(asset=>cache.add(asset)));
    await self.skipWaiting();
  })());
});
self.addEventListener('activate',event=>{
  event.waitUntil((async()=>{
    const keys=await caches.keys();
    await Promise.all(keys.filter(key=>key.startsWith('lodha-inspiro-shell-')&&key!==CACHE_NAME).map(key=>caches.delete(key)));
    await self.clients.claim();
  })());
});
self.addEventListener('fetch',event=>{
  const request=event.request;
  if(request.method!=='GET')return;
  const url=new URL(request.url);
  const sameOrigin=url.origin===self.location.origin;
  const supabaseSdk=url.hostname==='cdn.jsdelivr.net'&&url.pathname.startsWith('/npm/@supabase/supabase-js@2');
  if((!sameOrigin&&!supabaseSdk)||isSupabaseApi(url))return;
  const isNavigation=request.mode==='navigate';
  const isStatic=request.destination==='script'||request.destination==='style'||request.destination==='font'||request.destination==='image'||STATIC_ASSET.test(url.pathname);
  if(!isNavigation&&!isStatic)return;
  event.respondWith((async()=>{
    const cache=await caches.open(CACHE_NAME);
    const key=isNavigation?'./index.html':request;
    const cached=await cache.match(key);
    if(cached)return cached;
    try{
      const response=await fetch(request);
      if(response&&response.ok)await cache.put(key,response.clone());
      return response;
    }catch(error){
      if(isNavigation){
        const fallback=await cache.match('./');
        if(fallback)return fallback;
      }
      return new Response('',{status:504,statusText:'Offline resource unavailable'});
    }
  })());
});

self.addEventListener('notificationclick',event=>{
  event.notification.close();
  event.waitUntil((async()=>{
    const windows=await self.clients.matchAll({type:'window',includeUncontrolled:true});
    for(const client of windows){if('focus'in client){await client.focus();return;}}
    if(self.clients.openWindow)await self.clients.openWindow('./');
  })());
});
