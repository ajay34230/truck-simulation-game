import bpy,numpy as np,math,sys,os
from mathutils import Vector
R=int(sys.argv[1]) if len(sys.argv)>1 else 1024
bpy.ops.wm.read_factory_settings(use_empty=True); NU,NV=48,96; OFF=-.040; S0,S1=.235,.335; ANG=math.radians(65); L=.60
v=np.load('v4.npy'); G=v.reshape(NV+1,NU,3).copy(); G[...,1]+=OFF
def mk(n,V,F,uv=None,loc=None):
    m=bpy.data.meshes.new(n); m.from_pydata([tuple(map(float,p)) for p in V],[],F); m.update(); m.polygons.foreach_set('use_smooth',[True]*len(F)); o=bpy.data.objects.new(n,m); bpy.context.collection.objects.link(o)
    if uv is not None:
        l=m.uv_layers.new(name='UVMap'); 
        for p,q in zip(m.polygons,uv):
            for li,c in zip(p.loop_indices,q): l.data[li].uv=c
    return o
def tube(A,v0,v1,closeu=True,u0=0,u1=1):
    n,k,_=A.shape; V=A.reshape(-1,3); F=[];U=[]
    for j in range(n-1):
        for i in range(k):
            a,b=j*k+i,j*k+(i+1)%k; F.append((a,b,b+k,a+k)); f=lambda i,j:(u0+(u1-u0)*i/k,v0+(v1-v0)*(j[0] if isinstance(j,tuple) else j)/(n-1)); U.append((f(i,j),f(i+1,j),f(i+1,j+1),f(i,j+1)))
    return V,F,U
VS=.86
# --- high sleeve
hs=mk('hs',*tube(G,0,VS)); m=hs.modifiers.new('s','SUBSURF'); m.levels=m.render_levels=3
# --- low sleeve: smooth copy of the high one
H=G.copy()
for _ in range(3): H=(np.roll(H,1,1)+H*2+np.roll(H,-1,1))/4
for _ in range(2): H[1:-1]=(H[:-2]+2*H[1:-1]+H[2:])/4
js=np.unique(np.concatenate([np.linspace(0,36,7),np.linspace(36,56,9),np.linspace(56,NV,8)]).round().astype(int)); ks=16; il=[int(i*NU/ks) for i in range(ks)]
LG=H[js][:,il]
VL,FL,_=tube(LG,0,1); UL=[]
for a in range(len(js)-1):
    for i in range(ks): f=lambda i,a:(i/ks,VS*js[a]/NV); UL.append((f(i,a),f(i+1,a),f(i+1,a+1),f(i,a+1)))
# --- cuff: (y, half x, half z, centre z)
def ring(y,a,b,cz,n,cx=-.002): return [(cx+a*math.cos(2*math.pi*i/n),y,cz+b*math.sin(2*math.pi*i/n)) for i in range(n)]
C=[(-.030,.0255,.036,.000),(-.016,.030,.0425,.003),(.0035,.0325,.0475,.006),(.0065,.0345,.0492,.0062),(.0062,.0362,.0508,.006),(.003,.0372,.0516,.0055),(-.018,.0378,.0508,.003),(-.040,.0378,.0492,.001),(-.0455,.0365,.0478,.0005),(-.044,.0335,.044,0)]
CV=[0,.10,.24,.27,.30,.33,.60,.90,.96,1.0]
def cuff(n,rows=None):
    A=np.array([ring(*c,n) for c in C]); V=A.reshape(-1,3); F=[];U=[]; k0,k1=.875,.965
    for j in range(len(C)-1):
        for i in range(n):
            a,b=j*n+i,j*n+(i+1)%n; F.append((a,a+n,b+n,b)); f=lambda i,j:(i/n,k0+(k1-k0)*CV[j]); U.append((f(i,j),f(i,j+1),f(i+1,j+1),f(i+1,j)))
    return V,F,U
