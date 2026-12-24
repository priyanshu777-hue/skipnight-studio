# Builds SkipNight's public marketing pages: owner landing + one SEO page per city + sitemap.
# Change SITE to your real domain, then run: python3 build.py
import json, os, html, re, urllib.parse
SITE = "https://skipnight.com"   # <-- your domain
APP = "/"                         # guest app (index.html)
HOST = "/host/"                   # host app
OUT = os.path.join(os.path.dirname(__file__), "out")
SB_URL = "https://nohqxxsqeckqgegdoorb.supabase.co"; SB_KEY = "sb_publishable_ujWXK3TI9H-oRcdvlvjVMw_0hC1FzAn"
e = html.escape
CITIES = [
 ("lucknow","Lucknow","Gomti Nagar, Hazratganj and Sushant Golf City","birthday dinners, pre-wedding shoots and family get-togethers"),
 ("delhi","Delhi","South Delhi, Vasant Kunj and Chhatarpur farmhouses","anniversaries, team offsites and content shoots"),
 ("gurugram","Gurugram","Golf Course Road, DLF phases and Sohna Road","work-from-villa days, client meetings and parties"),
 ("noida","Noida","Sector 104, 128 and 150","small celebrations and quiet work days"),
 ("mumbai","Mumbai","Bandra, Juhu, Andheri and Lonavala","shoots, rooftop sundowners and private dinners"),
 ("bengaluru","Bengaluru","Indiranagar, Whitefield and Sarjapur Road","offsites, brunches and birthday surprises"),
 ("pune","Pune","Koregaon Park, Baner and Lavasa","team days, shoots and family time"),
 ("hyderabad","Hyderabad","Jubilee Hills, Gachibowli and Shamshabad","celebrations, shoots and meetings"),
 ("jaipur","Jaipur","C-Scheme, Vaishali Nagar and Amer","heritage shoots and pre-wedding events"),
 ("goa","Goa","Assagao, Anjuna and Candolim","pool days, sundowners and shoots"),
 ("delhi-airport","Delhi Airport (IGI)","Aerocity, Mahipalpur and Dwarka, close to Terminal 3","long layovers, delayed flights and a shower and nap between flights"),
 ("mumbai-airport","Mumbai Airport (BOM)","Andheri, Vile Parle and Santacruz near both terminals","long layovers, early arrivals and a quiet rest before an evening flight"),
]
LOGO = '<svg width="26" height="26" viewBox="1 7 28 21" aria-hidden="true"><path d="M3 22a12 12 0 0 1 24 0" fill="none" stroke="#f2542d" stroke-width="3" stroke-linecap="round"/><circle cx="21" cy="12" r="4" fill="#f2542d"/><path d="M3 26h24" stroke="#0f5b57" stroke-width="3" stroke-linecap="round"/></svg>'
FONT = """@font-face{font-family:Inter;src:url(/fonts/inter.woff2) format("woff2");font-weight:100 900;font-display:swap;unicode-range:U+0000-00FF,U+0131,U+0152-0153,U+02BB-02BC,U+02C6,U+02DA,U+02DC,U+2000-206F,U+2122,U+2191,U+2193,U+2212,U+2215,U+FEFF,U+FFFD}
@font-face{font-family:Inter;src:url(/fonts/inter-in.woff2) format("woff2");font-weight:100 900;font-display:swap;unicode-range:U+20B9,U+20AC,U+0100-0101,U+012A-012B,U+0160-0161,U+016A-016B}
@font-face{font-family:"Inter Tight";src:url(/fonts/inter-tight.woff2) format("woff2");font-weight:100 900;font-display:swap;unicode-range:U+0000-00FF,U+0131,U+0152-0153,U+02BB-02BC,U+02C6,U+02DA,U+02DC,U+2000-206F,U+2122,U+2191,U+2193,U+2212,U+2215,U+FEFF,U+FFFD}
@font-face{font-family:"Inter Tight";src:url(/fonts/inter-tight-in.woff2) format("woff2");font-weight:100 900;font-display:swap;unicode-range:U+20B9,U+20AC,U+0100-0101,U+012A-012B,U+0160-0161,U+016A-016B}"""
CSS = """
@media(max-width:560px){.nav .nh{display:none}.nav .btn{padding:0 14px}}
:root{color-scheme:only light;--bg:light-dark(#fff,#0f1414);--ink:light-dark(#141414,#f1f1ee);--mut:light-dark(#5a6375,#a3a8a6);--line:light-dark(#e4e8ef,#263130);--soft:light-dark(#f2f4f8,#18211f);--acc:light-dark(#C73D1C,#ff7a59);--on:light-dark(#fff,#141414);--tl:light-dark(#0F5B57,#5fc4bc)}
*{box-sizing:border-box}body{margin:0;background:var(--bg);color:var(--ink);font:17px/1.6 Inter,system-ui,sans-serif}
h1,h2,h3{font-family:"Inter Tight",Inter,sans-serif;line-height:1.15;letter-spacing:-.02em;margin:0}h1{font-size:clamp(34px,6vw,60px);font-weight:800}h2{font-size:clamp(26px,4vw,38px);font-weight:800}h3{font-size:20px}
a{color:inherit}.w{max-width:1120px;margin:0 auto;padding:0 20px}header{border-bottom:1px solid var(--line);position:sticky;top:0;background:var(--bg);z-index:5}
.nav{display:flex;align-items:center;justify-content:space-between;height:68px;gap:12px}.logo{display:flex;gap:8px;align-items:center;font:800 22px "Inter Tight",Inter,sans-serif;color:#C73D1C;text-decoration:none}
.btn{display:inline-flex;align-items:center;justify-content:center;min-height:48px;padding:0 22px;border-radius:999px;font-weight:600;text-decoration:none;border:1px solid var(--line);background:var(--bg);color:var(--ink);cursor:pointer;font:inherit;font-weight:600}
.btn.pri{background:var(--acc);border-color:var(--acc);color:var(--on)}.btn:focus-visible,a:focus-visible,input:focus-visible,select:focus-visible{outline:3px solid var(--acc);outline-offset:2px}
.hero{padding:64px 0 40px;display:grid;grid-template-columns:1.1fr .9fr;gap:40px;align-items:center}.hostPic{position:relative;margin:0;border-radius:24px;overflow:hidden}.hostPic img{width:100%;height:clamp(240px,40vw,440px);object-fit:cover;display:block}.hostPic figcaption{position:absolute;left:0;right:0;bottom:0;padding:28px 24px 22px;background:linear-gradient(transparent,rgba(0,0,0,.72));color:#fff;display:flex;flex-direction:column;gap:4px}.hostPic b{font-size:clamp(20px,3vw,28px);letter-spacing:-.02em}.hostPic span{opacity:.9;max-width:52ch}
.lead{color:var(--mut);font-size:19px;max-width:48ch;margin:16px 0 24px}
.card{background:var(--soft);border-radius:24px;padding:24px}.mut{color:var(--mut)}section{padding:56px 0;border-top:1px solid var(--line)}
.g3{display:grid;grid-template-columns:repeat(3,1fr);gap:20px;margin-top:28px}.g2{display:grid;grid-template-columns:1fr 1fr;gap:16px}
.n{font:800 44px "Inter Tight",Inter,sans-serif;color:var(--acc)}label{font-weight:600;font-size:15px;display:block;margin-bottom:6px}
input,select{width:100%;min-height:48px;border:1px solid var(--line);border-radius:12px;padding:0 12px;font:inherit;background:var(--bg);color:var(--ink)}
.out{margin-top:18px;padding-top:18px;border-top:1px solid var(--line)}.big{font:800 40px "Inter Tight",Inter,sans-serif}
details{border-bottom:1px solid var(--line);padding:16px 0}summary{font-weight:600;cursor:pointer}
.grid{display:grid;grid-template-columns:repeat(auto-fill,minmax(240px,1fr));gap:20px;margin-top:24px}.home{text-decoration:none}.home .ph{aspect-ratio:4/3;border-radius:18px;background:var(--soft);overflow:hidden}.home img{width:100%;height:100%;object-fit:cover}
.chips{display:flex;flex-wrap:wrap;gap:8px;margin-top:16px}.chips a{border:1px solid var(--line);border-radius:999px;padding:8px 14px;text-decoration:none;font-size:15px}
.legal h2{font-size:22px;margin:28px 0 8px}.legal p,.legal li{color:var(--ink);max-width:70ch}.legal table{width:100%;border-collapse:collapse;font-size:15px}.legal th,.legal td{border:1px solid var(--line);padding:8px;text-align:left;vertical-align:top}
footer{border-top:1px solid var(--line);padding:32px 0;color:var(--mut);font-size:15px}
.nav .btn{white-space:nowrap}@media(max-width:480px){.nav .btn{min-height:40px;padding:0 10px;font-size:14px}.logo{font-size:18px}.nav nav{gap:4px!important}}
@media(max-width:800px){.hero,.g3,.g2{grid-template-columns:1fr}.hero{padding:36px 0 24px}}
@media(prefers-reduced-motion:reduce){*{transition:none!important;animation:none!important}}
/* ===== SkipNight design v2: one system for every page ===== */
a.btn{text-decoration:none;display:inline-flex;align-items:center;justify-content:center}a.btn:not(.pri):not(.sec):not(.dark){color:var(--ink)}
:root{--ink:light-dark(#1b2232,#eef1f6);--mut:light-dark(#5a6375,#a3acbb);--line:light-dark(#e4e8ef,#283041);
--soft:light-dark(#f2f4f8,#171c27);--card:light-dark(#ffffff,#131824);--bg:light-dark(#ffffff,#0d111a);
--acc:#e8432f;--acc-ink:#fff;--on:#fff;--grad:linear-gradient(100deg,#ff7a3d 0%,#e8432f 45%,#d9336b 100%);--navy:#141a28;--teal:#1b2232;--tl:light-dark(#1b2232,#eef1f6)}
body{font-family:Inter,system-ui,-apple-system,"Segoe UI",sans-serif;-webkit-font-smoothing:antialiased;text-rendering:optimizeLegibility;font-feature-settings:"cv11","ss01"}
h1,h2,h3,.ln-h{font-family:"Inter Tight",Inter,system-ui,sans-serif!important;font-weight:700!important;letter-spacing:-.035em!important;color:var(--ink)}
h1{line-height:1.02!important}h2{line-height:1.08!important}h3{letter-spacing:-.02em!important;line-height:1.2}
.logo{font-family:"Inter Tight",Inter,sans-serif!important;font-weight:700!important;letter-spacing:-.03em!important;color:var(--ink)!important}
p,li{color:inherit}.mut,.sub{color:var(--mut)}
/* buttons: pill, gradient primary, navy secondary */
.btn{border-radius:999px;font-weight:600;letter-spacing:-.01em;transition:transform .15s ease,filter .15s ease,background .15s ease}
.btn.pri{background:var(--grad)!important;border:0!important;color:#fff!important;box-shadow:0 8px 20px -8px rgba(232,67,47,.55)}
.btn.pri:hover{filter:brightness(1.05)}.btn:active{transform:scale(.98)}
.btn.sec,.btn.dark{background:var(--navy);color:#fff;border-color:var(--navy)}
/* no shouting labels */
[style*="text-transform:uppercase"]{text-transform:none!important;letter-spacing:0!important;font-size:15px!important;color:var(--acc)!important}
/* cards and surfaces */
.card,.box,.dbox{border-radius:24px!important;border:0;background:var(--soft)}
input,select,textarea{border-radius:14px!important;border-color:var(--line)!important}
input:focus,select:focus,textarea:focus{border-color:var(--ink)!important;outline:none;box-shadow:0 0 0 3px rgba(27,34,50,.12)}
:focus-visible{outline:2px solid var(--ink)!important;outline-offset:2px}
.dark{background:var(--navy)!important}
input[type=range]{accent-color:#e8432f}.w.hero{padding-left:20px;padding-right:20px}
"""
def page(path, title, desc, body, jsonld, extra_js=""):
    url = SITE + path
    out = f"""<!DOCTYPE html><html lang="en-IN"><head><meta charset="utf-8"><script>location.hostname==="www.skipnight.com"&&location.replace("https://skipnight.com"+location.pathname+location.search+location.hash)</script><meta name="viewport" content="width=device-width,initial-scale=1">
<title>{e(title)}</title><meta name="description" content="{e(desc)}"><link rel="canonical" href="{url}">
<meta property="og:type" content="website"><meta property="og:title" content="{e(title)}"><meta property="og:description" content="{e(desc)}"><meta property="og:url" content="{url}"><meta property="og:site_name" content="SkipNight — Pause Anywhere"><meta property="og:image" content="{SITE}/img/share.jpg"><meta property="og:image:width" content="1200"><meta property="og:image:height" content="630"><meta name="twitter:card" content="summary_large_image">
<link rel="preload" href="/fonts/inter.woff2" as="font" type="font/woff2" crossorigin><meta name="color-scheme" content="only light">
<style>{FONT}{CSS}</style><script type="application/ld+json">{json.dumps(jsonld, ensure_ascii=False)}</script><link rel="icon" href="/favicon.svg" type="image/svg+xml"><link rel="icon" href="/favicon.ico" sizes="32x32"><link rel="apple-touch-icon" href="/img/apple-touch-icon.png"><link rel="manifest" href="/site.webmanifest"><meta name="theme-color" content="#ffffff"></head><body>
<header><div class="w nav"><a class="logo" href="/">{LOGO}skipnight</a><nav style="display:flex;gap:8px"><a class="btn nh" href="/how-it-works.html">How it works</a><a class="btn" href="/blog/">Blog</a><a class="btn nh" href="/host.html">Become a host</a><a class="btn pri" href="{APP}">Find a home</a></nav></div></header>
<main>{body}</main>
<footer><div class="w"><p><b>SkipNight — Pause Anywhere.</b></p><p class="chips" style="margin:0 0 12px"><a href="/terms.html">Terms</a><a href="/privacy.html">Privacy</a><a href="/refunds.html">Cancellation &amp; refunds</a><a href="/host-agreement.html">Host agreement</a><a href="https://www.trustpilot.com/review/skipnight.com" target="_blank" rel="noopener">★ Review us on Trustpilot</a><a href="/contact.html">Contact</a><a href="/how-it-works.html">How it works</a><a href="/blog/">Blog</a></p><p>© 2026 SkipNight</p><div class="chips">{''.join(f'<a href="/hourly-stays/{s}.html">{n}</a>' for s,n,_,_ in CITIES)}</div></div></footer>
{extra_js}<script>(()=>{{const q=location.search;if(!q)return;try{{const p=new URLSearchParams(q);if(p.get("ref"))localStorage.setItem("sn_ref",p.get("ref").toUpperCase().slice(0,12));const s=p.get("src")||p.get("utm_source");if(s&&!localStorage.getItem("sn_src"))localStorage.setItem("sn_src",s.slice(0,60))}}catch(e){{}}document.querySelectorAll('a[href^="/host/"],a[href="/"]').forEach(a=>{{const u=new URL(a.href,location.href);new URLSearchParams(q).forEach((v,k)=>u.searchParams.set(k,v));a.href=u.pathname+u.search+u.hash}})}})()</script></body></html>"""
    # Cloudflare serves /terms from terms.html and redirects /terms.html to it, so link to /terms straight away
    return re.sub(r'((?:href=["\']|'+re.escape(SITE)+r')/[a-z0-9/_-]+)\.html', r'\1', out)

