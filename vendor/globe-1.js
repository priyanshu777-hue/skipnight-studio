/* The globe on the Admin overview: one picture (img/globe-1.webp, drawn from NASA's public height map) wrapped around a ball by the graphics chip.
   GLOBE.start(canvas, { lat, lng, r, onmove }) sways gently around a place, can be dragged, and calls onmove so pins can follow. */
window.GLOBE = (() => {
  const rad = Math.PI / 180;
  const VS = "#version 300 es\nin vec2 p;void main(){gl_Position=vec4(p,0.,1.);}";
  const FS = `#version 300 es
precision highp float;uniform vec2 c;uniform float r;uniform mat3 m;uniform sampler2D t;uniform float px;out vec4 o;
void main(){vec2 q=(gl_FragCoord.xy-c)/r;float d=dot(q,q),e=sqrt(d);float edge=smoothstep(1.+1.4*px,1.-1.4*px,e);
 vec3 glow=vec3(.62,.80,.86);float g=exp(-max(e-1.,0.)*13.)*.62;if(e>1.35){o=vec4(0.);return;}
 float z=sqrt(max(1.-d,0.));vec3 n=vec3(q,z),w=m*n;float u1=atan(w.x,w.z)/6.2831853+.5,u2=fract(u1+.5)-.5,v=.5-asin(clamp(w.y,-1.,1.))/3.14159265;
 float a1=fwidth(u1),a2=fwidth(u2);float u=a1<=a2*1.5+1e-3?u1:u2;vec3 k=texture(t,vec2(u,v)).rgb;
 vec3 L=normalize(vec3(-.45,.55,.75));float f=max(dot(n,L),0.);k*=.66+.44*f;k+=vec3(.10,.09,.07)*pow(f,14.);
 float rim=pow(1.-z,2.6);k=mix(k,vec3(.86,.94,.96),rim*.75);vec4 ball=vec4(k,1.);vec4 air=vec4(glow*g,g);o=mix(air,ball,edge);}`;
  function start(cv, opt) {
    const gl = cv.getContext("webgl2", { alpha: true, antialias: false, premultipliedAlpha: true, powerPreference: "low-power" }); if (!gl) return null;
    const sh = (t, s) => { const x = gl.createShader(t); gl.shaderSource(x, s); gl.compileShader(x); return x; }, P = gl.createProgram();
    gl.attachShader(P, sh(gl.VERTEX_SHADER, VS)); gl.attachShader(P, sh(gl.FRAGMENT_SHADER, FS)); gl.linkProgram(P); if (!gl.getProgramParameter(P, gl.LINK_STATUS)) return null;
    gl.useProgram(P); gl.bindBuffer(gl.ARRAY_BUFFER, gl.createBuffer()); gl.bufferData(gl.ARRAY_BUFFER, new Float32Array([-1, -1, 3, -1, -1, 3]), gl.STATIC_DRAW); const a = gl.getAttribLocation(P, "p"); gl.enableVertexAttribArray(a); gl.vertexAttribPointer(a, 2, gl.FLOAT, false, 0, 0);
    const U = n => gl.getUniformLocation(P, n), uc = U("c"), ur = U("r"), um = U("m"), ux = U("px"), still = matchMedia("(prefers-reduced-motion:reduce)").matches;
    const S = { lat: opt.lat, lng: opt.lng, home: [opt.lat, opt.lng], vx: 0, vy: 0, drag: null, idle: 0, t0: performance.now(), ready: false, dead: false, seen: true }; let w = 0, h = 0, dpr = 1, raf = 0, last = 0;
    const im = new Image(); im.onload = () => { if (S.dead) return; gl.bindTexture(gl.TEXTURE_2D, gl.createTexture()); gl.pixelStorei(gl.UNPACK_FLIP_Y_WEBGL, false); gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGB, gl.RGB, gl.UNSIGNED_BYTE, im); gl.generateMipmap(gl.TEXTURE_2D); gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, gl.LINEAR_MIPMAP_LINEAR); gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_S, gl.REPEAT); gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE);
      const an = gl.getExtension("EXT_texture_filter_anisotropic"); if (an) gl.texParameterf(gl.TEXTURE_2D, an.TEXTURE_MAX_ANISOTROPY_EXT, 8); S.ready = true; cv.style.opacity = 1; S.t0 = performance.now(); go(); }; im.src = opt.src || "/img/globe-1.webp";
    const box = () => { const b = cv.getBoundingClientRect(); dpr = Math.min(devicePixelRatio || 1, 2); w = b.width; h = b.height; cv.width = Math.round(w * dpr); cv.height = Math.round(h * dpr); gl.viewport(0, 0, cv.width, cv.height); return S.g = opt.fit(w, h); };
    // where a place is on the screen; z tells if it is on the side we see
    function at(lat, lng) { const p = lat * rad, l = (lng - S.lng) * rad, q = S.lat * rad, x = Math.cos(p) * Math.sin(l), y0 = Math.sin(p), z0 = Math.cos(p) * Math.cos(l); return { x: S.g.x + S.g.r * x, y: S.g.y - S.g.r * (y0 * Math.cos(q) - z0 * Math.sin(q)), z: y0 * Math.sin(q) + z0 * Math.cos(q) }; }
    function draw() { const g = S.g, q = S.lat * rad, l = S.lng * rad, A = Math.cos(q), B = Math.sin(q), C = Math.cos(l), D = Math.sin(l); gl.uniform2f(uc, g.x * dpr, (h - g.y) * dpr); gl.uniform1f(ur, g.r * dpr); gl.uniform1f(ux, 1 / (g.r * dpr));
      gl.uniformMatrix3fv(um, false, [C, 0, -D, -B * D, A, -B * C, A * D, B, A * C]); gl.drawArrays(gl.TRIANGLES, 0, 3); opt.onmove && opt.onmove(at); }
    function step(n) { raf = 0; if (S.dead || !cv.isConnected) { S.dead = true; return; } if (n - last < 28) { go(); return; } const dt = Math.min(n - last, 60); last = n;
      if (!S.drag) { S.lng += S.vx * dt; S.lat += S.vy * dt; S.vx *= .93; S.vy *= .93; const f = S.fly; if (f) { S.lat += (f[0] - S.lat) * .09; S.lng += (((f[1] - S.lng + 540) % 360) - 180) * .09; if (Math.abs(f[0] - S.lat) + Math.abs(f[1] - S.lng) < .05) S.fly = null; }
        else if (!still && n > S.idle) { const k = Math.min(1, (n - S.idle) / 2500) * .035, T = (n - S.t0) / 11000, a = S.home[1] + 11 * Math.sin(T), b = S.home[0] + 3 * Math.sin(T * .7); S.lng += (((a - S.lng + 540) % 360) - 180) * k; S.lat += (b - S.lat) * k; } }
      S.lat = Math.max(-70, Math.min(70, S.lat)); draw(); if (!still || S.drag || S.fly || Math.abs(S.vx) > .0005) go(); }
    const go = () => { if (!raf && S.ready && S.seen && !document.hidden && !S.dead) raf = requestAnimationFrame(step); };
    cv.style.touchAction = "pan-y"; cv.onpointerdown = e => { S.drag = [e.clientX, e.clientY, performance.now()]; S.fly = null; S.vx = S.vy = 0; cv.setPointerCapture(e.pointerId); cv.style.cursor = "grabbing"; go(); };
    cv.onpointermove = e => { if (!S.drag) return; const k = 57.3 / S.g.r, n = performance.now(), dx = e.clientX - S.drag[0], dy = e.clientY - S.drag[1], dt = Math.max(8, n - S.drag[2]); S.lng -= dx * k; S.lat += dy * k; S.vx = -dx * k / dt; S.vy = dy * k / dt; S.drag = [e.clientX, e.clientY, n]; go(); };
    cv.onpointerup = cv.onpointercancel = () => { S.drag = null; S.idle = performance.now() + 5000; cv.style.cursor = "grab"; go(); }; cv.style.cursor = "grab";
    new ResizeObserver(() => { box(); if (S.ready) draw(); }).observe(cv); new IntersectionObserver(x => { S.seen = x[0].isIntersecting; go(); }).observe(cv); document.addEventListener("visibilitychange", go); box();
    return { at, fly: (lat, lng) => { S.fly = [lat, lng]; S.idle = performance.now() + 9000; go(); }, stop: () => { S.dead = true; }, state: S };
  }
  return { start };
})();