hc=mk('hc',*cuff(96)); lcV,lcF,lcU=cuff(20)
# button on the outer cuff, little finger side
def button(n,deep):
    ang=math.radians(-62); a,b=.0378,.0502; c=Vector((-.002+a*math.cos(ang),-.021,.0025+b*math.sin(ang))); nr=Vector((math.cos(ang)/a,0,math.sin(ang)/b)).normalized(); t=Vector((0,1,0)); s=nr.cross(t)
    P=[(0.0056,-.001),(.0060,.0012),(.0052,.0021),(.0042,.0021),(.0036,.0014 if deep else .0018)]; V=[];F=[];U=[]; uc=(.045,.985); us=.011
    for r,h in P:
        for i in range(n): q=2*math.pi*i/n; V.append(c+nr*h+(t*math.cos(q)+s*math.sin(q))*r)
    V.append(c+nr*P[-1][1]); g=lambda r,i:(uc[0]+us*r/.0066*math.cos(2*math.pi*i/n),uc[1]+us*r/.0066*math.sin(2*math.pi*i/n))
    RR=[.0066,.0060,.0052,.0042,.0036]
    for j in range(len(P)-1):
        for i in range(n): F.append((j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i)); U.append((g(RR[j],i),g(RR[j],i+1),g(RR[j+1],i+1),g(RR[j+1],i)))
    k=(len(P)-1)*n
    for i in range(n): F.append((k+i,k+(i+1)%n,len(V)-1)); U.append((g(RR[-1],i),g(RR[-1],i+1),uc))
    return V,F,U
hb=mk('hb',*button(32,True)); lbV,lbF,lbU=button(8,False)
# --- join low
V=list(map(tuple,VL)); F=list(FL); U=list(UL); part=[0]*len(V)
for (v2,f2,u2),p in(((lcV,lcF,lcU),1),((lbV,lbF,lbU),1)):
    o=len(V); V+=[tuple(x) for x in v2]; part+=[p]*len(v2); F+=[tuple(i+o for i in f) for f in f2]; U+=u2
low=mk('Sleeve_R',V,F,U)
import bmesh
bm=bmesh.new(); bm.from_mesh(low.data); bmesh.ops.recalc_face_normals(bm,faces=bm.faces); bm.to_mesh(low.data); bm.free()
for o in(hs,hc,hb): bm=bmesh.new(); bm.from_mesh(o.data); bmesh.ops.recalc_face_normals(bm,faces=bm.faces); bm.to_mesh(o.data); bm.free()
print('LOW',sum(len(p.vertices)-2 for p in low.data.polygons),low.dimensions[:])
# --- cloth material on the high parts
def cloth(name,su,sv,vtop,seam):
    mt=bpy.data.materials.new(name); mt.use_nodes=True; n=mt.node_tree; N=n.nodes; K=n.links; b=N['Principled BSDF']; uv=N.new('ShaderNodeTexCoord'); mp=N.new('ShaderNodeMapping'); mp.inputs['Scale'].default_value=(su,sv,1); K.new(uv.outputs['UV'],mp.inputs[0])
    def t(f,nc):
        x=N.new('ShaderNodeTexImage'); x.image=bpy.data.images.load(os.path.abspath(f'tex/terlenka_{f}.jpg'),check_existing=True); K.new(mp.outputs[0],x.inputs[0])
        if nc: x.image.colorspace_settings.name='Non-Color'
        return x
    d=t('Diffuse',0); r=t('Rough',1); nn=t('nor_gl',1); mx=N.new('ShaderNodeMix'); mx.data_type='RGBA'; mx.blend_type='MULTIPLY'; mx.inputs[0].default_value=1; mx.inputs[7].default_value=(.80,.70,.50,1); K.new(d.outputs[0],mx.inputs[6])
    sp=N.new('ShaderNodeSeparateXYZ'); K.new(uv.outputs['UV'],sp.inputs[0])
    def near(sock,c,w):  # 1 close to c
        a=N.new('ShaderNodeMath'); a.operation='SUBTRACT'; a.inputs[1].default_value=c; K.new(sock,a.inputs[0]); q=N.new('ShaderNodeMath'); q.operation='ABSOLUTE'; K.new(a.outputs[0],q.inputs[0]); m=N.new('ShaderNodeMapRange'); m.inputs[1].default_value=w; m.inputs[2].default_value=w*.35; K.new(q.outputs[0],m.inputs[0]); return m.outputs[0]
    def dash(sock,k):
        a=N.new('ShaderNodeMath'); a.operation='MULTIPLY'; a.inputs[1].default_value=k; K.new(sock,a.inputs[0]); f=N.new('ShaderNodeMath'); f.operation='FRACT'; K.new(a.outputs[0],f.inputs[0]); g=N.new('ShaderNodeMath'); g.operation='GREATER_THAN'; g.inputs[1].default_value=.3; K.new(f.outputs[0],g.inputs[0]); return g.outputs[0]
    acc=None
    for ax,c,w,k,h in seam:
        q=near(sp.outputs[ax],c,w)
        if k: ml=N.new('ShaderNodeMath'); ml.operation='MULTIPLY'; K.new(q,ml.inputs[0]); K.new(dash(sp.outputs[1-ax],k),ml.inputs[1]); q=ml.outputs[0]
        ml=N.new('ShaderNodeMath'); ml.operation='MULTIPLY'; ml.inputs[1].default_value=h; K.new(q,ml.inputs[0]); q=ml.outputs[0]
        if acc is None: acc=q
        else: ad=N.new('ShaderNodeMath'); K.new(acc,ad.inputs[0]); K.new(q,ad.inputs[1]); acc=ad.outputs[0]
    dk=N.new('ShaderNodeMix'); dk.data_type='RGBA'; dk.blend_type='MULTIPLY'; ab=N.new('ShaderNodeMath'); ab.operation='ABSOLUTE'; K.new(acc,ab.inputs[0]); s2=N.new('ShaderNodeMath'); s2.operation='MULTIPLY'; s2.inputs[1].default_value=.35; K.new(ab.outputs[0],s2.inputs[0]); K.new(s2.outputs[0],dk.inputs[0]); K.new(mx.outputs[2],dk.inputs[6]); dk.inputs[7].default_value=(.45,.42,.38,1)
    K.new(dk.outputs[2],b.inputs['Base Color']); K.new(r.outputs[0],b.inputs['Roughness']); nm=N.new('ShaderNodeNormalMap'); nm.inputs[0].default_value=.8; K.new(nn.outputs[0],nm.inputs[1]); bp=N.new('ShaderNodeBump'); bp.inputs['Distance'].default_value=.0012; bp.inputs['Strength'].default_value=1; K.new(acc,bp.inputs['Height']); K.new(nm.outputs[0],bp.inputs['Normal']); K.new(bp.outputs[0],b.inputs['Normal']); return mt
