"""SkipNight's reward badges as enamel pins: raised metal lines, enamel in between.
pip install bpy, then: python3 medals.py 760 140 [names]   writes tools/badges/out/<name>.png (about 90 seconds each)
After that: python3 webp.py                                turns them into img/badge/*.webp. Pictures are kept for a week on phones."""
import os,sys,math,time
os.chdir(os.path.dirname(os.path.abspath(__file__))); os.makedirs("out",exist_ok=True)
import bpy
from math import cos,sin,pi,radians as rad
SIZE=int(sys.argv[1]); SPP=int(sys.argv[2]); ONLY=sys.argv[3].split(",") if len(sys.argv)>3 else None
def hx(h): h=h.lstrip("#"); return tuple(((int(h[i:i+2],16)/255)**2.2) for i in(0,2,4))+(1,)
P=lambda a,r,cx=0,cy=0:(cx+r*cos(rad(a)),cy+r*sin(rad(a)))
def bez(a,b,c,d,n=24): return [tuple((1-t)**3*a[k]+3*(1-t)**2*t*b[k]+3*(1-t)*t*t*c[k]+t**3*d[k] for k in(0,1)) for t in [i/n for i in range(n+1)]]
def circ(r,cx=0,cy=0,n=96,a0=0,a1=360): return [P(a0+(a1-a0)*i/n,r,cx,cy) for i in range(n if a1-a0==360 else n+1)]
def shrink(p,k):  # a little smaller around its own middle, so the enamel stays below the lines
    x=sum(a for a,_ in p)/len(p); y=sum(b for _,b in p)/len(p); return [(x+(a-x)*k,y+(b-y)*k) for a,b in p]
bpy.ops.wm.read_factory_settings(use_empty=True)
S=bpy.context.scene; S.render.engine="CYCLES"; S.cycles.device="CPU"; S.cycles.samples=SPP; S.cycles.use_denoising=True; S.cycles.max_bounces=8; S.cycles.caustics_reflective=S.cycles.caustics_refractive=False
S.render.resolution_x=S.render.resolution_y=SIZE; S.render.film_transparent=True; S.render.image_settings.file_format="PNG"; S.render.image_settings.color_mode="RGBA"; S.view_settings.view_transform="Khronos PBR Neutral"; S.view_settings.exposure=.12
def metal(name,col,rough=.24):
    m=bpy.data.materials.new(name); m.use_nodes=True; n=m.node_tree.nodes; l=m.node_tree.links; b=n["Principled BSDF"]; b.inputs["Base Color"].default_value=col; b.inputs["Metallic"].default_value=1; b.inputs["Roughness"].default_value=rough
    t=n.new("ShaderNodeTexNoise"); t.inputs["Scale"].default_value=90; t.inputs["Detail"].default_value=3; u=n.new("ShaderNodeBump"); u.inputs["Strength"].default_value=.10; u.inputs["Distance"].default_value=.01; l.new(t.outputs["Fac"],u.inputs["Height"]); l.new(u.outputs["Normal"],b.inputs["Normal"]); return m
SILVER=metal("silver",(.86,.86,.88,1)); GOLD=metal("gold",(1,.66,.27,1),.22); STEEL=metal("steel",(.5,.5,.53,1),.34)
EM={}
def enamel(top,bot,flake=.35):
    k=(top,bot,flake)
    if k in EM: return EM[k]
    m=bpy.data.materials.new("e"+top+bot); m.use_nodes=True; n=m.node_tree.nodes; l=m.node_tree.links; b=n["Principled BSDF"]
    g=n.new("ShaderNodeNewGeometry"); s=n.new("ShaderNodeSeparateXYZ"); r=n.new("ShaderNodeMapRange"); r.inputs["From Min"].default_value=-.9; r.inputs["From Max"].default_value=.9; c=n.new("ShaderNodeMix"); c.data_type="RGBA"; c.inputs[6].default_value=hx(bot); c.inputs[7].default_value=hx(top)
    l.new(g.outputs["Position"],s.inputs[0]); l.new(s.outputs["Y"],r.inputs["Value"]); l.new(r.outputs["Result"],c.inputs["Factor"]); l.new(c.outputs[2],b.inputs["Base Color"])
    b.inputs["Metallic"].default_value=flake; b.inputs["Roughness"].default_value=.36; b.inputs["Coat Weight"].default_value=1; b.inputs["Coat Roughness"].default_value=.06; EM[k]=m; return m