FAQ_HOST = [
 ("Is listing free?", "Yes. Listing is free. SkipNight keeps 12% of each booking you earn (including extras); guests pay a separate 8% service fee."),
 ("Can I still rent my home on BnB at night?", "Yes. Block the hours your night guests are in, right from your SkipNight calendar, so you only sell the time that would otherwise sit empty."),
 ("Who are the guests?", "Every guest confirms their email before booking and verifies a government ID before check-in. You see their name and reviews from other hosts, and you can message them before the slot."),
 ("Do I need to be on BnB?", "No. Any private home works. If you also rent on BnB or other sites, block those nights in your SkipNight calendar in a few taps."),
 ("What does SkipNight cost?", "Nothing to list. Guests pay SkipNight's part online when they book. You collect the rest at the door."),
 ("When do I get paid?", "Guests pay you directly at check-in, by cash or UPI. SkipNight never holds your money."),
 ("What if a guest cancels?", "Guests can cancel free up to 24 hours before the slot. If they cancel later or don't show up, they get no refund."),
 ("How fast does my home go live?", "Right away. Once your ID is verified, your home goes live the moment you publish it. Our team still looks over new homes and may ask you to fix photos or prices."),
]
def host_page():
    calc_js = """<script>
const f=document.getElementById('calc'),o=n=>'₹'+Math.round(n).toLocaleString('en-IN');
function run(){const p=+f.p.value||0,s=+f.s.value||0,d=+f.d.value||0,m=p*s*d*4.33*0.88;document.getElementById('res').textContent=o(m);document.getElementById('yr').textContent=o(m*12)}
f.addEventListener('input',run);run();
</script>"""
    faq = ''.join(f'<details><summary>{e(q)}</summary><p class="mut">{e(a)}</p></details>' for q,a in FAQ_HOST)
    body = f"""<style>.why6{{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:14px;margin-top:20px}}@media(max-width:900px){{.why6{{grid-template-columns:repeat(2,minmax(0,1fr))}}}}@media(max-width:620px){{.why6{{grid-template-columns:minmax(0,1fr)}}}}.why6 .card h3{{font-size:19px;margin:8px 0 4px}}.ico{{font-size:26px}}.cmpT{{width:100%;border-collapse:collapse;margin-top:18px;font-size:16px}}.cmpT th,.cmpT td{{text-align:left;padding:12px 10px;border-bottom:1px solid var(--line)}}.cmpT td:last-child,.cmpT th:last-child{{font-weight:700}}@media(max-width:480px){{.cmpT{{font-size:14.5px}}.cmpT th,.cmpT td{{padding:10px 8px 10px 0;overflow-wrap:anywhere}}}}.steps4{{display:grid;grid-template-columns:repeat(auto-fit,minmax(220px,1fr));gap:14px;margin-top:20px}}.dark{{background:#141a28;color:#f2f4f8;padding:56px 0}}.dark h2{{color:#fff}}.dark .mut{{color:#b9bcbf}}.req li{{margin:8px 0}}</style>
<div class="w hero"><div><p class="mut" style="font-weight:700;letter-spacing:.06em;text-transform:uppercase;font-size:13px">For owners and BnB hosts</p><h1>Earn from the hours your home sits empty.</h1>
<p class="lead">List your villa, apartment or farmhouse for 3, 6 or 12-hour slots. Keep your nights on BnB. Guests pay you at the door.</p>
<a class="btn pri" href="{HOST}#new">List your home, it's free</a> <a class="btn" href="#how">How it works</a>
<p class="mut" style="margin-top:14px;font-size:15px">No setup fee · No monthly fee · 12% only when you get a booking</p></div>
<form class="card" id="calc" aria-labelledby="ct" onsubmit="return false"><h2 id="ct" style="font-size:24px">What could you earn?</h2><p class="mut" style="margin:6px 0 16px">What you collect at the door, after SkipNight's 12%.</p>
<div class="g2"><div><label for="p">6-hour price (₹)</label><input id="p" name="p" type="number" min="0" value="3000"></div><div><label for="s">Slots per day</label><select id="s" name="s"><option>1</option><option selected>2</option></select></div></div>
<div style="margin-top:14px"><label for="d">Days booked per week</label><input id="d" name="d" type="range" min="1" max="7" value="3" aria-valuetext="days per week" style="min-height:auto;padding:0"></div>
<div class="out" aria-live="polite"><div class="mut">About per month</div><div class="big" id="res">–</div><div class="mut">About <span id="yr"></span> a year. Real earnings depend on demand, price and how often you open your calendar.</div></div></form></div>

<section><div class="w"><h2>Why hosts choose SkipNight</h2><div class="why6">
<div class="card"><span class="ico">💵</span><h3>Paid at the door</h3><p class="mut">Guests pay you directly at check-in, by cash or UPI. We never hold your money and there's no payout to wait for.</p></div>
<div class="card"><span class="ico">🌙</span><h3>Keep your night bookings</h3><p class="mut">Already booked for the night elsewhere? Block those hours in your calendar in a few taps, so you never double-book.</p></div>
<div class="card"><span class="ico">🕑</span><h3>Sell the gaps</h3><p class="mut">Guest leaving early or arriving late? Open just those hours for short stays in a few taps.</p></div>
<div class="card"><span class="ico">🪪</span><h3>Only serious guests</h3><p class="mut">Every guest pays part of the price online to confirm, and verifies a government ID before check-in.</p></div>
<div class="card"><span class="ico">🎛</span><h3>Your hours, your prices</h3><p class="mut">Choose your open hours, slot prices, cleaning gap and guest limit. Get price tips based on similar homes nearby.</p></div>
<div class="card"><span class="ico">📣</span><h3>Ready to share</h3><p class="mut">Every home gets its own link, a story picture, a QR poster and a WhatsApp message, made for you.</p></div>
</div></div></section>

<section style="padding-top:0;border:0"><div class="w"><figure class="hostPic"><img src="/img/host-room.webp" alt="A bright, made-up bedroom with a balcony door open" loading="lazy" width="1600" height="1067"><figcaption><b>Ready by noon, empty till check-in?</b><span>Those hours can earn. Open 3, 6 or 12-hour slots around your night bookings.</span></figcaption></figure></div></section>
<section id="how"><div class="w"><h2>Already on Airbnb? List in 2 minutes.</h2><p class="mut">Copy your listing link, paste it, done. We bring over your photos, title, description and rooms.</p><div class="steps4">
<div class="card"><div class="n">1</div><h3>Copy your Airbnb link</h3><p class="mut">Open your listing on Airbnb, tap Share and copy the link.</p></div>
<div class="card"><div class="n">2</div><h3>Paste it in SkipNight</h3><p class="mut">Tap List a home and paste. Your photos, title, description and rooms fill in by themselves.</p></div>
<div class="card"><div class="n">3</div><h3>Add address and prices</h3><p class="mut">Pick your address, set open hours and your 3, 6 and 12-hour prices. Verify your ID once.</p></div>
<div class="card"><div class="n">4</div><h3>Go live and earn</h3><p class="mut">Guests book your empty daytime hours and pay you at the door. No Airbnb listing? Add your home by hand in about 10 minutes.</p></div>
</div></div></section>

<section><div class="w"><h2>Simple, fair pricing</h2><p class="mut">You only pay when SkipNight brings you a booking.</p>
<table class="cmpT"><thead><tr><th></th><th>Many day-use platforms</th><th>SkipNight</th></tr></thead><tbody>
<tr><td>Commission</td><td>Often 25–30%</td><td>12%</td></tr>
<tr><td>When you get paid</td><td>After the stay, on a payout cycle</td><td>At check-in, directly from the guest</td></tr>
<tr><td>Setup or monthly fees</td><td>Varies</td><td>None</td></tr>
<tr><td>Who can list</td><td>Hotels only</td><td>Private homes, villas and apartments</td></tr>
</tbody></table></div></section>

<section><div class="w g2" style="align-items:start"><div><h2>Earn more per booking</h2><p class="mut" style="margin-top:12px">Add extras guests can buy with their slot: decorations, a cake, a projector, late check-out, a photographer. You keep 88% of every extra too. Homes with a pool, a terrace or great light for shoots get booked most.</p></div>
<div class="card"><h3 style="margin:0 0 8px">What your home needs</h3><ul class="req" style="padding-left:20px;margin:0"><li>A clean, private space with its own entry</li><li>At least 5 good photos</li><li>Your exact address and a map pin (only shown to booked guests)</li><li>Your ID and a UPI ID or bank account</li><li>Permission to rent it out, if you're not the owner</li></ul></div></div></section>

<section class="dark"><div class="w"><h2>You stay in control.</h2><p class="mut" style="margin-top:12px;max-width:640px">Open only the hours you want, block any day in one tap, and message guests before they arrive. Phone numbers stay hidden until a guest books, and a cleaning gap is kept free after every booking.</p>
<p style="margin-top:22px"><a class="btn pri" href="{HOST}#new">List your home, it's free</a></p></div></section>

<section><div class="w"><h2>Questions owners ask</h2><div style="margin-top:16px">{faq}</div></div></section>"""
    ld = {"@context":"https://schema.org","@graph":[
      {"@type":"Organization","name":"SkipNight","slogan":"Pause Anywhere","url":SITE,"parentOrganization":{"@type":"Organization","name":"Red Flag Homes Network Pvt Ltd"}},
      {"@type":"FAQPage","mainEntity":[{"@type":"Question","name":q,"acceptedAnswer":{"@type":"Answer","text":a}} for q,a in FAQ_HOST]}]}
    return page("/host.html","List your home by the hour | Earn more with SkipNight",
      "Rent your villa or apartment by the hour for 3, 6 or 12-hour slots. Verified guests, paid at check-in, free to list. Keep your nights on BnB.", body, ld, calc_js)

