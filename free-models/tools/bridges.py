# five bridges for the phone: free models cut down, set to road width, made to repeat end to end (length along Z, road top at y = 0)
import sys; sys.path.insert(0,'/root/w'); from bake import *; from glb import load; from tree import glb,jpg; from gl import loadg; import os,time,json,struct
from scipy.sparse import coo_matrix; from scipy.sparse.csgraph import connected_components as CC
G='/mnt/project-files/truck-game/free-assets/grab3d/09-road-and-street/'; SF='/mnt/project-files/truck-game/free-assets/surfaces/'; OUT='/root/w/lbr/'; os.makedirs(OUT,exist_ok=True)
def comp(P,F):
    _,w=np.unique(P.round(4),axis=0,return_inverse=True); f=w.reshape(-1)[F]; m=f.max()+1; _,c=CC(coo_matrix((np.ones(len(f)*2),(np.r_[f[:,0],f[:,1]],np.r_[f[:,1],f[:,2]])),shape=(m,m)),False); return c[f[:,0]]
def pic(n,r=1024): im=Image.open(SF+n).convert('RGB').resize((r,r),Image.LANCZOS); return jpg(im)
def flat(V,Q,m):
    '''each side gets the tiling picture straight from its own direction, m metres to a tile'''
    n=corner_normals(V,Q).reshape(-1,3); X=V[Q].reshape(-1,3); fn=np.repeat(nz(np.cross(V[Q[:,1]]-V[Q[:,0]],V[Q[:,2]]-V[Q[:,0]])),3,0); a=np.abs(fn).argmax(1); U=np.where((a==0)[:,None],X[:,[2,1]],np.where((a==1)[:,None],X[:,[0,2]],X[:,[0,1]]))/m*[1,-1]; q,i=np.unique(np.c_[X,n,U].round(4),axis=0,return_inverse=True); return q[:,:3],q[:,3:6],q[:,6:],i.reshape(-1,3)
def box(x0,x1,y0,y1,z0,z1,ends=True):
    V=np.array([[x,y,z] for x in(x0,x1) for y in(y0,y1) for z in(z0,z1)],float); Q=np.array([[0,1,3],[0,3,2],[4,6,7],[4,7,5],[0,4,5],[0,5,1],[2,3,7],[2,7,6]]+([[0,2,6],[0,6,4],[1,5,7],[1,7,3]] if ends else [])); return V,Q