ROOT=bpy.data.objects.new("root",None); S.collection.objects.link(ROOT)
def add(cv,name,mat,z=0,sz=1):
    o=bpy.data.objects.new(name,cv); cv.materials.append(mat); o.location.z=z; o.scale.z=sz; o.parent=ROOT; S.collection.objects.link(o); return o
def fill(polys,mat,z,ext=.02,bev=.006):  # one flat shape, holes are extra outlines
    c=bpy.data.curves.new("f","CURVE"); c.dimensions="2D"; c.fill_mode="BOTH"; c.extrude=ext; c.bevel_depth=bev; c.bevel_resolution=3
    for p in polys:
        s=c.splines.new("POLY"); s.points.add(len(p)-1); s.use_cyclic_u=True
        for i,(x,y) in enumerate(p): s.points[i].co=(x,y,0,1)
    return add(c,"fill",mat,z)
def wire(p,w,mat,z=.05,closed=False,flat=.8):
    c=bpy.data.curves.new("w","CURVE"); c.dimensions="3D"; c.bevel_depth=w; c.bevel_resolution=6; c.use_fill_caps=True; s=c.splines.new("POLY"); s.points.add(len(p)-1); s.use_cyclic_u=closed
    for i,q in enumerate(p): s.points[i].co=(q[0],q[1],q[2] if len(q)>2 else 0,1)
    add(c,"wire",mat,z,flat)
    n=len(p); rng=range(n) if closed else range(1,n-1)  # round every sharp corner and every loose end
    for i in rng:
        a,b,d=p[i-1],p[i],p[(i+1)%n]; u=(b[0]-a[0],b[1]-a[1]); v=(d[0]-b[0],d[1]-b[1]); lu=math.hypot(*u) or 1; lv=math.hypot(*v) or 1
        if (u[0]*v[0]+u[1]*v[1])/lu/lv<.94: ball(b[0],b[1],w,mat,z,flat)
    if not closed: ball(*p[0][:2],w,mat,z,flat); ball(*p[-1][:2],w,mat,z,flat)
def ball(x,y,r,mat,z=.05,flat=1):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=32,ring_count=20,radius=r,location=(x,y,z)); o=bpy.context.object; o.scale.z=flat; bpy.ops.object.shade_smooth(); o.data.materials.append(mat); o.parent=ROOT; return o
def plate(p,mat,w=.055): fill([p],mat,-.07,.07,.02); wire(p,w,mat,.035,True,.95)   # the metal back and the thick rim
def cell(p,top,bot,z=.02,k=1): fill([shrink(p,k)],enamel(top,bot),z,.012,.004)

def join():
    o=[P(a*360/336,.955+.035*cos(rad(14*a*360/336))) for a in range(336)]; plate(o,SILVER,.045); N=14
    for i in range(N): a=i*360/N; q=[P(a+t*360/N/10,.845) for t in range(11)]+[P(a+(10-t)*360/N/10,.6) for t in range(11)]; cell(q,*(("#ffa04d","#f4622c") if i%2 else ("#e8432f","#b8203a")))
    cell(circ(.6),"#c4263f","#5e0c33",.024)
    for i in range(N): wire([P(i*360/N,.6),P(i*360/N,.86)],.013,SILVER)
    wire(circ(.855),.018,SILVER,.045,True); wire(circ(.6),.034,SILVER,.055,True)
    k=1/33; f=lambda x,y:(x*k+.015,-(y-1)*k); w=.056
    wire([f(-10,-13),f(10,-13)],w,SILVER,.09); wire([f(-10,-5),f(10,-5)],w,SILVER,.09); wire([f(-10,-13)]+bez(f(-3,-13),f(8,-13),f(8,3),f(-3,3))+[f(-10,3),f(4,15)],w,SILVER,.09)
