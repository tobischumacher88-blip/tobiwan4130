self.addEventListener('fetch',e=>{const r=e.request;if(r.method!='GET'||new URL(r.url).origin!=location.origin)return;
e.respondWith(fetch(r.url,{cache:'no-cache'}).then(x=>{const c=x.clone();caches.open('gym').then(s=>s.put(r,c));return x}).catch(()=>caches.match(r)))});
