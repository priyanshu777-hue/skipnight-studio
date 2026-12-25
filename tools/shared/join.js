/* ---- logging in without a password, for guests and hosts. New people give a name and an email; people we know get a 6-digit code ---- */
const IBB=`<img class="fhb ibh" alt="" src="data:image/svg+xml,%3Csvg xmlns=%22http://www.w3.org/2000/svg%22 viewBox=%220 0 64 70%22 aria-hidden=%22true%22%3E%3Cdefs%3E%3ClinearGradient id=%22ibR%22 x1=%220%22 y1=%220%22 x2=%221%22 y2=%221%22%3E%3Cstop offset=%220%22 stop-color=%22%23ffffff%22/%3E%3Cstop offset=%22.5%22 stop-color=%22%23b9bec8%22/%3E%3Cstop offset=%221%22 stop-color=%22%23f4f5f7%22/%3E%3C/linearGradient%3E%3ClinearGradient id=%22ibG%22 x1=%220%22 y1=%220%22 x2=%220%22 y2=%221%22%3E%3Cstop offset=%220%22 stop-color=%22%237db4ff%22/%3E%3Cstop offset=%22.55%22 stop-color=%22%232f6df6%22/%3E%3Cstop offset=%221%22 stop-color=%22%231b3fb5%22/%3E%3C/linearGradient%3E%3C/defs%3E%3Cpath d=%22M32 2l28 16v34L32 68 4 52V18z%22 fill=%22url%28%23ibR%29%22/%3E%3Cpath d=%22M32 7l24 13.8v28.4L32 63 8 49.2V20.8z%22 fill=%22url%28%23ibG%29%22/%3E%3Cpath d=%22M10 30c10-6 18 4 28-2s14-2 16 0%22 fill=%22none%22 stroke=%22%23fff%22 stroke-opacity=%22.45%22 stroke-width=%222.4%22 stroke-linecap=%22round%22/%3E%3Cpath d=%22M10 44c10-6 18 4 28-2s14-2 16 0%22 fill=%22none%22 stroke=%22%23fff%22 stroke-opacity=%22.28%22 stroke-width=%222.4%22 stroke-linecap=%22round%22/%3E%3Cpath d=%22M36.5 16L20.5 38.5h9.6L27 54l16.5-23H33.6z%22 fill=%22%23fff%22/%3E%3Cpath d=%22M48 12l1.6 3.4 3.4 1.6-3.4 1.6L48 22l-1.6-3.4L43 17l3.4-1.6z%22 fill=%22%23fff%22/%3E%3C/svg%3E">`;
const WHO={nm:"",ph:"",em:"",cp:""};   // what someone typed, kept while they look around
const mailOk=s=>/^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/.test(String(s).trim());
/* catches the usual slips, so the booking doesn't go to an address that isn't theirs */
const mailFix=s=>{const m=/^(.+)@(.+)$/.exec(String(s).trim().toLowerCase()),g=m&&(/^(g(mial|amil|mai|mal|mil|nail|maill|meil|mali)\.com?|gmail\.(co|con|cm|om|in|comm|coom|vom|xom))$/.test(m[2])?"gmail.com":/^(ya(ho|hho|hooo|oo)\.com|yahoo\.(con|co|cm))$/.test(m[2])?"yahoo.com":/^(hotm(ial|al|ai|il)\.com|hotmail\.(con|co))$/.test(m[2])?"hotmail.com":/^(outl(ok|ook)\.(con|co)|outlok\.com)$/.test(m[2])?"outlook.com":/^(icl?oud\.(con|co)|iclod\.com|icoud\.com)$/.test(m[2])?"icloud.com":"");return g?m[1]+"@"+g:""};
/* no internet is not a wrong code: let the page say so */
const noNet=e=>{if(e&&/fetch|network|load failed/i.test(e.message||""))throw e;return e};
/* emails a 6-digit code. "code": it's on its way. "none": nobody has this email. "pw": codes can't be sent right now, so ask for the password */
async function sendCode(email){const e=noNet((await sb.auth.signInWithOtp({email:email.trim(),options:{shouldCreateUser:false}})).error);
 return !e||/after \d+ sec/i.test(e.message)?"code":/not allowed|not found|signups/i.test(e.message)?"none":"pw"}
/* makes the account and logs in: {id}. If the email already has one, says how that person gets in: {known:"code"} or {known:"pw"} */
async function quickJoin(email,name){email=email.trim();const pw="Aa1!"+[...crypto.getRandomValues(new Uint8Array(24))].map(x=>x.toString(16).padStart(2,"0")).join("");
 const {data,error}=await sb.auth.signUp({email,password:pw,options:{data:{full_name:name},emailRedirectTo:location.origin+"/"}}),has=noNet(error)?/registered|exists/i.test(error.message):!data.session;
 if(has){const k=await sendCode(email);return{known:k==="none"?"pw":k}}
 if(error)return{err:/rate|too many|after \d+ sec/i.test(error.message)?"Too many tries. Wait a minute and try again.":/invalid|valid email/i.test(error.message)?"That email doesn't look right. Check it.":"Couldn't make your account. Try again."};
 return{id:data.user.id}}