def pearl():
    B=(0,-.66); L=lambda a:1.50-.24*((a-90)/80)**2; edge=lambda a,k=1:P(a,L(a)*(.93+.07*abs(cos(pi*(a-90)/23)))*k,*B); A0,A1=90-80.5,90+80.5; M=140
    fan=[edge(A0+(A1-A0)*i/M) for i in range(M+1)]; hinge=[(-.40,-.60),(-.30,-.86),(.30,-.86),(.40,-.60)]; plate(fan+hinge,SILVER,.05)
    for i in range(7):
        a=90+(i-3)*23; q=[edge(a-11.5+t*2.3,.955) for t in range(11)]+[P(a+11.5-t*2.3,.30,*B) for t in range(11)]; cell(q,*(("#fff1ea","#f3a7b1") if i%2 else ("#ffdcd6","#e88c9e")))
    cell([(-.36,-.62),(-.28,-.82),(.28,-.82),(.36,-.62)],"#f0a3ae","#c8657d",.022)
    for i in range(8): a=90+(i-3.5)*23; wire([P(a,.28,*B),edge(a,.97)],.021,SILVER,.05)
    wire([(-.40,-.60),(.40,-.60)],.02,SILVER,.05)
    m=bpy.data.materials.new("pearl"); m.use_nodes=True; b=m.node_tree.nodes["Principled BSDF"]; b.inputs["Base Color"].default_value=(.93,.88,.86,1); b.inputs["Roughness"].default_value=.22; b.inputs["Coat Weight"].default_value=1; b.inputs["Coat Roughness"].default_value=.04; b.inputs["Sheen Weight"].default_value=.3; b.inputs["Thin Film Thickness"].default_value=420; b.inputs["Thin Film IOR"].default_value=1.45
    fill([circ(.33,0,-.40)],SILVER,.05,.03,.012); wire(circ(.31,0,-.40),.032,SILVER,.10,True); ball(0,-.40,.27,m,.13,.8)
def shade(cols,x,y): # which tone a facet gets: light comes from the top left
    v=(-x*.6+y*.8); return cols[0] if v>.45 else cols[1] if v>.08 else cols[2] if v>-.35 else cols[3]
def sapphire():
    plate(circ(.90,n=160),SILVER,.06); C=[("#7fabff","#3f78ff"),("#2f66ff","#143fd6"),("#1238c0","#081f84"),("#0b2688","#050f48")]; T=[P(22.5+45*k,.39) for k in range(8)]; R=[P(45*k,.60) for k in range(8)]; G=lambda a:P(a,.845)
    cell(T,"#4f86ff","#0f34b4",.03)
    for k in range(8):
        a=45*k; v=T[k]; u=T[k-1]; r=R[k]; s=R[(k+1)%8]
        for p,c in (([u,r,v],(cos(rad(a)),sin(rad(a)))),([v,r,G(a+22.5),s],(cos(rad(a+22.5)),sin(rad(a+22.5)))),([r]+[G(a+22.5*t/6) for t in range(7)],(cos(rad(a+30)),sin(rad(a+30)))),([r]+[G(a-22.5*t/6) for t in range(7)],(cos(rad(a-30)),sin(rad(a-30))))):
            cell(p,*shade(C,*c))
    for k in range(8):
        a=45*k; r=R[k]; w=.017; wire([T[k-1],T[k]],w,SILVER); wire([T[k-1],r],w,SILVER); wire([r,T[k]],w,SILVER); wire([r,G(a)],w*.8,SILVER); wire([r,G(a+22.5)],w,SILVER); wire([r,G(a-22.5)],w,SILVER); ball(*P(a+22.5,.945),.062,SILVER,.07,.9)
    wire(circ(.85,n=128),.02,SILVER,.05,True)
def octa(w,h,c): return [(-w+c,h),(w-c,h),(w,h-c),(w,-h+c),(w-c,-h),(-w+c,-h),(-w,-h+c),(-w,h-c)]
def emerald():
    O=[octa(.73,.93,.29),octa(.655,.855,.262),octa(.505,.705,.20),octa(.345,.545,.137)]; plate(O[0],SILVER,.058); C=[("#7df0b8","#2fcf88"),("#1fb873","#0c8a53"),("#0b7a49","#045030"),("#075a38","#022e1c")]
    for a,b in ((O[1],O[2]),(O[2],O[3])):
        for i in range(8):
            j=(i+1)%8; p=[a[i],a[j],b[j],b[i]]; x=sum(q[0] for q in p)/4; y=sum(q[1] for q in p)/4; m=math.hypot(x,y); cell(p,*shade(C,x/m,y/m))
    cell(O[3],"#38d592","#04693f",.03)
    for o,w in ((O[1],.02),(O[2],.018),(O[3],.022)): wire(o,w,SILVER,.05,True)
    for i in range(8): wire([O[1][i],O[3][i]],.014,SILVER,.045)
