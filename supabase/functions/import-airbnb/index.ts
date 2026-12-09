import { createClient } from "jsr:@supabase/supabase-js@2";
const H={"Access-Control-Allow-Origin":"*","Access-Control-Allow-Headers":"authorization, x-client-info, apikey, content-type","Content-Type":"application/json"};
Deno.serve(async(req)=>{
 if(req.method==="OPTIONS")return new Response("ok",{headers:H});
 try{
  const auth=req.headers.get("Authorization")||"";
  const sb=createClient(Deno.env.get("SUPABASE_URL")!,Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);
  const {data:{user}}=await sb.auth.getUser(auth.replace("Bearer ",""));
  if(!user)return new Response(JSON.stringify({error:"Please log in"}),{status:401,headers:H});
  const {url}=await req.json();
  const m=String(url||"").match(/airbnb\.[a-z.]+\/(?:rooms|h)\/([\w-]+)/i);
  if(!m)return new Response(JSON.stringify({error:"Paste a link like airbnb.co.in/rooms/12345"}),{status:400,headers:H});
  const r=await fetch(`https://www.airbnb.co.in/rooms/${m[1]}`,{headers:{"User-Agent":"Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124 Safari/537.36","Accept-Language":"en-IN,en;q=0.9"}});
  const html=await r.text();
  const meta=(p:string)=>{const x=html.match(new RegExp(`<meta[^>]+(?:property|name)="${p}"[^>]+content="([^"]*)"`,"i"));return x?x[1].replace(/&amp;/g,"&").replace(/&#x27;|&#39;/g,"'").replace(/&quot;/g,'"'):""};
  const ogt=meta("og:title"),ogd=meta("og:description")||meta("description");
  const num=(re:RegExp)=>{const x=(ogt+" "+ogd).match(re);return x?+x[1]:null};
  const un=(x:string)=>x.replace(/\\u([\dA-Fa-f]{4})/g,(_,h)=>String.fromCharCode(parseInt(h,16))).replace(/\\n/g,"\n").replace(/\\"/g,'"').replace(/&amp;/g,"&").replace(/&#x27;|&#39;/g,"'").replace(/&quot;/g,'"');
  const tt=un((html.match(/<title>([^<]+)<\/title>/i)||[])[1]||"");
  let title=tt.split(/ - (?:[A-Z][\w ]+ for Rent|Airbnb)| \| /)[0].trim();
  const ld=[...html.matchAll(/"(?:sharingConfig|listingTitle|name)":\{?"?(?:title"?:"?)?([^"]{8,90})"/g)].map(x=>x[1]);
  if(!title||/airbnb/i.test(title))title=ld[0]||ogd.split("·")[0]||"";
  const city=((ogt.match(/ in ([^·]+)/)||tt.match(/for Rent in ([^,-]+)/)||[])[1]||"").trim();
  const bad=/service animal|emotional support|airbnb|cancellation|house rules|check-in|checkout|self check|guest favourite|superhost|rare find|safety|cookie|privacy|terms|report this|help centre|aircover/i;
  const cand=[...html.matchAll(/"htmlText":"((?:[^"\\]|\\.){40,5000})"/g),...html.matchAll(/"(?:description|summary)":"((?:[^"\\]|\\.){80,5000})"/g)].map(x=>un(x[1]).replace(/<br\s*\/?>/gi,"\n").replace(/<[^>]+>/g,"").trim()).filter(t=>!bad.test(t.slice(0,160)));
  const desc=(cand[0]||(meta("og:description").length>60?meta("og:description"):"")||"").slice(0,2000);
  const pics=[...new Set([...html.matchAll(/https:\/\/a0\.muscache\.com\/im\/pictures\/[^"?\\\s]+\.(?:jpe?g|webp|png)/gi)].map(x=>x[0]))].filter(u=>!/user|avatar|profile|platform-assets|AirbnbPlatform|airbnb-logo|search-bar|icons?\//i.test(u));
  const own=pics.filter(u=>u.includes(`Hosting-${m[1]}`));const use=(own.length>=3?own:pics).slice(0,12);
  const photos:string[]=[];
  for(const [i,p] of use.entries()){try{const b=await (await fetch(p+"?im_w=1200")).arrayBuffer();if(b.byteLength<40000||/\.png$/i.test(p))continue;const path=`${user.id}/import/${m[1]}-${i}.jpg`;const {error}=await sb.storage.from("listing-photos").upload(path,b,{contentType:"image/jpeg",upsert:true});if(!error)photos.push(sb.storage.from("listing-photos").getPublicUrl(path).data.publicUrl)}catch(_){}}
  if(!ogt&&!photos.length)return new Response(JSON.stringify({error:"Couldn't read that listing. Check the link is public."}),{status:422,headers:H});
  return new Response(JSON.stringify({title:title.slice(0,80),city,description:desc,guests:num(/(\d+) guests?/i),bedrooms:num(/(\d+) bedrooms?/i),beds:num(/(\d+) beds?\b/i),baths:num(/(\d+(?:\.\d)?) (?:private |shared )?baths?/i),photos}),{headers:H});
 }catch(e){return new Response(JSON.stringify({error:"Import failed. Try again or add details by hand."}),{status:500,headers:H})}
});
