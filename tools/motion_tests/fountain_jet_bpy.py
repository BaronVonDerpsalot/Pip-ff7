import bpy, math, sys, numpy as np, random
OUT = sys.argv[sys.argv.index('--')+1]
NF = 48
RES = 640
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
sc.render.engine = 'CYCLES'
sc.cycles.device = 'CPU'
sc.cycles.samples = 16
sc.cycles.use_denoising = False
sc.render.resolution_x = sc.render.resolution_y = RES
sc.render.film_transparent = True
sc.render.image_settings.file_format = 'PNG'
sc.render.image_settings.color_mode = 'RGBA'
sc.render.use_freestyle = True
sc.view_layers[0].use_freestyle = True
ls = sc.view_layers[0].freestyle_settings.linesets.new('o')
ls.select_silhouette = True; ls.select_border = True; ls.select_crease = False
ls.linestyle.color = (0.05, 0.28, 0.42)
ls.linestyle.thickness = 3.0
# camera
cam = bpy.data.objects.new('cam', bpy.data.cameras.new('cam')); sc.collection.objects.link(cam)
cam.location = (0, -7.5, 7.0)
cam.rotation_euler = (math.radians(47), 0, 0)
cam.data.lens = 42
sc.camera = cam
# light
sun = bpy.data.objects.new('sun', bpy.data.lights.new('sun', 'SUN')); sc.collection.objects.link(sun)
sun.rotation_euler = (math.radians(50), math.radians(10), math.radians(-35))
sun.data.energy = 3.0
# material
def mat():
    m = bpy.data.materials.new('w'); m.use_nodes = True
    nt = m.node_tree; nt.nodes.clear()
    out = nt.nodes.new('ShaderNodeOutputMaterial')
    toon = nt.nodes.new('ShaderNodeBsdfToon'); toon.inputs['Color'].default_value = (0.42, 0.80, 0.96, 1)
    toon.inputs['Size'].default_value = 0.55; toon.inputs['Smooth'].default_value = 0.05
    em = nt.nodes.new('ShaderNodeEmission'); em.inputs['Color'].default_value = (0.55, 0.88, 1.0, 1); em.inputs['Strength'].default_value = 0.35
    add = nt.nodes.new('ShaderNodeAddShader')
    tr = nt.nodes.new('ShaderNodeBsdfTransparent')
    mix = nt.nodes.new('ShaderNodeMixShader'); mix.inputs['Fac'].default_value = 0.12
    nt.links.new(toon.outputs[0], add.inputs[0]); nt.links.new(em.outputs[0], add.inputs[1])
    nt.links.new(add.outputs[0], mix.inputs[1]); nt.links.new(tr.outputs[0], mix.inputs[2])
    nt.links.new(mix.outputs[0], out.inputs[0])
    return m
M = mat()
def wmat():
    m = bpy.data.materials.new('wisp'); m.use_nodes = True
    nt = m.node_tree; nt.nodes.clear()
    out = nt.nodes.new('ShaderNodeOutputMaterial')
    em = nt.nodes.new('ShaderNodeEmission'); em.inputs['Color'].default_value = (0.96, 0.995, 1.0, 1); em.inputs['Strength'].default_value = 1.4
    tr = nt.nodes.new('ShaderNodeBsdfTransparent')
    mix = nt.nodes.new('ShaderNodeMixShader'); mix.inputs['Fac'].default_value = 0.1
    nt.links.new(em.outputs[0], mix.inputs[1]); nt.links.new(tr.outputs[0], mix.inputs[2]); nt.links.new(mix.outputs[0], out.inputs[0])
    return m
WM = wmat()
obj = None; wobj = None
def tube(path, radii, sides=7):
    n = len(path); verts=[]; faces=[]
    for i in range(n):
        p = path[i]; t = (path[min(i+1,n-1)] - path[max(i-1,0)]); t = t/np.linalg.norm(t)
        a = np.cross(t, [0,0,1.0]); 
        if np.linalg.norm(a) < 1e-3: a = np.array([1.0,0,0])
        a /= np.linalg.norm(a); b = np.cross(t, a)
        for k in range(sides):
            th = 2*math.pi*k/sides
            verts.append(p + radii[i]*(math.cos(th)*a + math.sin(th)*b))
    for i in range(n-1):
        for k in range(sides):
            k2=(k+1)%sides
            faces.append((i*sides+k, i*sides+k2, (i+1)*sides+k2, (i+1)*sides+k))
    return verts, faces
def sphere(c, r, off, verts, faces, seg=8, ring=6):
    base=len(verts)
    for j in range(ring+1):
        ph = math.pi*j/ring
        for k in range(seg):
            th = 2*math.pi*k/seg
            verts.append(c + r*np.array([math.sin(ph)*math.cos(th), math.sin(ph)*math.sin(th), math.cos(ph)]))
    for j in range(ring):
        for k in range(seg):
            k2=(k+1)%seg
            faces.append((base+j*seg+k, base+j*seg+k2, base+(j+1)*seg+k2, base+(j+1)*seg+k))