def star(x,y,r,mat,z=.08,k=.30): fill([[P(90+45*i,r if i%2==0 else r*k,x,y) for i in range(8)]],mat,z,.03,.014)
def diamond():
    T=[(-.47,.60),(0,.60),(.47,.60)]; G=[(-.93,.20),(-.37,.20),(.37,.20),(.93,.20)]; C=(0,-.88); plate([T[0],T[2],G[3],C,G[0]],GOLD,.055)
    for p,c in (([G[0],T[0],G[1]],("#5a6070","#2c303a")),([T[0],T[1],G[1]],("#8d95a8","#565d6e")),([T[1],G[2],G[1]],("#3a3f4b","#1c1f26")),([T[1],T[2],G[2]],("#5d6475","#343a46")),([T[2],G[3],G[2]],("#2b2f38","#14161b")),([G[0],G[1],C],("#4a5060","#0c0d11")),([G[1],G[2],C],("#23262e","#050608")),([G[2],G[3],C],("#15171c","#020203"))): cell(p,*c)
    for a,b in ((T[0],G[1]),(T[1],G[1]),(T[1],G[2]),(T[2],G[2]),(G[0],G[3]),(G[1],C),(G[2],C)): wire([a,b],.02,GOLD)
    star(.74,.70,.25,GOLD); star(-.80,.66,.13,GOLD); star(.93,.42,.09,GOLD)
def invite():
    def house(x,y,w,h,r,c,z,d):
        b=[(x-w,y),(x+w,y),(x+w,y+h),(x,y+h+r),(x-w,y+h)]; fill([b],SILVER,z-.05,.06,.016); wire(b,.04,SILVER,z+.03,True,.95); fill([b],enamel(*c),z+.018,.012,.004); e=.10; wire([(x-w-e,y+h-e*r/w),(x,y+h+r),(x+w+e,y+h-e*r/w)],.058,SILVER,z+.07)
        q=[P(a,.13,x+d*.0,y+.24) for a in range(0,181,12)]+[(x-.13,y),(x+.13,y)]; fill([q],enamel("#ffe08a","#f2a93b"),z+.03,.012,.004); wire(q[:16]+[q[16-1],(x-.13,y)],.016,SILVER,z+.05); wire([(x+.13,y+.24),(x+.13,y)],.016,SILVER,z+.05); fill([circ(.085,x,y+h+.05,48)],enamel("#ffe08a","#f2a93b"),z+.03,.012,.004); wire(circ(.09,x,y+h+.05,48),.016,SILVER,z+.05,True)
    house(.40,-.60,.44,.66,.42,("#6fdccf","#0f6f68"),-.10,1); house(-.36,-.72,.48,.62,.46,("#ffa765","#dd4a2b"),.08,-1)
def champ():
    b=[(-.72,-.62),(.72,-.62),(.74,-.30),(.90,.42),(.42,.06),(0,.70),(-.42,.06),(-.90,.42),(-.74,-.30)]; plate(b,GOLD,.055); cell([(-.72,-.29),(.72,-.29),(.85,.34),(.41,-.02),(0,.60),(-.41,-.02),(-.85,.34)],"#ffd968","#d9780f"); cell([(-.71,-.60),(.71,-.60),(.725,-.31),(-.725,-.31)],"#c4263f","#7d1240",.022)
    wire([(-.735,-.30),(.735,-.30)],.03,GOLD,.055); wire([(-.42,.02),(-.24,-.30)],.016,GOLD); wire([(.42,.02),(.24,-.30)],.016,GOLD); wire([(0,.62),(-.24,-.30)],.016,GOLD); wire([(0,.62),(.24,-.30)],.016,GOLD)
    for x,y,r in ((-.90,.47,.095),(0,.76,.115),(.90,.47,.095)): ball(x,y,r,GOLD,.05,.9)
    for x,c in ((-.42,("#8fb4ff","#1f4fe6")),(0,("#ffffff","#c9d2e4")),(.42,("#8ff5c4","#139a60"))): fill([circ(.10,x,-.455,48)],GOLD,.04,.02,.01); ball(x,-.455,.08,enamel(*c),.07,.6); wire(circ(.095,x,-.455,48),.02,GOLD,.06,True)
