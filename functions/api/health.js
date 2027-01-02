const reply=(data,status=200)=>new Response(JSON.stringify(data),{status,headers:{"content-type":"application/json; charset=utf-8","cache-control":"no-store"}});
export async function onRequestGet({env}) {
 if(!env.ATLAS_DB) return reply({status:"not_configured",database:false,detail:"Bind the ATLAS_DB D1 database."},503);
 try { const row=await env.ATLAS_DB.prepare("SELECT COUNT(*) AS indexed_pages FROM pages").first(); return reply({status:"ok",database:true,indexed_pages:row?.indexed_pages??0}); }
 catch { return reply({status:"database_error",database:false},503); }
}