// Sempre la versione più recente quando c'è rete, l'ultima salvata quando non c'è.
const C='furry-in-casa',F=['./','manifest.webmanifest','icon-192.png','icon-512.png'];
self.addEventListener('install',e=>{self.skipWaiting();e.waitUntil(caches.open(C).then(c=>c.addAll(F.map(u=>new Request(u,{cache:'no-store'})))))});
self.addEventListener('activate',e=>e.waitUntil(self.clients.claim()));
self.addEventListener('fetch',e=>{const u=new URL(e.request.url);
  if(e.request.method!=='GET'||u.origin!==location.origin||u.pathname.endsWith('version.json'))return;
  const page=e.request.mode==='navigate',key=page?'./':e.request;
  e.respondWith((async()=>{const c=await caches.open(C);
    const net=fetch(page?u.pathname:e.request,{cache:'no-store'}).then(r=>{if(r.ok)c.put(key,r.clone());return r});
    const old=await c.match(key);if(!old)return net;
    // con una rete lentissima si parte dalla copia salvata: l'aggiornamento arriva al controllo dopo
    return Promise.race([net.catch(()=>old),new Promise(r=>setTimeout(()=>r(old),6000))])})())});
