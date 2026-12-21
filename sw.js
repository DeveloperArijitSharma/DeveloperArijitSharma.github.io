const CACHE_NAME='lodha-inspiro-shell-v410-layout2';
const APP_SHELL=[
  './',
  './index.html',
  './styles.css?v=4.1.0-layout2',
  './app.js?v=4.1.0-layout2',
  './config.js',
  './manifest.webmanifest',
  './assets/brand/supabase-logo.svg',
  './assets/brand/inspiro-pwa.svg'
];
self.addEventListener('install',event=>{
  event.waitUntil((async()=>{
    const cache=await caches.open(CACHE_NAME);
    await cache.addAll(APP_SHELL);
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
  if(url.origin===self.location.origin&&(url.pathname.includes('/rest/v1/')||url.pathname.includes('/storage/v1/')||url.pathname.includes('/auth/v1/')))return;
  const cacheable=url.origin===self.location.origin||url.hostname==='cdn.jsdelivr.net';
  if(!cacheable)return;
  if(request.mode==='navigate'){
    event.respondWith((async()=>{
      try{
        const response=await fetch(request);
        if(response.ok){const cache=await caches.open(CACHE_NAME);cache.put('./index.html',response.clone());}
        return response;
      }catch{
        return (await caches.match('./index.html'))||(await caches.match('./'));
      }
    })());
    return;
  }
  event.respondWith((async()=>{
    const cache=await caches.open(CACHE_NAME);
    const cached=await cache.match(request);
    const update=fetch(request).then(response=>{
      if(response.ok||response.type==='opaque')cache.put(request,response.clone());
      return response;
    }).catch(()=>null);
    if(cached){event.waitUntil(update);return cached;}
    return (await update)||new Response('',{status:504,statusText:'Offline resource unavailable'});
  })());
});
