# /how-it-works.html — written fresh for SkipNight
FAQ_HOW = [
 ("How long can I book a home for?", "3, 6 or 12 hours. You choose the start time, any time the home is open and free."),
 ("Can unmarried couples book?", "Yes. Couples are welcome, married or not. Hosts agree not to turn guests away for their relationship status, and no one asks for a marriage certificate."),
 ("How do I pay?", "You pay a small part online to confirm. You pay the rest to the host when you arrive, by cash or UPI."),
 ("Can I cancel?", "Yes. Cancel up to 24 hours before your slot and you get back everything you paid online."),
 ("Can friends come with me?", "Yes, up to the number of guests the home allows. It's shown on every listing."),
 ("What do I need to book?", "An account with a verified email. You'll also need a government ID, which you verify in the app any time before check-in."),
 ("Is my first booking cheaper?", "Yes. Homes with the First hour free badge take one hour off by themselves. At other homes, the code FIRSTHOUR does it once for you. T&C apply."),
]
def how_page(page, e, SITE, APP):
    faq = ''.join(f'<details><summary>{e(q)}</summary><p class="mut">{e(a)}</p></details>' for q,a in FAQ_HOW)
    who = [("✈️","Travellers","Long layover or an early arrival? Shower, sleep and reset before you move on.","09:00","15:00"),
           ("💻","Workdays","A quiet home with Wi-Fi when home is noisy and the café is full.","10:00","16:00"),
           ("🌴","Day trips","In a city for the day? Keep a calm base to rest between plans.","11:00","17:00"),
           ("🎉","Celebrations and shoots","Birthdays, proposals, pool parties and content shoots in a home that looks the part.","15:00","21:00")]
    def strip(a,b):
        s=int(a[:2]);t=int(b[:2]);L=(s-7)/16*100;W=(t-s)/16*100
        A,B=[f"{(h%12) or 12} {'am' if h<12 else 'pm'}" for h in (s,t)]
        return f'<div class="tl" aria-label="{A} to {B}"><span style="left:{L:.1f}%;width:{W:.1f}%"></span></div><div class="tlx mut"><span>{A}</span><span>{B}</span></div>'
    IMG={"Travellers":"img/who-travel.webp","Workdays":"img/who-work.webp","Day trips":"img/who-day.webp","Celebrations and shoots":"img/who-party.webp"}
    whoh = ''.join(f'<div class="card who">{(f"<img class=whoI src=/{IMG[t]} alt=\"\" loading=lazy width=400 height=440>" if t in IMG else f"<span class=ico>{i}</span>")}<h3>{e(t)}</h3><p class="mut">{e(d)}</p>{strip(a,b)}</div>' for i,t,d,a,b in who)
    body = f"""<style>
.hw-hero{{position:relative;isolation:isolate;color:#fff;padding:72px 0 64px;overflow:hidden}}
.hw-hero img{{position:absolute;inset:0;width:100%;height:100%;object-fit:cover;z-index:-2}}
.hw-hero::after{{content:"";position:absolute;inset:0;z-index:-1;background:linear-gradient(180deg,rgba(8,10,12,.55),rgba(8,10,12,.85))}}
.hw-hero h1{{color:#fff;font-size:clamp(44px,8vw,88px);line-height:.95;letter-spacing:-.045em;max-width:12ch}}
.hw-hero .lead{{color:#e7e3dc;max-width:46ch}}
.demo{{background:#fff;color:#141414;border-radius:22px;padding:20px;max-width:440px;margin-top:26px;box-shadow:0 18px 48px rgba(0,0,0,.35)}}
.demo .row3{{display:grid;grid-template-columns:repeat(3,1fr);text-align:center;margin-top:14px}}.demo b{{display:block;font-size:22px}}
.tl{{position:relative;height:10px;border-radius:999px;background:#ece8e1;margin-top:14px}}.tl span{{position:absolute;top:0;bottom:0;border-radius:999px;background:var(--acc,#f2542d)}}
.tlx{{display:flex;justify-content:space-between;font-size:13px;margin-top:6px}}
.step{{display:grid;grid-template-columns:minmax(0,1fr) minmax(0,1fr);gap:28px;align-items:center;padding:40px 0;border-bottom:1px solid var(--line)}}
.step .num{{font-size:88px;font-weight:800;line-height:1;color:var(--acc,#f2542d);letter-spacing:-.05em}}
.step h2{{margin:6px 0 8px}}
.vis{{background:var(--soft);border-radius:22px;padding:22px;min-height:200px}}
.pins{{position:relative;height:200px}}.pins span{{position:absolute;background:#141414;color:#fff;border-radius:999px;padding:6px 12px;font-weight:700;font-size:14px;box-shadow:0 4px 12px rgba(0,0,0,.2)}}.pins span.on{{background:var(--acc,#f2542d)}}
.packs{{display:grid;grid-template-columns:repeat(3,1fr);gap:10px}}.packs div{{background:#fff;border-radius:16px;padding:14px;text-align:center;border:1px solid var(--line)}}.packs div.on{{border:2px solid var(--acc,#f2542d)}}.packs b{{display:block;font-size:20px}}
.whoG{{display:grid;grid-template-columns:repeat(auto-fit,minmax(240px,1fr));gap:14px;margin-top:20px}}.who .ico{{font-size:28px}}.stepI{{display:block;width:100%;height:220px;object-fit:cover;border-radius:16px;margin-bottom:14px}}.whoI{{width:calc(100% + 40px);margin:-20px -20px 4px;height:200px;object-fit:cover;border-radius:18px 18px 0 0;display:block}}.who{{overflow:hidden}}.who h3{{margin:8px 0 4px}}
.whyL{{display:grid;grid-template-columns:repeat(auto-fit,minmax(220px,1fr));gap:18px;margin-top:20px}}.whyL b{{display:block;font-size:18px;margin-bottom:4px}}
@media(max-width:720px){{.step{{grid-template-columns:minmax(0,1fr)}}.step .num{{font-size:64px}}}}@media(max-width:380px){{.vis{{padding:16px}}.packs{{gap:6px;grid-template-columns:repeat(3,minmax(0,1fr))}}.packs div{{padding:12px 6px}}.packs b{{font-size:17px}}}}
</style>
<section class="hw-hero"><img src="/img/hero-sun.webp" alt="" width="1400" height="788"><div class="w">
<h1>Your home, on your time.</h1>
<p class="lead">Book a private home for 3, 6 or 12 hours. Pick the start time, pay a small part online, and pay the host the rest when you arrive.</p>
<div class="demo" aria-label="Example booking"><b style="font-size:16px">Example: a 3-hour afternoon</b>{strip("15:00","18:00")}
<div class="row3"><div><span class="mut">Arrive</span><b>3 pm</b></div><div><span class="mut">Leave</span><b>6 pm</b></div><div><span class="mut">You pay for</span><b>3 hours</b></div></div></div>
<p style="margin-top:24px"><a class="btn pri" href="{APP}">Find a home</a></p></div></section>

<section><div class="w">
<div class="step"><div><div class="num">1</div><h2>Choose your home</h2><p class="mut">Search any city, or tap "Homes near me". Every home shows its photos, house rules, guest limit and the exact price for each slot. Save favourites to compare later.</p></div>
<div class="vis pins" aria-hidden="true" style="background:linear-gradient(rgba(0,0,0,.18),rgba(0,0,0,.18)),url(/img/step-search.webp) center/cover"><span style="left:8%;top:18%">₹1,800</span><span class="on" style="left:42%;top:40%">₹2,999</span><span style="left:70%;top:12%">₹3,400</span><span style="left:20%;top:68%">₹2,200</span><span style="left:64%;top:70%">₹4,200</span></div></div>
<div class="step"><div><div class="num">2</div><h2>Pick 3, 6 or 12 hours</h2><p class="mut">Choose a slot length and a start time. Only free times are shown, so there's no back-and-forth. Add extras like decorations or a cake if the host offers them.</p></div>
<div class="vis" aria-hidden="true"><div class="packs"><div><span class="mut">3 hours</span><b>₹1,800</b></div><div class="on"><span class="mut">6 hours</span><b>₹2,999</b></div><div><span class="mut">12 hours</span><b>₹4,800</b></div></div><p class="mut" style="margin:14px 0 0;font-size:14px">Example prices. Each host sets their own.</p></div></div>
<div class="step" style="border:0"><div><div class="num">3</div><h2>Confirm and arrive</h2><p class="mut">Pay a small part online to lock your slot. When you arrive, pay the host the rest by cash or UPI. Plans changed? Cancel free up to 24 hours before.</p></div>
<div class="vis" aria-hidden="true" style="overflow:hidden"><img class="stepI" src="/img/step-arrive.webp" alt="" loading="lazy" width="900" height="600"><div class="packs" style="grid-template-columns:1fr 1fr"><div class="on"><span class="mut">Pay now</span><b>₹600</b></div><div><span class="mut">Pay host at the door</span><b>₹2,639</b></div></div><p class="mut" style="margin:14px 0 0;font-size:14px">For a ₹2,999 six-hour slot.</p></div></div>
</div></section>

<section style="background:var(--soft)"><div class="w"><h2>Who books by the hour?</h2><p class="mut">Anyone who needs a beautiful, private place for part of the day.</p><div class="whoG">{whoh}</div></div></section>

<section><div class="w"><h2>Why SkipNight</h2><div class="whyL">
<div><b>Private homes, not hotel rooms</b><p class="mut">Villas, apartments and farmhouses with pools, terraces and real character.</p></div>
<div><b>Real people, checked</b><p class="mut">Hosts show a government ID before their home goes live. Guests verify theirs before check-in.</p></div>
<div><b>Pay host at the door</b><p class="mut">Only a small part is paid online. The rest goes straight to the host.</p></div>
<div><b>Your first hour is on us*</b><p class="mut">Look for the First hour free badge, or use the code FIRSTHOUR once at any other home. <a href="/terms.html#first-hour">*T&amp;C apply</a>.</p></div>
</div></div></section>

<section><div class="w"><h2>Common questions</h2><div style="margin-top:16px">{faq}</div>
<div class="card" style="margin-top:36px;text-align:center"><h2 style="margin:0 0 8px">Find a home by the hour</h2><p class="mut">Search any city and see what's free today.</p><p style="margin-top:16px"><a class="btn pri" href="{APP}">Search homes</a></p></div></div></section>"""
    ld = {"@context":"https://schema.org","@graph":[
      {"@type":"HowTo","name":"How to book a home by the hour on SkipNight","step":[{"@type":"HowToStep","name":"Choose your home"},{"@type":"HowToStep","name":"Pick 3, 6 or 12 hours"},{"@type":"HowToStep","name":"Confirm and arrive"}]},
      {"@type":"FAQPage","mainEntity":[{"@type":"Question","name":q,"acceptedAnswer":{"@type":"Answer","text":a}} for q,a in FAQ_HOW]}]}
    return page("/how-it-works.html","How SkipNight works | Book a home by the hour","Book a private home for 3, 6 or 12 hours. Pick your start time, pay a small part online and the rest at the door. Free cancellation up to 24 hours before.",body,ld)
