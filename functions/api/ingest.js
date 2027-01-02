const reply=(data,status=200)=>new Response(JSON.stringify(data),{status,headers:{"content-type":"application/json; charset=utf-8","cache-control":"no-store"}});
const clean=(v,n=500)=>String(v||"").replace(/\s+/g," ").trim().slice(0,n);
function validUrl(raw){try{const u=new URL(String(raw));const h=u.hostname.toLowerCase();if(!["http:","https:"].includes(u.protocol)||h==="localhost"||h.endsWith(".local")||h.endsWith(".internal")||/^(127\.|10\.|192\.168\.|169\.254\.)/.test(h)||/^172\.(1[6-9]|2\d|3[01])\./.test(h))return null;return u;}catch{return null;}}
export async function onRequestPost({request,env}) {
 if(!env.ATLAS_DB||!env.FIRECRAWL_API_KEY||!env.ATLAS_INGEST_TOKEN)return reply({error:"Configure ATLAS_DB, FIRECRAWL_API_KEY and ATLAS_INGEST_TOKEN in Cloudflare."},503);
 if(request.headers.get("authorization")!=="Bearer "+env.ATLAS_INGEST_TOKEN)return reply({error:"Unauthorized."},401);
 let body;try{body=await request.json();}catch{return reply({error:"Invalid JSON."},400);}
 const urls=Array.isArray(body.urls)?body.urls.slice(0,10):[];if(!urls.length)return reply({error:"Provide 1–10 URLs."},400);
 const results=[];
 for(const raw of urls){const u=validUrl(raw);if(!u){results.push({url:clean(raw,300),status:"rejected"});continue;}
  try{const res=await fetch("https://api.firecrawl.dev/v1/scrape",{method:"POST",headers:{authorization:"Bearer "+env.FIRECRAWL_API_KEY,"content-type":"application/json"},body:JSON.stringify({url:u.href,formats:["markdown"],onlyMainContent:true,timeout:45000})});
   const payload=await res.json();if(!res.ok||!payload.success)throw new Error(clean(payload.error||"Crawler request failed.",160));
   const data=payload.data||payload,meta=data.metadata||{},content=String(data.markdown||"").slice(0,120000);if(content.length<80)throw new Error("Insufficient readable page content.");
   const title=clean(meta.title||u.hostname,300),description=clean(meta.description||"",700);
   await env.ATLAS_DB.prepare("INSERT INTO pages(url,title,description,content,domain,language,indexed_at) VALUES(?,?,?,?,?,?,datetime('now')) ON CONFLICT(url) DO UPDATE SET title=excluded.title,description=excluded.description,content=excluded.content,domain=excluded.domain,language=excluded.language,indexed_at=datetime('now')").bind(u.href,title,description,content,u.hostname,clean(meta.language||"und",12)).run();
   results.push({url:u.href,title,status:"indexed"});
  }catch(e){results.push({url:u.href,status:"failed",reason:clean(e.message,180)});}
 }
 return reply({indexed:results.filter(x=>x.status==="indexed").length,failed:results.filter(x=>x.status!=="indexed").length,results});
}