# city centre and how far around it a home still counts, in km
AREA = {'lucknow': (26.85, 80.95, 45), 'delhi': (28.61, 77.21, 45), 'gurugram': (28.46, 77.03, 25), 'noida': (28.54, 77.39, 25), 'mumbai': (19.08, 72.88, 45), 'bengaluru': (12.97, 77.59, 45), 'pune': (18.52, 73.86, 45), 'hyderabad': (17.39, 78.49, 45), 'jaipur': (26.91, 75.79, 45), 'goa': (15.49, 73.83, 60), 'delhi-airport': (28.556, 77.1, 14), 'mumbai-airport': (19.09, 72.866, 12)}
def city_page(slug, name, areas, uses):
    lat, lng, km = AREA[slug]; find = {"delhi-airport":"Aerocity, Delhi","mumbai-airport":"Vile Parle, Mumbai"}.get(slug, name)
    faq = [(f"Can I book a private home by the hour in {name}?", f"Yes. SkipNight lists verified private homes in {name} that you can book for 3, 6 or 12 hours — no overnight stay needed."),
           ("Is it safe?", "Every host shows a government ID before their home goes live, and guests verify theirs before check-in. You pay a small part online and the rest to the host at the door. The exact address is shared once you're booked."),
           ("What does it cost?", "You see one all-in price before you pay, including the 8% service fee. No deposit and no cleaning fee."),
           ("Can I cancel?", "Yes. Cancel up to 24 hours before your slot and you get back everything you paid online.")]
    js = f"""<script type="module">
const g=document.getElementById('homes'),A='{SB_URL}/rest/v1/',K={{apikey:'{SB_KEY}','Content-Type':'application/json'}},C=[{lat},{lng}],KM={km};
const esc=s=>String(s??'').replace(/[&<>"']/g,c=>'&#'+c.charCodeAt(0)+';'),inr=p=>'₹'+Math.round(p/100).toLocaleString('en-IN');
const far=(a,b)=>{{const r=Math.PI/180,x=(b[1]-a[1])*r*Math.cos((a[0]+b[0])/2*r),y=(b[0]-a[0])*r;return Math.hypot(x,y)*6371}};
const link=l=>'/h/'+String(l.title).toLowerCase().normalize('NFKD').replace(/[^a-z0-9]+/g,'-').replace(/^-+|-+$/g,'').slice(0,60)+'-'+l.id.slice(0,8);
const join=()=>{{g.innerHTML=`<form class="card" id="wl" style="grid-column:1/-1;max-width:560px"><h3 style="margin:0 0 6px">Be first in {e(name)}</h3><p class="mut" style="margin:0 0 14px">No homes are open here yet. Leave your email and we'll write when the first one is.</p><label for="we">Email</label><div style="display:flex;gap:8px;flex-wrap:wrap"><input id="we" type="email" autocomplete="email" required placeholder="you@mail.com" style="flex:1 1 220px;width:auto;background:#fff"><button class="btn pri">Tell me first</button></div><p id="wm" role="status" class="mut" style="margin:10px 0 0;font-size:15px">Own a home here? <a href="/host.html">List it for free</a>.</p></form>`;
 document.getElementById('wl').onsubmit=async e=>{{e.preventDefault();const b=e.target.querySelector('button'),m=document.getElementById('wm');b.disabled=true;
  try{{const r=await fetch(A+'rpc/join_waitlist',{{method:'POST',headers:K,body:JSON.stringify({{p_email:document.getElementById('we').value,p_place:{json.dumps(name)},p_role:'guest'}})}});if(!r.ok)throw new Error((await r.json().catch(()=>({{}}))).message||'');e.target.innerHTML='<h3 style="margin:0 0 6px">You’re on the list</h3><p class="mut" style="margin:0">We’ll email you when the first home opens in {e(name)}.</p>'}}catch(x){{m.textContent=x.message||"That didn't go through. Please try again.";b.disabled=false}}}}}};
try{{const [L,P]=await Promise.all([fetch(A+'listings?select=id,title,city,photos,rating_avg,review_count,slot_prices(hours,price_paise)&status=eq.listed&is_sample=eq.false&limit=200',{{headers:K}}).then(r=>r.ok?r.json():Promise.reject()),fetch(A+'rpc/public_locations',{{method:'POST',headers:K,body:'{{}}'}}).then(r=>r.ok?r.json():[]).catch(()=>[])]);
 const near=L.map(l=>{{const p=P.find(x=>x.id===l.id);return{{l,d:p&&p.lat?far(C,[+p.lat,+p.lng]):l.city&&l.city.toLowerCase()==={json.dumps(name.lower())}?0:1e9}}}}).filter(x=>x.d<=KM).sort((a,b)=>a.d-b.d).slice(0,12);
 if(!near.length)join();else g.innerHTML=near.map(({{l}})=>{{const p=(l.slot_prices||[]).filter(x=>x.price_paise>0).sort((a,b)=>a.hours-b.hours)[0];return `<a class="home" href="${{link(l)}}"><div class="ph">${{l.photos&&l.photos[0]?`<img src="${{esc(l.photos[0])}}" alt="${{esc(l.title)}}" loading="lazy">`:''}}</div><h3 style="margin-top:10px">${{esc(l.title)}}</h3><p class="mut" style="margin:4px 0">${{esc(l.city)}}${{p?' · '+inr(p.price_paise)+' for '+p.hours+' hours':''}}${{l.review_count?' · ★ '+(+l.rating_avg).toFixed(1):''}}</p></a>`}}).join('')
}}catch(x){{g.innerHTML='<p class="mut">Homes couldn’t load just now. <a href="{APP}">See all homes</a>.</p>'}}
</script>"""
    body = f"""<div class="w" style="padding:56px 20px 24px"><p class="mut" style="margin:0 0 8px"><a href="/">Home</a> › Hourly stays › {e(name)}</p>
<h1>Private homes by the hour in {e(name)}</h1>
<p class="lead">Book a verified villa, penthouse or apartment in {e(name)} for 3, 6 or 12 hours — perfect for {e(uses)}. Popular areas: {e(areas)}.</p>
<a class="btn pri" href="{APP}?city={urllib.parse.quote(find)}">Search homes in {e(name)}</a></div>
<section style="border:0;padding-top:16px"><div class="w"><h2>Homes in {e(name)}</h2><div class="grid" id="homes" aria-live="polite"><p class="mut">Loading homes…</p></div></div></section>
<section><div class="w g3" style="margin-top:0"><div class="card"><h3>Only pay for the hours you need</h3><p class="mut">No overnight rate for a 5-hour plan. Pick a slot and a start time.</p></div>
<div class="card"><h3>Verified, private homes</h3><p class="mut">Every host's ID is checked before their home goes live. The home is yours alone for your slot.</p></div>
<div class="card"><h3>Make it special</h3><p class="mut">Add decor, a cake or a photographer when you book — set up before you arrive.</p></div></div></section>
<section><div class="w"><h2>Questions about hourly stays in {e(name)}</h2><div style="margin-top:16px">{''.join(f'<details><summary>{e(q)}</summary><p class="mut">{e(a)}</p></details>' for q,a in faq)}</div>
<p style="margin-top:24px" class="mut">Own a home in {e(name)}? <a href="/host.html">Earn from its empty daytime hours</a>.</p></div></section>"""
    ld = {"@context":"https://schema.org","@graph":[
      {"@type":"BreadcrumbList","itemListElement":[{"@type":"ListItem","position":1,"name":"Home","item":SITE+"/"},{"@type":"ListItem","position":2,"name":f"Hourly stays in {name}","item":f"{SITE}/hourly-stays/{slug}.html"}]},
      {"@type":"FAQPage","mainEntity":[{"@type":"Question","name":q,"acceptedAnswer":{"@type":"Answer","text":a}} for q,a in faq]}]}
    return page(f"/hourly-stays/{slug}.html", f"Hourly stays in {name} | Book private homes by the hour · SkipNight",
      f"Book verified private villas and apartments in {name} for 3, 6 or 12 hours. All-in prices, no deposit. Ideal for {uses}.", body, ld, js)