const codeIn=async(email,token)=>{const r=await sb.auth.verifyOtp({email:email.trim(),token,type:"email"});if(!noNet(r.error))await sb.rpc("mark_email_verified");return r},pwIn=async(email,password)=>{const r=await sb.auth.signInWithPassword({email:email.trim(),password});noNet(r.error);return r};
/* the login page: one box. put(html) shows it, done(message) runs once someone is in */
function joinBox({put,done,sub,step="who"}){let email=WHO.em,name=WHO.nm,msg="",okd="";
 const T={who:"Log in or sign up",code:"Check your email",pw:"Log in with your password",new:"Create your account",forgot:"Reset your password"},B={who:"Continue",code:"Log in",pw:"Log in",new:"Create my account",forgot:"Email me a reset link"};
 const fld=(id,l,a,v="",x="")=>`<div class="fld"><label for="${id}">${l}</label><input id="${id}" ${a} value="${esc(v)}" aria-describedby="${id}E"><span class="fe" id="${id}E" role="alert"></span>${x}</div>`,lk=(k,t)=>`<button type="button" class="lnk" data-st="${k}">${t}</button>`;
 const draw=()=>{const em=fld("who","Email",'type="email" inputmode="email" autocapitalize="none" spellcheck="false" autocomplete="email" placeholder="you@mail.com"',email,'<span class="co-fix" id="whoF"></span>');
  put(`<h1 style="margin-top:8px">${T[step]}</h1>
  <p class="sub">${msg||(step==="code"?`We sent a 6-digit code to <b>${esc(email)}</b>.`:step==="forgot"?"We email you a link to set a new one.":step==="pw"?"":sub)}</p>
  <form id="lf" novalidate>${step==="new"?fld("nm","Full name",'autocomplete="name"',name):""}${step==="code"?fld("code","Code",'class="otp" inputmode="numeric" autocomplete="one-time-code" maxlength="6"'):em}${step==="pw"?fld("pw","Password",'type="password" autocomplete="current-password"'):""}
  <button class="btn pri wide">${B[step]}</button>${step==="who"||step==="new"?'<p class="co-l" style="margin-top:12px">By carrying on you agree to the <a href="/terms" target="_blank" rel="noopener">Terms</a> and <a href="/privacy" target="_blank" rel="noopener">Privacy Policy</a>.</p>':""}</form>
  <p class="co-lk">${{who:lk("pw","Use a password"),code:lk("code","Send it again")+lk("pw","Use my password instead")+lk("who","Use another email"),pw:lk("code","Email me a code instead")+lk("forgot","Forgot password?"),new:lk("who","I already have an account"),forgot:lk("pw","Back")}[step]}</p>`);
  msg="";const first=$("#code")||(step==="new"&&!name?$("#nm"):step==="pw"&&email?$("#pw"):$("#who"));first.focus();
  const W=$("#who"),hint=()=>{const g=mailFix(W.value),e=$("#whoF");e.innerHTML=g&&okd!==W.value?`Did you mean <button type="button" class="lnk">${esc(g)}</button>?`:"";if(e.firstElementChild)e.firstElementChild.onclick=()=>{W.value=email=g;e.innerHTML="";$("#whoE").textContent=""};return g};if(W)W.onchange=hint;
  const bt=$("#lf .btn.pri"),busy=t=>{bt.disabled=!!t;bt.textContent=t||B[step]},err=(id,m)=>{busy("");$("#"+id+"E").textContent=m;$("#"+id).setAttribute("aria-invalid","true");$("#"+id).focus()},to=(s,m="")=>{step=s;msg=m;draw()};
  const code=async()=>{const k=await sendCode(email);k==="code"?to("code"):k==="none"?to("new",`We don't have an account for <b>${esc(email)}</b> yet. Add your name and you're in.`):to("pw","We can't email codes right now. Use your password.")};
  $("#lf").querySelectorAll("input").forEach(i=>i.oninput=()=>{i.removeAttribute("aria-invalid");$("#"+i.id+"E").textContent="";if(i.id==="code"){i.value=i.value.replace(/\D/g,"");if(i.value.length===6)$("#lf .btn.pri").click()}});
  document.querySelectorAll("[data-st]").forEach(b=>b.onclick=async()=>{const k=b.dataset.st;if(W)email=W.value.trim();if($("#nm"))name=$("#nm").value.trim();if(k!=="code")return to(k);if(!mailOk(email))return to("who");b.disabled=true;await code().catch(()=>{b.disabled=false;toast("Couldn't connect. Check your internet.")})});
  $("#lf").onsubmit=async e=>{e.preventDefault();if(bt.disabled)return;
   if(W){email=W.value.trim();if(!mailOk(email))return err("who","Enter a valid email");if((step==="who"||step==="new")&&okd!==email&&hint()){okd=email;return err("who","Check your email address")}}
   busy("One moment…");
   try{
    if(step==="who")return await code();
    if(step==="code"){const r=await codeIn(email,$("#code").value.trim());return r.error?err("code","That code isn't right, or it has run out"):await done()}
    if(step==="pw"){const {error}=await pwIn(email,$("#pw").value);return error?err("pw",/confirm/i.test(error.message)?"Confirm your email first. Check your inbox.":"Wrong email or password"):await done()}
    if(step==="forgot"){const {error}=await sb.auth.resetPasswordForEmail(email,{redirectTo:location.origin+"/#reset"});if(error)return err("who",error.message);put(`<h1>Check your email</h1><p>If <b>${esc(email)}</b> has an account, a link to set a new password is on its way.</p><button type="button" class="btn sec" id="lgB">Back to log in</button>`);$("#lgB").onclick=()=>to("who");return}
    name=$("#nm").value.trim();if(name.length<2)return err("nm","Enter your name");
    const r=await quickJoin(email,name);if(r.known)return to(r.known,r.known==="code"?`You already have an account. We sent a 6-digit code to <b>${esc(email)}</b>.`:"You already have an account. Use your password.");if(r.err)return err("who",r.err);
    await sb.from("profiles").update({full_name:name}).eq("id",r.id);await done("Welcome to SkipNight");
   }catch(x){busy("");toast("Couldn't connect. Check your internet.")}
  }};
 draw();
}