def own():
    def link(cx,cy,c,tilt):
        h,r=.30,.265; p=[(cx+(h if -90<a<=90 else -h)+r*cos(rad(a)),cy+r*sin(rad(a))) for a in range(-90,270,5)]; ro=radians=rad(38); q=[]
        for x,y in p: X=x*cos(ro)-y*sin(ro); Y=x*sin(ro)+y*cos(ro); d=(-(x-cx)*0+(y-cy)); q.append((X,Y,tilt*(x-cx)))
        wire(q,.125,SILVER,.02,True,1); wire([(a,b,z+.052) for a,b,z in q],.088,enamel(*c),.02,True,1)
    link(-.29,0,("#7fe3d8","#0f7a74"),.32); link(.29,0,("#ff9d74","#d8412c"),.32)
A=dict(join=join,pearl=pearl,sapphire=sapphire,emerald=emerald,diamond=diamond,invite=invite,champ=champ,own=own)
# light: a big soft window from the top left, a thin strip on the right, a warm glow from below
def area(loc,rot,sx,sy,e,col=(1,1,1)):
    l=bpy.data.lights.new("a","AREA"); l.shape="RECTANGLE"; l.size=sx; l.size_y=sy; l.energy=e; l.color=col; o=bpy.data.objects.new("a",l); o.location=loc; o.rotation_euler=[rad(v) for v in rot]; S.collection.objects.link(o)
area((-2.6,3.0,3.6),(-38,-34,0),2.4,2.4,230); area((3.2,.6,2.2),(0,58,0),.5,3.2,80,(.86,.92,1)); area((0,-3.4,2.0),(60,0,0),3.2,.5,42,(1,.86,.74)); area((0,.4,6.5),(0,0,0),1.2,1.2,38)
W=bpy.data.worlds.new("w"); S.world=W; W.use_nodes=True; nt=W.node_tree; bg=nt.nodes["Background"]; tc=nt.nodes.new("ShaderNodeTexCoord"); sp=nt.nodes.new("ShaderNodeSeparateXYZ"); rp=nt.nodes.new("ShaderNodeValToRGB"); mr=nt.nodes.new("ShaderNodeMapRange"); mr.inputs["From Min"].default_value=-1; nt.links.new(tc.outputs["Generated"],sp.inputs[0]); nt.links.new(sp.outputs["Y"],mr.inputs["Value"]); nt.links.new(mr.outputs["Result"],rp.inputs["Fac"]); nt.links.new(rp.outputs["Color"],bg.inputs["Color"])
rp.color_ramp.elements[0].color=(.015,.015,.018,1); rp.color_ramp.elements[1].color=(.62,.64,.70,1); e=rp.color_ramp.elements.new(.55); e.color=(.07,.07,.08,1); bg.inputs["Strength"].default_value=.9
cam=bpy.data.cameras.new("c"); cam.lens=85; co=bpy.data.objects.new("c",cam); co.location=(0,0,5.4); S.collection.objects.link(co); S.camera=co
for name,fn in A.items():
    if ONLY and name not in ONLY: continue
    for o in list(ROOT.children): bpy.data.objects.remove(o,do_unlink=True)
    ROOT.scale=(1,1,1); ROOT.location=(0,0,0)
    ROOT.rotation_euler=(0,0,0); fn(); bpy.context.view_layer.update()
    from mathutils import Vector
    V=[(o.matrix_world@Vector(c)) for o in ROOT.children for c in o.bound_box]; x0,x1,y0,y1=min(v.x for v in V),max(v.x for v in V),min(v.y for v in V),max(v.y for v in V); k=2.04/max(x1-x0,y1-y0); ROOT.scale=(k,k,k); ROOT.rotation_euler=(rad(-7),rad(9),0); ROOT.location=(-(x0+x1)/2*k,-(y0+y1)/2*k,0); t=time.time(); S.render.filepath=os.path.abspath(f"out/{name}.png"); bpy.ops.render.render(write_still=True); print("DONE",name,round(time.time()-t,1),flush=True)