os.makedirs(os.path.join(OUT,"hourly-stays"), exist_ok=True)
open(os.path.join(OUT,"host.html"),"w").write(host_page())
import howpage
open(os.path.join(OUT,"how-it-works.html"),"w").write(howpage.how_page(page,e,SITE,APP))
for c in CITIES: open(os.path.join(OUT,"hourly-stays",c[0]+".html"),"w").write(city_page(*c))
import legal
for slug,(t,d,body) in legal.PAGES.items():
    html_=f'<div class="w legal" style="padding:48px 20px;max-width:780px"><h1>{e(t)}</h1><p class="lead">{e(d)}</p><p class="mut">Last updated {legal.C["updated"]}</p>{"".join(body)}</div>'
    open(os.path.join(OUT,slug+".html"),"w").write(page(f"/{slug}.html",f"{t} · SkipNight",d,html_,{"@context":"https://schema.org","@type":"WebPage","name":t}))

import blog, datetime
posts = blog.load(os.path.join(os.path.dirname(__file__), "posts"))
os.makedirs(os.path.join(OUT,"blog"), exist_ok=True)
fd = lambda d: datetime.date.fromisoformat(d).strftime("%-d %b %Y")
cards = "".join(f'<a class="bcard" href="/blog/{p["slug"]}.html"><span class="bcov">{p["cover"]}</span><span class="mut">{fd(p["date"])} · {p["mins"]} min read</span><h3>{e(p["title"])}</h3><p class="mut">{e(p["desc"])}</p></a>' for p in posts)
BCSS = "<style>.bgrid{display:grid;grid-template-columns:repeat(auto-fit,minmax(280px,1fr));gap:18px;margin-top:28px}.bcard{display:flex;flex-direction:column;gap:8px;text-decoration:none;border:1px solid var(--line);border-radius:20px;padding:22px;transition:transform .15s}.bcard:hover{transform:translateY(-2px)}.bcov{display:grid;place-items:center;height:150px;border-radius:14px;background:var(--soft);font-size:56px}.bcard p{margin:0}.post{max-width:720px;margin:0 auto;padding:48px 20px}.post h2{font-size:26px;margin:30px 0 8px}.post li{margin:6px 0}</style>"
open(os.path.join(OUT,"blog","index.html"),"w").write(page("/blog/","The SkipNight blog · Ideas for hourly stays","Ideas, guides and stories about booking private homes by the hour, and earning from empty hours as a host.",
  BCSS+f'<div class="w" style="padding:48px 20px"><h1>The SkipNight blog</h1><p class="lead mut">Ideas for the hours in between, and guides for hosts.</p><div class="bgrid">{cards}</div></div>',
  {"@context":"https://schema.org","@type":"Blog","name":"The SkipNight blog","url":SITE+"/blog/"},'<script src="/blog/blog.js" data-mode="index" defer></script>'))
