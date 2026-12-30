self.addEventListener('install',()=>self.skipWaiting());
self.addEventListener('activate',e=>e.waitUntil(self.clients.claim()));
self.addEventListener('fetch',e=>{const r=e.request,u=new URL(r.url);if(r.method!='GET'||u.origin!=location.origin)return;const k=u.origin+u.pathname;
e.respondWith(fetch(r.url,{cache:'no-cache'}).then(x=>{if(x.ok){const c=x.clone();e.waitUntil(caches.open('gym').then(s=>s.put(k,c)))}return x}).catch(()=>caches.match(k)))});