hs.data.materials.append(cloth('c1',1.3*2,.6/.266*2/VS,VS,[(0,.735,.004,0,-1),(0,.748,.0022,170,.7)]))
kv=lambda f:.875+.09*f
hc.data.materials.append(cloth('c2',1.1*2,2.4*2,1,[(1,kv(.40),.0022,60,.8),(1,kv(.88),.0022,60,.8)]))
bt=bpy.data.materials.new('b'); bt.use_nodes=True; q=bt.node_tree.nodes['Principled BSDF']; q.inputs['Base Color'].default_value=(.55,.50,.42,1); q.inputs['Roughness'].default_value=.35; hb.data.materials.append(bt)
# --- bake
S=bpy.context.scene; S.render.engine='CYCLES'; S.cycles.samples=1; S.world=bpy.data.worlds.new('w')
lm=bpy.data.materials.new('sleeve_cloth'); lm.use_nodes=True; low.data.materials.append(lm); tn=lm.node_tree.nodes.new('ShaderNodeTexImage'); lm.node_tree.nodes.active=tn
def bake(kind,name,nc,**k):
    im=bpy.data.images.new(name,R,R,float_buffer=False); im.colorspace_settings.name='Non-Color' if nc else 'sRGB'; tn.image=im
    bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in(hs,hc,hb,low)]; bpy.context.view_layer.objects.active=low
    bpy.ops.object.bake(type=kind,use_selected_to_active=True,cage_extrusion=.012,max_ray_distance=.035,margin=8,**k); a=np.array(im.pixels[:]).reshape(R,R,4)[::-1,:,:3]; return a
from PIL import Image
col=bake('DIFFUSE','c',0,pass_filter={'COLOR'}); rou=bake('ROUGHNESS','r',1); nor=bake('NORMAL','n',1); S.cycles.samples=48; ao=bake('AO','a',1)
from scipy import ndimage as ND
bad=(col.sum(2)<.02); ix=ND.distance_transform_edt(bad,return_distances=False,return_indices=True); col,rou,nor,ao=[a[ix[0],ix[1]] for a in(col,rou,nor,ao)]; print('LOW filled',bad.mean())
sv=lambda a,n:Image.fromarray((np.clip(a,0,1)*255+.5).astype('uint8')).save(n)
os.makedirs('sl',exist_ok=True); a1=np.clip(ao*1.15,0,1); sv(col*(.45+.55*a1),'sl/sleeve_khaki_basecolor.png'); sv(np.dstack([a1[...,0],np.clip(rou[...,0],.55,1),rou[...,0]*0]),'sl/sleeve_occlusionRoughnessMetallic.png'); sv(nor,'sl/sleeve_normal.png')
import pickle; pickle.dump(dict(V=[tuple(x.co) for x in low.data.vertices],F=[tuple(p.vertices) for p in low.data.polygons],U=[[tuple(low.data.uv_layers[0].data[l].uv) for l in p.loop_indices] for p in low.data.polygons],part=part),open('sl/low.pkl','wb'))