open(os.path.join(OUT,"blog","post.html"),"w").write(page("/blog/post.html","The SkipNight blog","Ideas, guides and stories about booking private homes by the hour.",
  BCSS+'<article class="post"><p class="mut">Loading…</p></article>',{"@context":"https://schema.org","@type":"WebPage","name":"SkipNight blog post"},'<script src="/blog/blog.js" data-mode="post" defer></script>'))
for i,p in enumerate(posts):
    more = "".join(f'<a class="bcard" href="/blog/{q["slug"]}.html"><span class="mut">{fd(q["date"])}</span><h3>{e(q["title"])}</h3></a>' for q in posts if q is not p)[:4000]
    body = BCSS+f'<article class="post"><p class="mut"><a href="/blog/">← All posts</a></p><span class="bcov" aria-hidden="true">{p["cover"]}</span><h1 style="font-size:clamp(30px,5vw,46px);margin-top:20px">{e(p["title"])}</h1><p class="mut">{fd(p["date"])} · {p["mins"]} min read</p>{p["html"]}</article><div class="w" style="padding:0 20px 48px"><h2>More from the blog</h2><div class="bgrid">{more}</div></div>'
    open(os.path.join(OUT,"blog",p["slug"]+".html"),"w").write(page(f"/blog/{p['slug']}.html",f"{p['title']} · SkipNight",p["desc"],body,
      {"@context":"https://schema.org","@type":"BlogPosting","headline":p["title"],"description":p["desc"],"datePublished":p["date"],"author":{"@type":"Organization","name":"SkipNight"},"publisher":{"@type":"Organization","name":"SkipNight"},"mainEntityOfPage":SITE+f"/blog/{p['slug']}.html"},'<script src="/blog/blog.js" data-mode="static" data-slug="'+p["slug"]+'" defer></script>'))
urls = ["/","/how-it-works.html","/host.html","/blog/"]+[f"/blog/{p['slug']}.html" for p in posts]+[f"/{k}.html" for k in legal.PAGES]+[f"/hourly-stays/{c[0]}.html" for c in CITIES]
open(os.path.join(OUT,"sitemap-pages.txt"),"w").write("".join(u.removesuffix(".html")+"\n" for u in urls))  # functions/sitemap.xml.js adds live homes and posts
open(os.path.join(OUT,"robots.txt"),"w").write(f"User-agent: *\nAllow: /\nDisallow: /host/\nDisallow: /admin/\nSitemap: {SITE}/sitemap.xml\n")
print("built", len(urls), "pages")
