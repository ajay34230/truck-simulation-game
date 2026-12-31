import sys; sys.path.insert(0,'/root/w'); from wheels import *; import os,json,time
TURN=np.array([-1,1,-1.])
# name: (length, width, height in metres, triangles, picture size, two wheels in line)
V_={'semi-box-trailer':(12.2,2.55,3.95,4200,1024),'military-cargo-truck':(6.9,2.5,3.1,6000,1024),
'cargo-lorry':(7.8,2.5,3.1,6000,1024),'red-cargo-truck':(7.4,2.5,3.2,6000,1024),'pakistani-decorated-truck':(7.8,2.6,3.9,7000,1024),'water-tanker-truck':(7.8,2.5,3.1,6000,1024),'refrigerated-truck':(7.0,2.4,3.3,5000,1024),'white-box-truck':(7.2,2.4,3.3,5000,1024),'mini-cargo-truck':(4.2,1.65,1.95,4500,1024),'concrete-mixer-truck':(8.4,2.5,3.7,6500,1024),'logging-truck':(11.5,2.55,3.8,6500,1024),'beverage-delivery-truck':(7.2,2.4,3.2,5500,1024),'container-truck':(13.0,2.55,3.95,6500,1024),'army-cargo-truck':(6.9,2.45,3.0,6500,1024),'tanker-semi-trailer':(11.0,2.5,3.5,4500,1024),'refrigerated-semi-trailer':(12.2,2.55,3.95,4200,1024),'car-hauler-trailer':(5.2,2.2,1.9,3500,1024),'farm-tipping-trailer':(5.6,2.4,2.9,4000,1024),'tractor-with-trolley':(7.2,2.0,2.3,6000,1024),'hay-wagon-trailer':(5.2,2.1,2.7,3500,1024),
'classic-indian-sedan-car':(4.3,1.68,1.58,4000,1024),'blue-hatchback-car':(3.8,1.7,1.5,4000,1024),'1990s-family-sedan':(4.4,1.7,1.42,4000,1024),'compact-suv':(4.2,1.8,1.62,4000,1024),'brown-suv':(4.6,1.88,1.98,4500,1024),'retro-microvan':(3.5,1.48,1.8,3500,1024),'single-cab-pickup-truck':(4.7,1.75,1.7,4000,1024),'farm-pickup-truck':(4.9,1.95,1.95,4500,1024),'indian-tourist-bus':(11.0,2.55,3.6,5000,1024),'luxury-sleeper-bus':(12.0,2.55,3.8,5000,1024),'passenger-minibus':(7.0,2.2,2.8,4500,1024),'city-transit-bus':(11.0,2.5,3.2,5000,1024),'cargo-auto-rickshaw':(3.2,1.45,1.85,4000,1024),'electric-rickshaw':(2.8,1.05,1.8,4500,1024),'red-commuter-motorcycle':(2.0,.75,1.12,3500,512,1),'delivery-motorcycle-with-box':(2.05,.78,1.3,3500,512,1),'modern-commuter-scooter':(1.85,.7,1.15,3000,512,1),'classic-roadster-bicycle':(1.85,.6,1.08,3000,512,1),'red-farm-tractor':(3.6,1.9,2.6,5000,1024),'bullock-cart-with-oxen':(5.4,1.75,1.75,5500,1024),'box-ambulance-truck':(6.2,2.2,2.7,5500,1024)}
def paint(B,us,pt,k,res):
    '''marks the texels that carry the main body colour: a grey picture for changing the paint in the game'''
    tri,_=raster(us[0],res); m=tri>=0; c=np.asarray(B)[m]/255.; y=c.mean(1); ok=(y>.16)
    q=(c[ok]*12).astype(int); u,n=np.unique(q,axis=0,return_counts=True); s=n*(1+2.0*np.ptp(u,1)/12); b=c[ok][(q==u[s.argmax()]).all(1)].mean(0)
    h=lambda v:v/(v.sum(-1,keepdims=True)+1e-3); d=np.linalg.norm(h(c)-h(b),axis=1)*2.2+np.maximum(0,np.abs(y-b.mean())-.12)*.9; a=np.clip((.34-d)/.12,0,1); M=np.zeros((res,res),'u1'); M[m]=(a*255); M=fill(M[...,None],tri)[...,0]
    Image.fromarray(M).resize((512,512),Image.LANCZOS).save(OUT+k.replace('-','_')+'_paint.png'); print('  paint',k,b.round(2),'share',round(float((a>.5).mean()),2))
