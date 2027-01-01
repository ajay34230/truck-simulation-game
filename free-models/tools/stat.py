import sys; sys.path.insert(0,'/root/w'); from bake import *; import os,time
# name: (height in metres, triangles, picture size)
H_={'indian-house':(7.5,4500,1024),'indian-village-house':(4.2,2500,1024),'indian-kirana-grocery-shop':(3.6,4500,1024),'indian-tea-stall':(2.6,4500,1024),'highway-truck-stop':(6.5,5000,1024),'indian-bus-stand':(4.2,3000,1024),'flyover-bridge':(9,4000,1024),'indian-apartment-building':(17,4500,1024),'5-marla-house':(10.5,3000,1024),'kerala-style-house':(7.5,4000,1024),'indian-haveli-mansion':(10,5000,1024),'pakistani-village-house':(3.6,2000,1024),'desert-adobe-house':(3.6,1500,1024),'bangladeshi-village-house':(4.5,2000,1024),'kutcha-house':(4,1200,1024),'house-under-construction':(5.2,4000,1024),'roadside-dhaba-restaurant':(4,6000,1024),'roadside-farm-stand':(3,5000,1024),'petrol-pump-station':(5.6,3000,1024),'car-mechanic-workshop':(4.5,4500,1024),'industrial-metal-warehouse':(8,2000,1024),'dairy-cow-shed':(6,3000,1024),'open-hay-barn':(5.5,2500,1024),'cement-factory':(38,6000,1024),'south-indian-hindu-temple':(18,6000,1024)}
P_={k:(h,3200,1024) for k,h in {'indian-man-in-kurta':1.72,'south-indian-man-in-dhoti':1.7,'sikh-man-in-turban':1.82,'realistic-young-indian-man':1.74,'auto-rickshaw-driver':1.68,'indian-tea-seller':1.66,'indian-old-man-in-dhoti':1.66,'indian-farmer-character':1.7,'indian-sadhu-holy-man':1.85,'indian-village-woman':1.6,'indian-woman-in-salwar-kameez':1.6,'woman-in-traditional-sari':1.6,'indian-old-woman-in-sari':1.5,'realistic-young-indian-woman':1.62,'indian-security-guard':1.76,'warehouse-worker-character':1.75,'construction-worker-character':1.8}.items()}; P_['street-vendor-with-fruit-cart']=(2.1,4500,1024)
A_={'brahman-cow':(1.55,2200,512),'brown-jersey-cow':(1.35,2200,512),'dairy-cow':(1.45,2200,512),'calf':(.95,1800,512),'baby-goat-kid':(.55,1600,512),'woolly-sheep':(.8,1500,512),'donkey':(1.45,2000,512),'dromedary-camel':(2.3,2400,512),'domestic-yak':(1.6,2200,512),'asian-elephant':(2.8,2600,1024),'rhesus-macaque':(.62,1800,512),'labrador-retriever-dog':(.68,1800,512),'black-crow':(.38,700,256),'city-pigeon':(.3,600,256),'brown-hen':(.4,800,256)}
G_={'steel-highway-guardrail':(.85,600,512),'wooden-crate':(.8,2600,512),'stack-of-bricks':(1.1,2200,512),'50kg-cement-bag':(.16,844,512),'concrete-pipe-section':(1.2,500,512),'blue-plastic-drum':(.95,500,512),'blue-steel-barrel':(.88,500,512),'industrial-gas-cylinder':(1.5,900,512),'metal-milk-jug':(.6,900,512),'woven-wicker-basket':(.5,1200,512),'red-metal-jerrycan':(.47,800,512),'portable-generator':(.55,2500,512),'rooftop-water-tank':(2.0,1200,512),'stacked-tire-pile':(1.0,1200,512),'wooden-pallet':(.15,300,512),'40-foot-shipping-container':(2.6,1200,1024),'sandbag-wall-barricade':(1.0,1500,512),'concrete-road-barrier':(.85,300,512),'plastic-water-filled-barrier':(.8,700,512),'orange-traffic-cone':(.72,300,256),'blank-roadside-billboard':(9,1500,512),'modern-led-street-light':(8,500,256),'bus-stop-shelter':(2.7,1200,512),'cast-iron-hand-pump':(1.4,1200,512),'metal-water-tower':(18,3000,512),'cell-phone-tower':(35,4500,512)}
N_={'coconut-palm-tree':(11,3500,1024),'date-palm-tree':(8,3500,1024)}
GR={'nature':N_,'houses':H_,'people':P_,'animals':A_,'goods':G_}; O_='/root/w/ls/'
ROOF={'roadside-dhaba-restaurant':(-.8,.73,-.4,.45,.48,.2),'roadside-farm-stand':(-.86,.87,-.74,.915,.75,.395)}
def mend(k,P,N,U,I,T):
    '''small repairs: a plain sheet under the two torn straw roofs, the tray that floats beside the tea seller goes'''
    if k=='indian-tea-seller':
        from scipy.sparse import coo_matrix; from scipy.sparse.csgraph import connected_components as CC
        F=I.reshape(-1,3); _,w=np.unique((P*2e4).round(),axis=0,return_inverse=True); f=w.reshape(-1)[F]; m=f.max()+1; _,c=CC(coo_matrix((np.ones(len(f)*2),(np.r_[f[:,0],f[:,1]],np.r_[f[:,1],f[:,2]])),shape=(m,m)),False); q=c[f[:,0]]; return P,N,U,F[q==np.bincount(q).argmax()].reshape(-1)
    if k in ROOF:
        x0,x1,z0,y0,z1,y1=ROOF[k]; d=np.abs(P[:,1]-(y0+(y1-y0)*(P[:,2]-z0)/(z1-z0)))+9*((P[:,2]<z0+.2)|(P[:,2]>z1-.2)|(np.abs(P[:,0])>.6)); c=np.argsort(d)[:400]; b=np.asarray(T['base'].convert('L')); q=b[np.clip((U[c,1]%1*b.shape[0]).astype(int),0,b.shape[0]-1),np.clip((U[c,0]%1*b.shape[1]).astype(int),0,b.shape[1]-1)]; u=U[c[np.argsort(q)[len(q)//3]]]
        n=np.array([0,z1-z0,y0-y1]); n=n/np.linalg.norm(n); V=np.array([[x0,y0,z0],[x1,y0,z0],[x1,y1,z1],[x0,y1,z1]])-n*.012; e=np.array([[0,0],[1,0],[1,1],[0,1]])*.0015; o=len(P)
        P=np.r_[P,V,V-n*.004]; N=np.r_[N,[n]*4,[-n]*4]; U=np.r_[U,u+e,u+e]; I=np.r_[I,o+np.array([0,2,1,0,3,2]),o+4+np.array([0,1,2,0,2,3])]
    return P,N,U,I
def run(a):
    g,k=a; hh,nt,res=GR[g][k]; t=time.time(); os.makedirs(O_+g,exist_ok=True); f=O_+g+'/'+k.replace('-','_')+'.glb'
    P,N,U,I,T=load(f'dv/{k}/{k}.glb'); P,N,U,I=mend(k,P,N,U,I,T); S=source(P,N,U,I,T,2048 if res>512 else 1024); V,F=cut(P,I,nt); n=corner_normals(V,F); us,ut=atlas([(V,F,n)],res,3 if res>512 else 2); B,O,M,d=bake([(V,F,n)],us,S,res)
    
    if k=='50kg-cement-bag':
        B=np.array(B)
        for x0,x1,y0,y1 in((437,562,610,672),(238,366,733,793)):
            a,b,c,d=[int(v*res/900) for v in(x0,x1,y0,y1)]; L=B[c:d,a-3:a].astype(float).mean(1); R=B[c:d,b:b+3].astype(float).mean(1); t=np.linspace(0,1,b-a)[None,:,None]; B[c:d,a:b]=L[:,None]*(1-t)+R[:,None]*t
        B=Image.fromarray(B.astype('u1'))
    s=hh/np.ptp(P[:,1]); c=np.array([(P[:,0].min()+P[:,0].max())/2,P[:,1].min(),(P[:,2].min()+P[:,2].max())/2]); w=W(); o=head(w,dict(base=B,orm=O,nor=M,mat=T['mat']),k,res); nm=k.replace('-','_'); o['nodes']=[{'name':nm,'mesh':0}]; o['scenes']=[{'nodes':[0]}]; o['meshes']=[{'name':nm,'primitives':[out_part(w,(V-c)*s,F,n,us[0],np.zeros(3))]}]; w.save(o,f); print(g,k,len(F),(np.ptp(V,0)*s).round(2),os.path.getsize(f)//1000,'kB',round(time.time()-t,1),flush=True)
if __name__=='__main__':
    from concurrent.futures import ProcessPoolExecutor as PP
    J=[(g,k) for g in(sys.argv[1:] or GR) for k in GR[g] if not os.path.exists(O_+g+'/'+k.replace('-','_')+'.glb')]
    with PP(4) as p: list(p.map(run,J))