def join(L): V=[];Q=[];o=0; [ (V.append(v),Q.append(q+sum(len(x) for x in V[:-1]))) for v,q in L]; return np.concatenate(V),np.concatenate(Q)
def save(f,pr,im,mt,wrap=10497):
    glb(f,pr,im,mt,os.path.basename(f)[:-4]); b=open(f,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+n]); j['samplers'][0].update(wrapS=wrap,wrapT=wrap); J=json.dumps(j).encode(); J=J.ljust(-(-len(J)//4)*4); R=b[20+n:]; open(f,'wb').write(struct.pack('<4sIIII',b'glTF',2,20+len(J)+len(R),len(J),0x4E4F534A)+J+R)
    print(os.path.basename(f),sum(len(np.asarray(p[5]).reshape(-1))//3 for p in pr),'tris',os.path.getsize(f)//1000,'kB',np.concatenate([p[2] for p in pr]).min(0).round(2),np.concatenate([p[2] for p in pr]).max(0).round(2),flush=True)
def M(nm,i,r=.9,m=0.,**k): return dict(name=nm,pbrMetallicRoughness=dict(baseColorTexture=dict(index=i),metallicFactor=m,roughnessFactor=r),**k)
def soft(n,k=.4):
    '''the same photo with calmer grain, for big smooth shapes'''
    a=np.asarray(Image.open(SF+n).convert('RGB').resize((1024,1024),Image.LANCZOS)).astype(float); m=a.mean((0,1)); return jpg(Image.fromarray(np.clip(m*.92+(a-m)*k,0,255).astype('u1')))
CON='concrete_pavement_02/concrete_pavement_02_diff_1k.jpg'
def tex(d): 
    q=[f for f in sorted(os.listdir(SF+d)) if ('diff' in f or 'Color' in f or 'albedo' in f) and f.endswith(('jpg','png'))]; return d+'/'+q[0]
def road(x,z0,z1,y=.0): return np.array([[-x,y,z0],[x,y,z0],[x,y,z1],[-x,y,z1.__float__()]]),np.array([[0,1,0]]*4,float),np.array([[-x,z0],[x,z0],[x,z1],[-x,z1]])/4.,np.array([[0,2,1],[0,3,2]])
def baked(P,N,U,I,T,nt,res,name):
    S=source(P,N,U,I,T,2048); V,F=cut(P,I,nt); n=corner_normals(V,F); us,_=atlas([(V,F,n)],res,3); B,O,Nm,d=bake([(V,F,n)],us,S,res); return V,F,n,us[0],B
def tri(V,F,n,u): q,i=np.unique(np.c_[V[F].reshape(-1,3),n.reshape(-1,3),np.asarray(u).reshape(-1,2)].round(5),axis=0,return_inverse=True); return q[:,:3],q[:,3:6],q[:,6:],i.reshape(-1,3)
def river():
    P,N,U,I,T=load('dv/elevated-metro-station/elevated-metro-station.glb'); F=I.reshape(-1,3); X=P[F]; m=((X[...,0]<-.655)&(X[...,2]>.67)&(X[...,1]<-.015)).all(1); F=F[m]; c=comp(P,F); F=F[c==np.bincount(c).argmax()]; V,Q=cut(P,F.reshape(-1),160)
    V=(V-[-.79,-.03,.80])*[31,13,11]; V[:,1]=V[:,1]-1.55; q=V[:,1]>-3.6; L=[(V,Q)]
    L+=[box(-5.2,5.2,-.45,-.02,-10,10,False)]+[box(x-.35,x+.35,-1.55,-.45,-10,10,False) for x in(-3.6,-1.2,1.2,3.6)]
    B,_,BU,BI,_=load(G+'jersey-barrier.glb'); BV,BQ=cut(B,BI,60); 
    for s in(-1,1):
        for i in range(6): L.append((BV[:,[2,1,0]]*[1*s,1.05,20/6/3.02]+[s*4.85,-.02,-10+20/6*(i+.5)],BQ if s<0 else BQ[:,::-1]))
    V,Q=join(L); save(OUT+'river_bridge_20m.glb',[('concrete',0,*flat(V,Q,4)),('road',1,*road(4.55,-10.,10.))],[('concrete',pic(CON)),('road',pic(tex('asphalt_01')))],[M('concrete',0),M('road',1)])
def steel():
    P,N,U,I,T=load(G+'railway-bridge.glb'); F=I.reshape(-1,3); c=comp(P,F); ok=np.zeros(len(F),bool); base=np.zeros(len(F),bool)
    for k in range(c.max()+1):
        X=P[F[c==k]].reshape(-1,3); a,b=X.min(0),X.max(0)
        if b[1]<2.9 and not(a[1]>2.35 and (b-a)[2]>10): base[c==k]=1; continue   # stone ends, set apart
        if a[1]>2.75 and b[1]<3.45 and not((b-a)[0]>4 and (b-a)[2]<.6 and b[1]<3.05): continue    # rails, sleepers, planks
        ok[c==k]=1
    T=dict(T); g=np.asarray(T['base'].convert('L')).astype(float); T['base']=Image.fromarray(np.clip(g[...,None]*np.array([1.0,1.0,.98])*.8+12,0,255).astype('u1'))
    V,F2,n,u,B=baked(P,N,U,F[ok].reshape(-1),T,7000,1024,'steel'); S=np.array([1.62,1.,1.5]); V=V*S-[0,3.12,0]; n=nz(n/S)
    D=box(-3.95,3.95,-.4,-.02,-12,12,True); a,b=V.min(0),V.max(0)
    save(OUT+'steel_bridge_24m.glb',[('steel',0,*tri(V,F2,n,u)),('deck',1,*flat(*D,4)),('road',2,*road(3.75,-12.,12.))],[('steel',jpg(B if isinstance(B,Image.Image) else Image.fromarray(B))),('deck',pic(CON,512)),('road',pic(tex('asphalt_01')))],[M('steel',0,.6,.25),M('deck',1),M('road',2)])
def cable():
    P,N,U,I,T=load('dv/red-suspension-bridge/red-suspension-bridge.glb'); P=P[:,[2,1,0]]*[-1,1,1]; N=N[:,[2,1,0]]*[-1,1,1]; T=dict(T); c=np.asarray(T['base'].convert('RGB')).astype(float); red=np.clip((c[...,0]-c[...,1:].max(-1))/60,0,1)[...,None]; y=c.max(-1,keepdims=True); T['base']=Image.fromarray(np.clip(c*(1-red)+red*y*np.array([.86,.88,.9]),0,255).astype('u1'))
    V,F,n,u,B=baked(P,N,U,I,T,7000,1024,'cable'); w=np.abs(V[np.abs(V[:,2])<.2][:,0]).max(); S=np.array([5.6/w,95.,95.]); d=V[(np.abs(V[:,2])<.15)&(np.abs(V[:,0])<.04)]; y=np.percentile(d[:,1],99); print('deck y',y,'half',w); V=(V-[0,y,0])*S; n=nz(n/S); L=V[:,2].max(); V[:,1]-=.42
    a=np.abs(V[:,0]); V[:,0]=np.sign(V[:,0])*np.where(a<2.5,a*1.56,a+1.4)   # room for two trucks between the towers
    # weathered concrete straight from the photo surface: the model's own colours looked like plastic
    save(OUT+'cable_bridge_180m.glb',[('bridge',0,*flat(V,F,5)),('road',1,*road(3.95,-L,L,0.))],[('bridge',soft(CON)),('road',pic(tex('asphalt_01')))],[M('bridge',0),M('road',1)])
def timber():
    L,Mt=loadg('dv/modular_wooden_pier/modular_wooden_pier.gltf'); pr=[];im=[];mt=[]
    for i,m in enumerate(Mt): im.append((m['name'],jpg(m['base'].convert('RGB')))); mt.append(M(m['name'],i))
    from glb import simp
    for l in L:
        if l[0].endswith(('02','03')):
            pl='planks' in Mt[l[1]]['name']; P,N,U,J=simp(l[2].astype('f8'),l[3].astype('f8'),l[4],l[5].reshape(-1).astype('u4'),2600 if pl else 1500,err=.02); S=np.array([1.75,1.45,1.2]); pr.append((l[0],l[1],(P-[0,2.66,-6.0])*S,nz(N/S),U,J.reshape(-1,3)))
    save(OUT+'timber_bridge_7m.glb',pr,im,mt)
def rope():
    P,N,U,I,T=load('dv/rope-bridge/rope-bridge.glb'); V,F,n,u,B=baked(P,N,U,I,T,4500,1024,'rope'); V=(V-[0,V[:,1].min(),0])*9.; save(OUT+'rope_footbridge_17m.glb',[('rope_bridge',0,*tri(V,F,n,u))],[('rope',jpg(B if isinstance(B,Image.Image) else Image.fromarray(B)))],[M('rope',0)])
if __name__=='__main__':
    for q in sys.argv[1:]: globals()[q]()
