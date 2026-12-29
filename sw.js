const SHELL='shell-v2',AUDIO='tilawat-audio';
const FILES=['./','index.html','manifest.json','icon.svg','https://cdn.jsdelivr.net/npm/@supabase/supabase-js@2'];
self.addEventListener('install',e=>e.waitUntil(caches.open(SHELL).then(c=>c.addAll(FILES)).then(()=>self.skipWaiting())));
self.addEventListener('activate',e=>e.waitUntil(clients.claim()));
self.addEventListener('fetch',e=>{if(e.request.method==='GET')e.respondWith(handle(e.request))});
async function handle(req){
  const audio=await (await caches.open(AUDIO)).match(req.url,{ignoreVary:true});
  if(audio){
    // الاستجابة المعتمة لا يمكن قراءتها أو تقطيعها، فتُعاد كما هي
    if(audio.type==='opaque')return req.mode==='no-cors'?audio:fetch(req);
    const range=req.headers.get('range');if(!range)return audio;
    const blob=await audio.blob(),m=/bytes=(\d+)-(\d*)/.exec(range);
    const start=m?+m[1]:0,end=m&&m[2]?Math.min(+m[2],blob.size-1):blob.size-1;
    return new Response(blob.slice(start,end+1),{status:206,headers:{'Content-Type':audio.headers.get('Content-Type')||'audio/mpeg','Content-Range':`bytes ${start}-${end}/${blob.size}`,'Content-Length':end-start+1,'Accept-Ranges':'bytes'}});
  }
  const url=new URL(req.url);
  const shell=url.origin===location.origin||/fonts\.(googleapis|gstatic)\.com|cdn\.jsdelivr\.net/.test(url.host);
  if(!shell)return fetch(req);
  const cache=await caches.open(SHELL);
  try{const res=await fetch(req);if(res.ok)cache.put(req,res.clone());return res}
  catch(err){const hit=await cache.match(req,{ignoreSearch:true,ignoreVary:true});if(hit)return hit;throw err}
}
