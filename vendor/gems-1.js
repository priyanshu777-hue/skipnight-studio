/* SkipNight host levels: three gems drawn from their real cuts, seen from above.
   1 Sapphire (round brilliant), 2 Emerald (step cut), 3 Black Diamond (princess cut on its point).
   The gem is the progress bar: facets light up from the bottom as bookings come in.
   GEM.svg(level,{p,soon,label,still}) big gem. p = how much is earned (0 to 1), soon = booked but not finished yet.
   GEM.mini(level) small one for badges. GEM.css goes into the page once.
   Used by /host/, /admin/, the guest page and /rewards. Changed something? Save it as gems-2.js and update those four. */
(function(g){
const R=Math.PI/180,at=(r,d)=>[r*Math.sin(d*R),-r*Math.cos(d*R)],mix=(a,b,t)=>[a[0]+(b[0]-a[0])*t,a[1]+(b[1]-a[1])*t];
/* dark to light */
const INK={1:["#0a1650","#13298f","#2450d6","#5b8bff","#c9dbff"],2:["#02352a","#06614a","#0b9468","#45cf98","#d0fbe4"],3:["#05060a","#141723","#2b3042","#5d667f","#dfe5f5"]},
 EDGE={1:"36,80,214",2:"11,148,104",3:"43,48,66"};
const hex=c=>[1,3,5].map(i=>parseInt(c.slice(i,i+2),16)),tone=(l,v)=>{const s=INK[l],x=Math.max(0,Math.min(.9999,v))*(s.length-1),i=Math.floor(x),a=hex(s[i]),b=hex(s[i+1]),t=x-i;return"#"+a.map((c,k)=>Math.round(c+(b[k]-c)*t).toString(16).padStart(2,"0")).join("")};
/* each facet: points and how much it leans out from the middle (0 = flat top) */
const CUT={
 1(){const F=[],t=.5,s=.72;for(let k=0;k<8;k++){const a=k*45,T=at(t,a),T2=at(t,a+45),S=at(s,a+22.5),S0=at(s,a-22.5),G=at(1,a),G2=at(1,a+45),M=at(1,a+22.5);
   F.push([[[0,0],T,T2],0,k%2?.26:-.2],[[T,S,T2],.5,k%2?.1:-.04],[[T,S0,G,S],.8,k%2?-.1:.12],[[S,G,M],1,.1],[[S,M,G2],1,-.12])}return F},
 2(){const F=[],oct=(w,h,c)=>[[-w+c,-h],[w-c,-h],[w,-h+c],[w,h-c],[w-c,h],[-w+c,h],[-w,h-c],[-w,-h+c]],r=[oct(.76,1,.3),oct(.6,.82,.24),oct(.45,.65,.18),oct(.31,.49,.12)];
   for(let i=0;i<3;i++)for(let k=0;k<8;k++){const n=(k+1)%8;F.push([[r[i][k],r[i][n],r[i+1][n],r[i+1][k]],[1,.75,.5][i],(k%2?.06:-.05)+[.02,-.1,.12][i]])}
   const T=r[3],u=[0,-.2],d=[0,.2];F.push([[T[7],T[0],T[1],T[2],u],0,.26],[[T[2],T[3],d,u],0,-.12],[[T[3],T[4],T[5],T[6],d],0,-.24],[[T[6],T[7],u,d],0,.1]);return F},
 3(){const F=[],q=.5;for(let k=0;k<4;k++){const a=k*90,N=at(1,a),E=at(1,a+90),X=mix(N,E,.5),A=at(.72,a),n=at(q,a),e=at(q,a+90),m=mix(n,e,.5),P=mix(X,[0,0],.24),P0=mix(mix(at(1,a-90),N,.5),[0,0],.24);
   F.push([[N,X,P],1,.06],[[X,E,P],1,-.12],[[N,P,A],.85,-.08],[[N,A,P0],.85,.14],[[A,P,n],.65,.1],[[A,n,P0],.65,-.12],[[n,P,m],.45,-.06],[[m,P,e],.45,.12],[[[0,0],n,m],0,.3],[[[0,0],m,e],0,-.16])}return F}};
const MADE={},make=l=>MADE[l]||(MADE[l]=CUT[l]().map(([p,out,nudge])=>{const c=p.reduce((a,q)=>[a[0]+q[0]/p.length,a[1]+q[1]/p.length],[0,0]),r=Math.hypot(c[0],c[1])||1,nx=c[0]/r*out*.75,ny=c[1]/r*out*.75,nz=Math.sqrt(Math.max(.1,1-nx*nx-ny*ny));
  return{d:"M"+p.map(q=>q.map(v=>(v*100).toFixed(1)).join(" ")).join("L")+"Z",y:c[1],v:Math.max(0,-.48*nx-.62*ny+.62*nz)*.78+nudge}}).sort((a,b)=>b.y-a.y));
const shape={1:"M"+Array.from({length:16},(_,i)=>at(100,i*22.5).map(v=>v.toFixed(1)).join(" ")).join("L")+"Z",2:"M-46-100L46-100L76-70L76 70L46 100L-46 100L-76 70L-76-70Z",3:"M0-100L100 0L0 100L-100 0Z"};
const esc=s=>String(s).replace(/[&<>"]/g,c=>({"&":"&amp;","<":"&lt;",">":"&gt;",'"':"&quot;"}[c]));
g.GEM={
 ink:l=>INK[l]||INK[1],
 svg(l,o={}){const F=make(l),n=F.length,p=Math.max(0,Math.min(1,o.p??1)),full=p>=1,done=full?n:Math.min(n-.35,p*n),soon=full?0:Math.min(n-.35,(p+Math.max(0,o.soon||0))*n),e=EDGE[l];
  const f=F.map((x,i)=>{const lit=Math.max(0,Math.min(1,done-i)),next=Math.max(0,Math.min(1,soon-i));
   return(lit>=1?"":`<path d="${x.d}" fill="rgba(${e},.07)" stroke="rgba(${e},.3)" stroke-width="1" stroke-linejoin="round"/>`)+(next>lit?`<path class="gsoon" d="${x.d}" fill="${tone(l,.5+x.v*.4)}" opacity="${(next*.5).toFixed(2)}"/>`:"")+(lit?`<path class="glit" style="--i:${i}${lit<1?`;--o:${Math.max(.3,lit).toFixed(2)}`:""}" d="${x.d}" fill="${tone(l,x.v)}" stroke="rgba(255,255,255,.34)" stroke-width=".9" stroke-linejoin="round"/>`:"")}).join("");
  return`<svg class="gem gem-${l}${full?" full":""}${o.still?" still":""}" viewBox="-106 -106 212 212" ${o.label?`role="img" aria-label="${esc(o.label)}"`:'aria-hidden="true"'}>${f}<path d="${shape[l]}" fill="none" stroke="rgba(${e},${full?.9:.5})" stroke-width="1.6" stroke-linejoin="round"/>${full?`<path class="gshine" d="M0-22C2-6 6-2 22 0C6 2 2 6 0 22C-2 6-6 2-22 0C-6-2-2-6 0-22Z" fill="#fff" transform="translate(${{1:"-42 -52",2:"-30 -62",3:"-20 -50"}[l]})"/>`:""}</svg>`},
 mini(l){const s=INK[l],r=q=>shape[l].replace(/-?[\d.]+/g,v=>(+v*q).toFixed(0)+" ");
  return`<svg class="gemi" viewBox="-104 -104 208 208" aria-hidden="true"><path d="${shape[l]}" fill="${s[2]}"/><path d="${{1:"M0 0L-92-38L-38-92L38-92Z",2:"M0 0L-76-70L-46-100L46-100Z",3:"M0 0L-100 0L0-100Z"}[l]}" fill="${s[3]}"/><path d="${{1:"M0 0L92 38L38 92L-38 92Z",2:"M0 0L76 70L46 100L-46 100Z",3:"M0 0L100 0L0 100Z"}[l]}" fill="${s[1]}"/><path d="${r(.52)}" fill="${s[3]}"/><path d="${{1:"M0 0L20 48L-20 48L-48 20L-48-20Z",2:"M0 0L40 36L24 52L-24 52L-40 36Z",3:"M0 0L52 0L0 52Z"}[l]}" fill="${s[2]}"/><path d="${{1:"M0 0L-48-20L-20-48L20-48Z",2:"M0 0L-40-36L-24-52L24-52L40-36Z",3:"M0 0L-52 0L0-52Z"}[l]}" fill="${s[4]}"/></svg>`},
 css:`.gem{display:block;width:100%;height:auto;overflow:visible}.gem.full{filter:drop-shadow(0 10px 18px rgba(20,26,40,.22))}.gemi{width:1.15em;height:1.15em;display:inline-block;vertical-align:-.2em;flex:none}
.glit{opacity:var(--o,1);animation:glit .5s cubic-bezier(.2,.8,.2,1) backwards;animation-delay:calc(var(--i)*22ms)}.gsoon{animation:gsoon 2.6s ease-in-out infinite}.gshine{transform-box:fill-box;transform-origin:center;opacity:.95;animation:gshine 1.1s cubic-bezier(.2,.8,.2,1) .9s backwards}
@keyframes glit{from{opacity:0}}@keyframes gsoon{50%{opacity:.12}}@keyframes gshine{from{opacity:0}}.still *{animation:none!important}@media(prefers-reduced-motion:reduce){.gem *{animation:none!important}}`};
})(typeof globalThis!=="undefined"?globalThis:window);