rng = random.Random(7)
ARCS = []
for i in range(14):
    ph = 2*math.pi*i/14 + rng.uniform(-0.1,0.1)
    ARCS.append(dict(ph=ph, vz=rng.uniform(2.0,2.8), vh=rng.uniform(0.7,1.0), lp=rng.uniform(0,1)))
G = 9.0
FL = -0.9
def sm(seed,T,amp):
    r=random.Random(seed)
    return amp*(0.6*math.sin(2*math.pi*(T+r.random()))+0.4*math.sin(2*math.pi*(2*T+r.random())))
def build(frame):
    T = frame/NF
    jr = random.Random(1000+frame)
    verts=[]; faces=[]; wv=[]; wf=[]
    # central column
    N=26
    H=3.7+0.12*math.sin(2*math.pi*(T*2))
    jx=sm(901,T,0.07); jy=sm(902,T,0.07)
    path=[]; rad=[]
    for i in range(N):
        s=i/(N-1)
        z=H*s
        wob=0.05*math.sin(2*math.pi*(2.0*s - T*2))
        path.append(np.array([wob*math.cos(2*math.pi*T)+jx*s, wob*math.sin(2*math.pi*T)+jy*s, z]))
        rad.append(0.16*(1-0.5*s)*(1+0.14*math.sin(2*math.pi*(3*s - T*3))))
    v,f=tube(np.array(path),rad); f=[tuple(x+len(verts) for x in ff) for ff in f]; verts+=v; faces+=f
    Pc=np.array(path)
    for q in range(2):
        u0=((q/2)+T*2)%1*0.8
        idx=[int((u0+0.2*k/5)*(N-1)) for k in range(6)]
        seg=np.array([Pc[i] for i in idx]); rr=[0.0,0.1,0.14,0.13,0.09,0.0]
        v,f=tube(seg,rr,5); f=[tuple(x+len(wv) for x in ff) for ff in f]; wv+=v; wf+=f
    # crown of drops at top
    for j in range(5):
        u=(j/5+T*2)%1
        ang=2*math.pi*j/5+T*2*math.pi
        r=0.5*u; z=H+0.25*u*(1-u)*4-0.9*u*u
        sphere(np.array([r*math.cos(ang), r*math.sin(ang), z]), 0.07*(1-0.4*u), 0, verts, faces)
    # arcs
    ZT=H*0.9
    for ai,a0 in enumerate(ARCS):
        a=dict(a0); a['vz']*=1+sm(ai*7+1,T,0.08); a['vh']*=1+sm(ai*7+2,T,0.1); a['ph']+=sm(ai*7+3,T,0.06)
        tf=(a['vz']+math.sqrt(a['vz']**2+2*G*(ZT-FL)))/G
        N=28; path=[]; rad=[]
        for i in range(N):
            s=i/(N-1); t=s*tf
            r=0.12+a['vh']*t*1.9; z=ZT+a['vz']*t-0.5*G*t*t
            path.append(np.array([r*math.cos(a['ph']), r*math.sin(a['ph']), max(z,FL)]))
            rad.append(0.095*(1-0.5*s)*(1+0.32*math.sin(2*math.pi*(4*s - T*2+a['lp']))))
        v,f=tube(np.array(path),rad,6); f=[tuple(x+len(verts) for x in ff) for ff in f]; verts+=v; faces+=f
        P=np.array(path)
        for q in range(2):
            u0=((q/2)+T*2+a['lp'])%1
            idx=[min(N-1,max(0,int((u0+0.16*k/5)*(N-1)))) for k in range(6)]
            if idx[-1]>=N-1 and u0>0.9: continue
            seg=np.array([P[i] for i in idx])
            if len(set(idx))<3: continue
            rr=[0.0,0.12,0.15,0.14,0.10,0.0]
            v,f=tube(seg+np.array([0,0,0.0]),[x*0.85 for x in rr],5); f=[tuple(x+len(wv) for x in ff) for ff in f]; wv+=v; wf+=f
        for j in range(3):
            u=(j/3+T*2*0.5+a['lp'])%1
            t=u*tf
            r=0.12+a['vh']*t*1.9; z=ZT+a['vz']*t-0.5*G*t*t
            sphere(np.array([r*math.cos(a['ph']+0.1), r*math.sin(a['ph']+0.1), max(z,FL)]), 0.06, 0, verts, faces)
    me = bpy.data.meshes.new('m'); me.from_pydata([tuple(x) for x in verts], [], faces); me.update()
    for p in me.polygons: p.use_smooth=True
    wm = bpy.data.meshes.new('wm'); wm.from_pydata([tuple(x) for x in wv], [], wf); wm.update()
    return me, wm
for fr in range(NF):
    me, wm = build(fr)
    if obj: bpy.data.objects.remove(obj); bpy.data.objects.remove(wobj)
    obj = bpy.data.objects.new('jet', me); sc.collection.objects.link(obj); obj.data.materials.append(M)
    wobj = bpy.data.objects.new('wisp', wm); sc.collection.objects.link(wobj); wobj.data.materials.append(WM)
    sc.render.filepath = f'{OUT}/jet_{fr:02d}.png'
    bpy.ops.render.render(write_still=True)
print('done')