OUT='/root/w/lv/'; os.makedirs(OUT,exist_ok=True)
FIX=json.load(open('/root/w/wfix.json')) if os.path.exists('/root/w/wfix.json') else {}
def run(k):
    t0=time.time(); L,Wd,H,nt,res,*two=V_[k]; P,N,U,I,T=load(f'dv/{k}/{k}.glb'); e=np.ptp(P,0); g=P[:,1].min(); S=np.array([Wd/e[0],H/e[1],L/e[2]])
    fd=[q for q in find(P,I,two=bool(two))[0] if q[3]>=.86]
    if k in FIX: ws=[(z,g+r,r) for z,r in FIX[k]]
    else: r=float(np.median([q[2] for q in fd])) if fd else 0; ws=[(float(q[0]),g+r,r) for q in fd]
    F=I.reshape(-1,3); X=P[F]; lab=np.zeros(len(F),int); xo=np.abs(P[:,0]).max(); names=['body']; info=[]
    ws.sort(reverse=True)
    for i,(z,y,r) in enumerate(ws):
        d=np.hypot(X[...,2]-z,X[...,1]-y).max(1); near=d<=r*1.09
        for sd in ((0,) if two else (1,-1)):
            if sd==0: ok=near&(np.abs(X[...,0]).max(1)<(.16 if 'cycle' in k or 'scooter' in k else .2)*1.0)
            else: ok=near&((X[...,0]*sd).min(1)>.42*xo)
            nm='wheel_front' if two and i==0 else 'axle_%d'%(i+1) if i or 'trailer' in k or 'wagon' in k else 'wheel_front_left' if sd>0 else 'wheel_front_right'
            if ok.sum()<20: continue
            if nm not in names: names.append(nm)
            lab[ok]=names.index(nm); info.append((nm,z,y,r))
    sw=S[1]; parts=[]; src=source(P,N,U,I,T); org=[]; share=np.array([(lab==i).sum() for i in range(len(names))]); 
    for i,nm in enumerate(names):
        J=F[lab==i].reshape(-1); q=np.unique(J); nw=(nt if i==0 else (700 if two else 520 if nm.startswith('axle') else 280)); V,Q=cut(P,J,min(nw,len(J)//3)); parts.append((V,Q,None))
        c=np.zeros(3) if i==0 else np.array([0 if (two or nm.startswith('axle')) else np.sign(P[J,0].mean())*(np.abs(P[J,0]).min()+np.abs(P[J,0]).max())/2,*[(y,z) for a,z,y,r in info if a==nm][0]]); org.append(c)
    # scale: body per axis, wheels round (same factor all ways)
    pt=[]; pu=[]
    for (V,Q,_),c,nm in zip(parts,org,names):
        A=V*S if nm=='body' else (V-c)*np.array([sw,sw,sw]); pt.append((A,Q,corner_normals(A,Q))); pu.append((V,Q,corner_normals(V,Q)))
    us,ut=atlas(pt,res); B,O,M,d=bake(pu,us,src,res); w=W(); o=head(w,dict(base=B,orm=O,nor=M,mat=T['mat']),k,res)
    zz=(P[:,2].min()+P[:,2].max())/2*S[2]; base=np.array([0,g*S[1],zz]); nodes=[{'name':k.replace('-','_'),'children':[]}]; ms=[]
    for (A,Q,n),u,c,nm in zip(pt,us,org,names):
        if nm=='body': A=(A-base)*TURN; tr=None
        else: A=A*TURN; tr=(c*S-base)*TURN; tr[1]=(c[1]-g)*sw
        ms.append({'name':nm,'primitives':[out_part(w,A,Q,n*TURN,u,np.zeros(3))]}); nd={'name':nm,'mesh':len(ms)-1}
        if tr is not None: nd['translation']=[round(float(x),4) for x in tr]
        nodes.append(nd); nodes[0]['children'].append(len(nodes)-1)
    o['nodes']=nodes; o['scenes']=[{'nodes':[0]}]; o['meshes']=ms; f=OUT+k.replace('-','_')+'.glb'; w.save(o,f)
    print(k,sum(len(q[1]) for q in pt),'tris',os.path.getsize(f)//1000,'kB stretch',(S/S.min()).round(2),[(a,round(z,2),round(r,3)) for a,z,y,r in info if a[-5:]!='right'],round(time.time()-t0,1),'s',flush=True)
if __name__=='__main__':
    from concurrent.futures import ProcessPoolExecutor as PP
    with PP(4) as p: list(p.map(run,sys.argv[1:] or list(V_)))
