# puts the closed cabin together in one file: moving parts, mirror glasses and the dashboard screen are parts of their own
import sys; sys.path.insert(0,'/root/w'); from bake import *; from glb import read,load; from tree import jpg; import json,struct,os
from scipy.sparse import coo_matrix; from scipy.sparse.csgraph import connected_components as CC
G='/mnt/project-files/truck-game/free-assets/grab3d/08-truck-parts-and-workshop/'
def comps(P,F):
    _,w=np.unique(P.round(5),axis=0,return_inverse=True); f=w.reshape(-1)[F]; m=f.max()+1; _,c=CC(coo_matrix((np.ones(len(f)*2),(np.r_[f[:,0],f[:,1]],np.r_[f[:,1],f[:,2]])),shape=(m,m)),False); return c[f[:,0]]
class S:
    def __init__(s): s.B=b'';s.v=[];s.a=[];s.m=[];s.im=[];s.mt=[];s.nd=[];s.tx=[]
    def view(s,d,t=None): s.B=s.B.ljust(-(-len(s.B)//4)*4,b'\0'); q=dict(buffer=0,byteOffset=len(s.B),byteLength=len(d)); q.update({'target':t} if t else {}); s.v.append(q); s.B+=d; return len(s.v)-1
    def acc(s,x,ty,ct,t,mm=False): x=np.ascontiguousarray(x); q=dict(bufferView=s.view(x.tobytes(),t),componentType=ct,count=len(x),type=ty); q.update(dict(min=x.min(0).tolist(),max=x.max(0).tolist()) if mm else {}); s.a.append(q); return len(s.a)-1
    def img(s,d,n): s.im.append(dict(bufferView=s.view(d),mimeType='image/png' if d[:4]==b'\x89PNG' else 'image/jpeg',name=n)); s.tx.append(dict(source=len(s.im)-1,sampler=0)); return dict(index=len(s.tx)-1)
    def mat(s,name,base=None,orm=None,nor=None,col=(1,1,1),r=.8,m=0.,**k):
        p=dict(metallicFactor=m,roughnessFactor=r,baseColorFactor=[*col,1]); q=dict(name=name,pbrMetallicRoughness=p,**k)
        if base: p['baseColorTexture']=s.img(base,name)
        if orm: p['metallicRoughnessTexture']=s.img(orm,name+'_rough'); p['roughnessFactor']=1.
        if nor: q['normalTexture']=s.img(nor,name+'_normal')
        s.mt.append(q); return len(s.mt)-1
    def mesh(s,name,P,N,U,F,mt): s.m.append(dict(name=name,primitives=[dict(material=mt,attributes=dict(POSITION=s.acc(P.astype('<f4'),'VEC3',5126,34962,True),NORMAL=s.acc(N.astype('<f4'),'VEC3',5126,34962),TEXCOORD_0=s.acc(U.astype('<f4'),'VEC2',5126,34962)),indices=s.acc(np.asarray(F).reshape(-1).astype('<u2'),'SCALAR',5123,34963))])); s.n=getattr(s,'n',0)+len(np.asarray(F).reshape(-1))//3; return len(s.m)-1
    def node(s,name,mesh,t=(0,0,0),rx=0,**k): q=dict(name=name,mesh=mesh,translation=[round(float(x),4) for x in t]); q.update(dict(rotation=[float(np.sin(np.radians(rx)/2)),0,0,float(np.cos(np.radians(rx)/2))]) if rx else {}); s.nd.append(q)
    def save(s,f,name):
        s.nd.append(dict(name=name,children=list(range(len(s.nd))))); s.B=s.B.ljust(-(-len(s.B)//4)*4,b'\0'); j=dict(asset=dict(version='2.0'),scene=0,scenes=[dict(nodes=[len(s.nd)-1])],nodes=s.nd,meshes=s.m,materials=s.mt,textures=s.tx,samplers=[dict(magFilter=9729,minFilter=9987)],images=s.im,accessors=s.a,bufferViews=s.v,buffers=[dict(byteLength=len(s.B))]); J=json.dumps(j).encode(); J=J.ljust(-(-len(J)//4)*4); open(f,'wb').write(struct.pack('<4sIIII',b'glTF',2,28+len(J)+len(s.B),len(J),0x4E4F534A)+J+struct.pack('<II',len(s.B),0x4E4942)+s.B)
def small(im,r,q=86): return jpg(im.convert('RGB').resize((r,r),Image.LANCZOS),q)
def grey(im,f): return Image.fromarray(np.clip(np.asarray(im.convert('L')).astype(float)*f,0,255).astype('u1')).convert('RGB')
def flat(V,Q): n=corner_normals(V,Q); return V[Q].reshape(-1,3),n.reshape(-1,3),np.zeros((len(Q)*3,2)),np.arange(len(Q)*3).reshape(-1,3)
def slim(P,N,U,F): X=np.c_[P,N,U].round(5); u,i=np.unique(X,axis=0,return_inverse=True); return u[:,:3],u[:,3:6],u[:,6:],i.reshape(-1)[F]
def make(side):
    s=S(); R=1 if side=='right' else -1   # the side the driver sits on
    b=open('lc/cabin_shell.glb','rb').read(); j,_,_=read('lc/cabin_shell.glb'); L=struct.unpack('<I',b[12:16])[0]; v=j['bufferViews'][j['images'][0]['bufferView']]; o=28+L+v.get('byteOffset',0); P,N,U,I,T=load('lc/cabin_shell.glb')
    s.node('cabin_shell',s.mesh('cabin_shell',P,N,U,I,s.mat('cabin_shell',b[o:o+v['byteLength']],r=.72,alphaMode='MASK',alphaCutoff=.5)))
    # dashboard: the screen sits lower, its own picture surface in front
    P,N,U,I,T=load(G+'car-dashboard.glb'); P=P+[0,0,-.107]; F=I.reshape(-1,3); c=comps(P,F); low=np.zeros(len(P),bool)
    for k in range(c.max()+1):
        q=np.unique(F[c==k]); X=P[q]
        if X[:,1].max()>.5 and np.abs(X[:,0]).max()<.17 and X[:,1].min()>.46: low[q]=1
    def down(X): return np.c_[X[:,0]*.94,(X[:,1]-.508)*.9+.462,X[:,2]]
    P[low]=down(P[low]); D=lambda X:X*[-1.36*R,1.12,1.]+[0,.35,-.47]
    def put(P,N,F): N=nz(N/[-1.36*R,1.12,1.]); return D(P),N,(F if R<0 else F[:,::-1])
    A,n,f=put(P,N,F); s.node('dashboard',s.mesh('dashboard',A,n,U,f,s.mat('dashboard',small(grey(T['base'],.42),1024),nor=small(T['nor'],512),r=.68)))
    j,acc,_=read(G+'car-dashboard.glb'); Ps,Ns,Fs,o=[],[],[],0
    for nm in(1,2):
        for p in j['meshes'][j['nodes'][nm]['mesh']]['primitives']:
            a=p['attributes']; X=acc(a['POSITION']).astype('f8')+[0,0,-.107]; Ps.append(X); Ns.append(acc(a['NORMAL']).astype('f8')); Fs.append(acc(p['indices']).reshape(-1,3).astype('i8')+o); o+=len(X)
    A,n,f=put(np.concatenate(Ps),np.concatenate(Ns),np.concatenate(Fs)); s.node('gauge_lights',s.mesh('gauge_lights',A,n,np.zeros((len(A),2)),f,s.mat('gauge_lights',col=(.05,.05,.05),r=.5,emissiveFactor=[.55,.62,.6])))
    zf=lambda y:.0125+.0-(y-.541)*(.027/.13); q=np.array([[x,y,zf(y)] for x,y in((-.143,.529),(.143,.529),(.143,.681),(-.143,.681))]); 
    q=down(q); A=D(q); A=A[np.argsort(A[:,0],kind='stable')]; lo=A[np.argsort(A[:,1])[:2]]; hi=A[np.argsort(A[:,1])[2:]]; lo=lo[np.argsort(lo[:,0])]; hi=hi[np.argsort(hi[:,0])]; A=np.array([lo[0],lo[1],hi[1],hi[0]]); n=nz(np.cross(A[1]-A[0],A[3]-A[0])); A=A+n*.0015; MU=np.array([[1,1],[0,1],[0,0],[1,0.]]); Q=np.array([[0,1,2],[0,2,3]])
    s.node('rear_screen',s.mesh('rear_screen',A,np.tile(n,(4,1)),MU,Q,s.mat('rear_screen',col=(.012,.013,.015),r=.25))); info=dict(screen=[round(float(np.linalg.norm(A[1]-A[0])),3),round(float(np.linalg.norm(A[3]-A[0])),3)])
    # pedals: plain dark metal and rubber, each turns at its top
    j,acc,_=read(G+'car-pedals.glb'); pm=s.mat('pedals',col=(.045,.045,.048),r=.6)
    for i,nm in((0,'pedal_box'),(1,'pedal_clutch'),(2,'pedal_brake'),(3,'pedal_accelerator')):
        p=j['meshes'][j['nodes'][i]['mesh']]['primitives'][0]; V,Q=cut(acc(p['attributes']['POSITION']).astype('f8'),acc(p['indices']).reshape(-1).astype('u4'),300 if i else 260); t=np.array(j['nodes'][i].get('translation',[0,0,0.]))
        s.node(nm,s.mesh(nm,*slim(*flat(V,Q)),pm),t+[.5*R,.06,-.5])
    # seats, wheel, lever
    P,N,U,I,T=load('lc/driver_seat.glb'); m=s.mesh('seat',P,N,U,I,s.mat('seat',small(T['base'],1024),small(T['orm'],512) if T['orm'] else None,small(T['nor'],512) if T['nor'] else None)); s.node('driver_seat',m,(.5*R,.12,.4)); s.node('passenger_seat',m,(-.52*R,.12,.4))
    P,N,U,I,T=load('lc/steering_wheel.glb'); s.node('steering_wheel',s.mesh('steering_wheel',P,N,U,I,s.mat('steering_wheel',small(T['base'],1024),small(T['orm'],512) if T['orm'] else None,small(T['nor'],512) if T['nor'] else None)),(.5*R,.86,-.1),-40)
    j,acc,im=read('lc/gear_lever.glb'); T=load('lc/gear_lever.glb')[4]; m=s.mat('gear_lever',small(T['base'],512),small(T['orm'],256) if T['orm'] else None,small(T['nor'],512) if T['nor'] else None)
    for nd in j['nodes']:
        if 'mesh' in nd: p=j['meshes'][nd['mesh']]['primitives'][0]; a=p['attributes']; s.node('gear_'+nd['name'].replace('gear_',''),s.mesh(nd['name'],acc(a['POSITION']).astype('f8'),acc(a['NORMAL']).astype('f8'),acc(a['TEXCOORD_0']).astype('f8'),acc(p['indices']).reshape(-1,3),m),np.array(nd.get('translation',[0,0,0.]))+[.12*R,.42,.02])
    x,y,z=.13,.2,.275; V=np.array([[a,b,c] for a in(-x,x) for b in(-y,y) for c in(-z,z)]); V[(V[:,1]>0)]*=[.9,1,.95]; Q=np.array([[0,1,3],[0,3,2],[4,6,7],[4,7,5],[0,4,5],[0,5,1],[2,3,7],[2,7,6],[0,2,6],[0,6,4],[1,5,7],[1,7,3]]); s.node('gear_box',s.mesh('gear_box',*slim(*flat(V,Q)),s.mat('gear_box',col=(.03,.03,.033),r=.8)),(.12*R,.22,.02))
    # door mirrors: taller than on a car, turned to the driver's eyes
    P,N,U,I,T=load(G+'side-mirror.glb'); F=I.reshape(-1,3); c=comps(P,F); keep=[];gl=None
    for k in range(c.max()+1):
        X=P[F[c==k]].reshape(-1,3); a,b=X.min(0),X.max(0)
        if b[0]<-.11+.0005 and b[1]-a[1]<.01: continue
        if a[2]>-.004 and b[2]<.004: gl=(a,b) if gl is None or (b-a)[0]>(gl[1]-gl[0])[0] else gl; continue
        keep.append(k)
    V,Q=cut(P,F[np.isin(c,keep)].reshape(-1),900); SC=np.array([1.12,3.1,1.25]); c0=np.array([-.113,.056,0]); mm=s.mat('mirror_case',col=(.022,.023,.025),r=.45); mg=s.mat('mirror_glass',col=(.35,.38,.42),r=.05,m=1.)
    a,b=gl; h=(b-a)/2*[1,1,0]; ce=(a+b)/2; ang=np.linspace(0,2*np.pi,33)[:-1]; se=lambda v:np.sign(v)*np.abs(v)**.45; ring=np.c_[se(np.cos(ang))*h[0],se(np.sin(ang))*h[1],np.zeros(32)]+[ce[0],ce[1],b[2]+.0005]; W=np.r_[[[ce[0],ce[1],b[2]+.0005]],ring]; WQ=np.array([[0,i+1,(i+1)%32+1] for i in range(32)])
    WU=np.c_[1-(W[:,0]-a[0])/(b-a)[0],1-(W[:,1]-a[1])/(b-a)[1]]
    for nm,sg in(('right',1),('left',-1)):
        th=np.radians(-18 if sg==R else -30); M=np.array([[np.cos(th),0,np.sin(th)],[0,1,0],[-np.sin(th),0,np.cos(th)]]); f=lambda X:((X-c0)*SC@M.T)*[sg,1,1]; at=(sg*1.045,1.2,-.66)
        A=f(V); q=Q if sg>0 else Q[:,::-1]; s.node('mirror_'+nm,s.mesh('mirror_'+nm,*slim(*flat(A,q)),mm),at); A=f(W); q=WQ if sg>0 else WQ[:,::-1]; n=M@[0,0,1]*[sg,1,1]; uu=WU if sg>0 else np.c_[1-WU[:,0],WU[:,1]]
        s.node('mirror_glass_'+nm,s.mesh('mirror_glass_'+nm,A,np.tile(n,(len(A),1)),uu,q,mg),at); info['glass_'+nm]=(np.array(at)+A[0]).round(3).tolist(); info['glass_size']=((b-a)*SC)[:2].round(3).tolist()
    f=f'lc/truck_cabin_{side}_drive.glb'; s.save(f,'truck_cabin'); print(f,s.n,'tris',os.path.getsize(f)//1000,'kB',info,[n['name'] for n in s.nd])
for q in('right','left'): make(q)
