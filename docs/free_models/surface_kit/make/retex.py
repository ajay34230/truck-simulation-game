import json,struct,sys,io,re,numpy as np
from PIL import Image
from numba import njit
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
from pal import load,acc,img
from layers import L,ID
lin=lambda c:(np.asarray(c,float)/255.)**2.2
def hsv(c):
    c=np.asarray(c,float)/255; mx=c.max(-1); mn=c.min(-1); d=mx-mn+1e-9; r,g,b=c[...,0],c[...,1],c[...,2]
    h=np.where(mx==r,((g-b)/d)%6,np.where(mx==g,(b-r)/d+2,(r-g)/d+4))*60; return h,np.where(mx>0,(mx-mn)/(mx+1e-9),0),mx
FAM=['charcoal','glass','metal','white','cream','grey','coral','peach','wood','darkwood','butter','green','teal','sky','lilac','pink','mudc','leafc']
FI={f:i for i,f in enumerate(FAM)}
def family(c,ro,me):
    h,s,v=hsv(c); o=np.full(h.shape,FI['grey'])
    def S(m,f): o[m]=FI[f]
    S((s<.05)&(v>.9),'white'); S((s>=.05)&(s<.14)&(v>.88)&(h>15)&(h<60),'cream')
    k=s>=.14
    S(k&((h<14)|(h>=345)),'coral'); S(k&(h>=14)&(h<36),'peach'); S(k&(h>=36)&(h<62),'butter'); S(k&(h>=62)&(h<165),'green'); S(k&(h>=165)&(h<192),'teal'); S(k&(h>=192)&(h<235),'sky'); S(k&(h>=235)&(h<295),'lilac'); S(k&(h>=295)&(h<345),'pink')
    S(k&(h>=14)&(h<36)&(s>.42)&(v<.87),'wood'); S(k&(h>=8)&(h<36)&(v<.5),'darkwood'); S(k&(h>=18)&(h<40)&(s>=.14)&(s<.36)&(v<.9),'mudc')
    S((v<.38)&(s<.3),'charcoal'); S((ro<90)&(me<40)&(h>190)&(h<240)&(s>.2),'glass'); S(me>60,'metal'); return o
KEY=[(r'pot|clay|terracotta|copper|jar','clay'),(r'hay|straw|thatch|twine|wicker','straw'),(r'water|pond|puddle|liquid|pool','water'),(r'flower|blossom','flower'),(r'goods|apple|cabbage|fruit|pumpkin|melon','goods'),(r'dark$|dark_|inside|interior|opening|slot|hole|mullion','dark'),(r'fern|fir$|lawn|hedge|moss|net_green|leaf','leafc'),(r'soil|ballast|path$|mud','soil'),(r'paving|curb|walkway|tiles|step|slab|pit_floor|foot','grey'),(r'brick','brick'),(r'mortar|plaster','cream'),(r'fabric|banner|tent|sack|net_|flag|towel|sail|load_bag','cloth_own'),(r'leather|seat','leather'),(r'roof','roofc'),(r'boards|beams|shutter|posts|board|barn_red','wood_own'),(r'gauge|dial|mirror|button','paint_own'),(r'tire|tyre','rubber'),(r'glass|window|win_glass|glint|screen|solar','glass'),(r'tire|tyre|rubber|gasket','rubber'),(r'chrome|steel|rim|hubcap|hub_|hub$|brass|gold|metal|iron|spoke|fitting|bolt|hook','metal'),(r'wood|plank|crate|log|bench|deck|batten|door','wood'),(r'leaves|leaf|plant|grass|bush','leafc'),(r'stone|concrete|plinth|gravel','grey'),(r'mat$|mat_|cushion|cloth|curtain|awning|rope','cloth_own'),(r'asphalt','asphalt')]
# default look per family: vehicles, buildings, things
DEF=dict(clay=('plaster',(166,100,68)),straw=('thatch',(188,156,92)),water=('glass',(70,98,100)),dark=('plastic',(28,28,30)),soil=('mud',(122,94,68)),brick=('brick',(146,92,70)),leather=('leather',(92,62,42)),roofc=('slate',(96,96,98)),charcoal=('paint',(38,39,41)),glass=('glass',(26,34,38)),metal=('steel',(150,154,158)),white=('paint',(214,212,204)),cream=('plaster',(196,184,160)),grey=('concrete',(140,136,126)),coral=('paint',(140,38,28)),peach=('paint',(184,96,40)),wood=('wood',(128,96,66)),darkwood=('wood',(80,58,42)),butter=('paint',(200,146,34)),green=('paint',(58,96,66)),teal=('paint',(38,98,104)),sky=('paint',(40,84,128)),lilac=('paint',(84,84,112)),pink=('paint',(150,84,84)),mudc=('mud',(164,124,90)),leafc=('leaf',(74,92,40)),rubber=('rubber',(34,34,35)),cloth=('cloth',(150,130,104)),asphalt=('asphalt',(62,62,62)))
@njit(cache=True)
def raster(T,V,S,out,msk):
    for k in range(T.shape[0]):
        x0,y0,x1,y1,x2,y2=T[k,0,0]*S-.5,T[k,0,1]*S-.5,T[k,1,0]*S-.5,T[k,1,1]*S-.5,T[k,2,0]*S-.5,T[k,2,1]*S-.5
        d=(x1-x0)*(y2-y0)-(x2-x0)*(y1-y0)
        if abs(d)<1e-9: continue
        for y in range(max(0,int(min(y0,y1,y2))-1),min(S-1,int(max(y0,y1,y2))+2)+1):
            for x in range(max(0,int(min(x0,x1,x2))-1),min(S-1,int(max(x0,x1,x2))+2)+1):
                a=((x1-x)*(y2-y)-(x2-x)*(y1-y))/d; b=((x2-x)*(y0-y)-(x0-x)*(y2-y))/d; c=1-a-b
                m=min(a,b,c)
                e=2 if m>=-1e-4 else (1 if m>-.35 else 0)
                if e>msk[y,x]: out[y,x]=V[k]; msk[y,x]=e
def comp_axis(P,I):
    q=np.unique(np.round(P,4),axis=0,return_inverse=True)[1].ravel(); J=q[I]; n=q.max()+1
    g=coo_matrix((np.ones(len(J)*2),(np.r_[J[:,0],J[:,1]],np.r_[J[:,1],J[:,2]])),(n,n)); lab=connected_components(g,False)[1][J[:,0]]
    m=lab.max()+1; lo=np.full((m,3),1e9); hi=-lo
    for k in range(3): np.minimum.at(lo,lab,P[I[:,k]]); np.maximum.at(hi,lab,P[I[:,k]])
    return lab,lo,hi
BC=np.array([(a,b,10-a-b) for a in range(1,9) for b in range(1,10-a)],float)/10
def vote(TF,UI,n):
    # the family that covers most of the triangle, not only its middle
    h=np.zeros((len(UI),len(FAM)+1),np.int16)
    for w in BC:
        x=np.clip((np.tensordot(w,UI,(0,1))*n).astype(int),0,n-1); np.add.at(h,(np.arange(len(UI)),TF[x[:,1],x[:,0]]),1)
    return h.argmax(1)
def toy_plants(P,I,fn,ar,green,brown,flat,T0):
    """ball bushes, lollipop trees and their trunks: returns the triangles to leave out and where real plants belong"""
    lab,lo,hi=comp_axis(P,I); m=len(lo); A=np.bincount(lab,ar,m)+1e-12; G=np.bincount(lab,ar*green,m)/A; B=np.bincount(lab,ar*brown,m)/A
    sk=np.bincount(lab,ar*(np.abs(fn).max(1)<.96),m)/A; d=hi-lo; n=np.bincount(lab,minlength=m); C=np.stack([np.bincount(lab,ar*fn[:,k]**2,m)/A for k in range(3)],1)
    big=d.max(1); ball=(G>.55)&(big>.12)&(d.min(1)>.38*big)&(n>=16)&(sk>.45)&(C.min(1)>.13)
    if flat=='leaf': ball|=(G>.55)&(big>.12)&(n>=8)
    out=ball.copy(); pl=[]; bi=np.flatnonzero(ball); br=np.flatnonzero((B>.6)&(d[:,1]>.25)&(d[:,1]>1.3*np.maximum(d[:,0],d[:,2])))
    return lab,lo,hi,out,bi,br
SH=1024
def scan(j,b,name,spec,cand,trunk,gone):
    rec=[]
    for nd in j['nodes']:
        if 'mesh' not in nd: continue
        tr=np.array(nd.get('translation',[0,0,0]),float)
        for p in j['meshes'][nd['mesh']]['primitives']:
            M=j['materials'][p['material']]; q=M.get('pbrMetallicRoughness',{}); A=p['attributes']; mn=M['name'].split('.')[0].replace(name+'_','')
            P=acc(j,b,A['POSITION']).astype(float); I=acc(j,b,p['indices']).reshape(-1,3).astype(int); e=np.cross(P[I[:,1]]-P[I[:,0]],P[I[:,2]]-P[I[:,0]]); ar=np.linalg.norm(e,axis=1)/2; fn=e/(2*ar[:,None]+1e-20); fl=None
            if 'baseColorTexture' in q:
                n=512; C=np.asarray(img(j,b,q['baseColorTexture']['index']).resize((n,n),4)); R=np.asarray(img(j,b,q['metallicRoughnessTexture']['index']).resize((n,n),4)) if 'metallicRoughnessTexture' in q else np.full(C.shape,(0,150,0))
                f=vote(family(C,R[...,1].astype(int),R[...,2].astype(int)),acc(j,b,A['TEXCOORD_0']).astype(float)[I]%1.0000001,n); 
            else:
                f=np.full(len(I),family((np.array(q.get('baseColorFactor',[1,1,1])[:3])**(1/2.2)*255)[None],np.array([150]),np.array([0]))[0]); 
                if re.search('bush|canopy|leaves|foliage|shrub|tree_|crown',mn) and not re.search('trunk|wood',mn): fl='leaf'; f[:]=FI['green']
                if re.search('trunk',mn): f[:]=FI['wood']
            g=np.isin(f,[FI[k] for k in ['green','teal','leafc']+spec.get('plantfam',[])]); w=np.isin(f,[FI['wood'],FI['darkwood'],FI['peach']])
            lab,lo,hi,out,bi,br=toy_plants(P,I,fn,ar,g,w,fl,None); rec.append((p,lab,lo+tr,hi+tr,bi,br))
    B=[(r[2][i],r[3][i]) for r in rec for i in r[4]]
    for p,lab,lo,hi,bi,br in rec:
        o=np.zeros(len(lo),bool); o[bi]=True
        for i in br:
            c=(lo[i]+hi[i])/2
            for l,h in B:
                r=max(h[0]-l[0],h[2]-l[2])/2; k=(l+h)/2
                if np.hypot(c[0]-k[0],c[2]-k[2])<.5*r and lo[i][1]<l[1]-.1 and l[1]-.25*(h[1]-l[1])<=hi[i][1]<=h[1]+.05 and max(hi[i][0]-lo[i][0],hi[i][2]-lo[i][2])<r: o[i]=True; trunk.append((lo[i],hi[i])); break
        if o.any(): gone[id(p)]=o[lab]
    # merge touching balls into one plant
    used=[False]*len(B)
    for a in range(len(B)):
        if used[a]: continue
        l,h=B[a][0].copy(),B[a][1].copy(); used[a]=True; ch=True
        while ch:
            ch=False
            for c in range(len(B)):
                if not used[c] and (B[c][0]<=h).all() and (B[c][1]>=l).all(): l=np.minimum(l,B[c][0]); h=np.maximum(h,B[c][1]); used[c]=True; ch=True
        t=[x for x in trunk if np.hypot(*(((x[0]+x[1])/2-(l+h)/2)[[0,2]]))<.6*max(h[0]-l[0],h[2]-l[2]) and x[0][1]<l[1]]
        base=min([x[0][1] for x in t]+[l[1]]); cand.append(dict(kind='tree' if t else 'bush',at=[round(float(v),2) for v in ((l[0]+h[0])/2,base,(l[2]+h[2])/2)],height=round(float(h[1]-base),2),width=round(float(max(h[0]-l[0],h[2]-l[2])),2)))
def run(name,spec,src=None,dst=None):
    src=src or f'glb/{name}.glb'; j,b=load(src); rng=np.random.default_rng(abs(hash(name))%9999)
    rules=dict(DEF); rules.update({k:v for k,v in spec.items() if k in DEF or k in FAM}); W=spec.get('wear',.5)
    shade=np.full((SH,SH,3),255*(1/4)**(1/2.2)); shade=shade.astype(np.float32); smsk=np.zeros((SH,SH),np.uint8); atlas=[]
    # one shade picture per textured body, stacked if there are several
    bodies=[]
    for ni,nd in enumerate(j['nodes']):
        if 'mesh' in nd:
            for p in j['meshes'][nd['mesh']]['primitives']:
                q=j['materials'][p['material']]['pbrMetallicRoughness']
                if 'baseColorTexture' in q and q['baseColorTexture']['index'] not in bodies: bodies.append(q['baseColorTexture']['index'])
    g=1 if len(bodies)<=1 else int(np.ceil(np.sqrt(len(bodies)+1))); cell=SH//g   # last cell kept white for flat parts
    nc=[]; 
    out_nodes=[]; stats={}; cand=[]; trunk=[]; gone={}
    if spec.get('plants'): scan(j,b,name,spec,cand,trunk,gone)
    for nd in j['nodes']:
        if 'mesh' not in nd: continue
        opaque=[];blend=[]
        for p in j['meshes'][nd['mesh']]['primitives']:
            M=j['materials'][p['material']]; q=M.get('pbrMetallicRoughness',{}); A=p['attributes']; mn=M['name'].split('.')[0].replace(name+'_','')
            P=acc(j,b,A['POSITION']).astype(float); N=acc(j,b,A['NORMAL']).astype(float); I=(acc(j,b,p['indices']).reshape(-1,3) if 'indices' in p else np.arange(len(P)).reshape(-1,3)).astype(int)
            e=np.cross(P[I[:,1]]-P[I[:,0]],P[I[:,2]]-P[I[:,0]]); ar=np.linalg.norm(e,axis=1)/2; keep=ar>1e-10
            if cand and re.search('flower|blossom|petal|berr',mn) and 'baseColorTexture' not in q: continue
            if id(p) in gone: keep&=~gone[id(p)]
            if not keep.any(): continue
            I=I[keep]; e=e[keep]; ar=ar[keep]; fn=e/(2*ar[:,None])
            t=len(I); 
            if 'baseColorTexture' in q:
                bi=bodies.index(q['baseColorTexture']['index']); C=np.asarray(img(j,b,bodies[bi]).resize((cell,cell),4)); 
                R=np.asarray(img(j,b,q['metallicRoughnessTexture']['index']).resize((cell,cell),4)) if 'metallicRoughnessTexture' in q else np.full(C.shape,(0,150,0))
                U=acc(j,b,A['TEXCOORD_0']).astype(float)%1.0000001; x=np.clip((U[I].mean(1)*cell).astype(int),0,cell-1)
                TF=family(C,R[...,1].astype(int),R[...,2].astype(int)); fam=vote(TF,U[I],cell)
                if mn.startswith(('tire','tyre')): 
                    fam=np.where(fam==FI['charcoal'],100,fam); fam=np.where(fam==FI['metal'],100,fam)
                names=np.array([ 'rubber' if f==100 else FAM[f] for f in fam])
            else:
                f=q.get('baseColorFactor',[1,1,1,1]); c=(np.array(f[:3])**(1/2.2)*255); fm=None
                for rx,k in KEY:
                    if re.search(rx,mn): fm=k; break
                base=FAM[int(family(c[None],np.array([q.get('roughnessFactor',1)*255]),np.array([q.get('metallicFactor',1)*255]))[0])]
                if fm in('wood','grey') and re.search('door|crate',mn) and base in('green','teal','sky','coral','white','butter'): fm=base
                if re.search('glow|lamp|light|beacon|lens|led',mn): fm='lamp'
                if fm=='metal' and re.search('white|cream|coral|sky|mint|sage|butter|peach|charcoal',mn): fm=base
                names=np.full(t,fm or base,object); U=None; C=None
            # spec override by material name, then geometry rules
            lay=np.zeros(t,int); tint=np.zeros((t,3))
            slope=np.abs(fn[:,1]); 
            for u in np.unique(names.astype(str)):
                s=names==u
                if u=='lamp': lay[s]=ID['glass']; tint[s]=np.clip(c*.35+np.array([215,212,200])*.65,0,255) if c.min()>30 and c[1]>120 else c*.8; continue
                if u in('flower','goods') or u.endswith('_own'):
                    cc=np.clip(c,0,255); gm=cc.mean(); k={'flower':(.75,.62),'goods':(.8,.66),'cloth_own':(.6,.68),'wood_own':(.55,.55),'paint_own':(.85,.8)}[u]
                    tint[s]=np.clip((gm+(cc-gm)*k[0])*k[1]+6,0,255); lay[s]=ID[{'flower':'leaf','goods':'plastic','cloth_own':'cloth','wood_own':'planks','paint_own':'paint'}[u]]; continue
                r=rules[u]; lay[s]=ID[r[0]]; tint[s]=r[1]
                for key,cond in (('_roof',(slope>.25)&(slope<.985)&(fn[:,1]>0)),('_wall',slope<.25),('_top',fn[:,1]>.985),('_under',fn[:,1]<-.5)):
                    if u+key in spec: z=s&cond&((ar>spec.get('roofmin',0)) if key=='_roof' else True); lay[z]=ID[spec[u+key][0]]; tint[z]=spec[u+key][1]
            for rx,r in spec.get('names',{}).items():
                if re.search(rx,mn): lay[:]=ID[r[0]]; tint[:]=r[1]
            for fnc in spec.get('fix',[]): fnc(dict(P=P,I=I,fn=fn,ar=ar,lay=lay,tint=tint,names=names,mn=mn,node=nd.get('name','')))
            for l in np.unique(lay): stats[L[l][0]]=stats.get(L[l][0],0)+float(ar[lay==l].sum())
            # shade picture: original light and dark, and painted details
            if C is not None and spec.get('shade',1):
                cl=lin(C); tl=np.zeros_like(cl); rr=np.ones_like(cl); 
                for u in np.unique(TF):
                    m=TF==u; r=rules.get(FAM[u],DEF[FAM[u]]); lum=cl[m].mean(1); 
                    s=fam==u; ref=np.median(cl[m][lum>=np.percentile(lum,60)],0) if m.sum()>4 else np.ones(3)
                    ra=np.clip(cl[m]/(ref+1e-4),.05,1.35); ml=ra.mean(1,keepdims=True); ra=ml+(ra-ml)*.3; tl[m]=lin(r[1])*(ra**spec.get('ao',1.25)); rr[m]=ra**spec.get('ao',1.25)
                tri=np.zeros((cell,cell,3),np.float32)+1; tm=np.zeros((cell,cell),np.uint8); raster(U[I],lin(tint).astype(np.float32),cell,tri,tm); tf=np.zeros((cell,cell,1),np.float32)-1; raster(U[I],np.where(fam==100,-1,fam).astype(np.float32)[:,None],cell,tf,np.zeros((cell,cell),np.uint8))
                ratio=np.clip(tl/(tri+1e-3),0,4); same=(tf[...,0]==TF)|(tf[...,0]<0); ratio[same]=rr[same]
                k=(bi%g,bi//g); S=255*(ratio/4)**(1/2.2); S[tm==0]=255*(1/4)**(1/2.2)
                shade[k[1]*cell:(k[1]+1)*cell,k[0]*cell:(k[0]+1)*cell]=S; U2=(U+np.array(k))/g
            else: U2=np.full((len(P),2),1-2/SH) if g>1 else np.full((len(P),2),-1.)
            # wear on narrow bevels, painted parts only
            ed=np.stack([np.linalg.norm(P[I[:,a]]-P[I[:,c2]],axis=1) for a,c2 in((0,1),(1,2),(2,0))],1).max(1); alt=2*ar/ed; ext=(P.max(0)-P.min(0)).max()
            bevel=(alt<min(.05,.02*ext))&(np.abs(fn).max(1)<.97); wear=np.where(np.isin(lay,[ID['paint'],ID['sheet'],ID['gloss']]),np.where(bevel,np.clip(round(7*W),1,7),spec.get('chips',0)),0).astype(int)
            # tiling UV in metres
            size=np.array([l[2] for l in L])[lay]*spec.get('scale',1); a=np.abs(N[I].mean(1)); a[:,1]*=1.01; ax=a.argmax(1); PI=P[I]; uv=np.zeros((t,3,2))
            for k,(p1,p2) in enumerate(((2,1),(0,2),(0,1))):
                s=ax==k; uv[s]=np.stack([PI[s][...,p1],-PI[s][...,p2]],-1)
            rl=np.isin(lay,[ID['claytile'],ID['slate'],ID['sheet'],ID['thatch']])&(slope>.12)&(slope<.995)
            if rl.any():
                h=np.where((np.abs(fn[:,0])>np.abs(fn[:,2]))[:,None],[0,0,1.],[1.,0,0]); dn=np.cross(h,fn); dn/=np.linalg.norm(dn,axis=1)[:,None]+1e-9; dn*=np.where(dn[:,1]>0,-1,1)[:,None]
                uv[rl]=np.stack([(PI*h[:,None]).sum(-1),(PI*dn[:,None]).sum(-1)],-1)[rl]
            wd=np.isin(lay,[ID['wood'],ID['bark'],ID['planks']])
            if wd.any():
                lab,lo,hi=comp_axis(P,I); d=(hi-lo)[lab]; la=d.argmax(1); long=d.max(1)>1.6*np.sort(d,1)[:,1]
                for k in range(3):   # grain (picture V) along the long side of each piece
                    s=wd&long&(la==k)&(ax!=k)
                    if s.any(): o=3-k-ax[s]; uv[s]=np.stack([np.take_along_axis(PI[s],np.repeat(o[:,None,None],3,1),2)[...,0],PI[s][...,k]],-1)
                uv[wd]+=((lab*.618)%1)[wd][:,None,None]*3
            uv=uv/size[:,None,None]+rng.random(2)
            al=(lay*8+wear).astype(int); vi=I.reshape(-1); n3=t*3
            key=np.concatenate([vi[:,None],np.round(uv.reshape(-1,2)*4096),np.repeat(al,3)[:,None],np.repeat(tint.astype(int),3,0)],1)
            _,fi,iv=np.unique(key,axis=0,return_index=True,return_inverse=True); iv=iv.ravel()
            rec=dict(P=P[vi[fi]],N=N[vi[fi]],T0=uv.reshape(-1,2)[fi],T1=U2[vi[fi]],C=np.concatenate([np.repeat(tint,3,0)[fi],np.repeat(al,3)[fi][:,None]],1),I=iv)
            (blend if M.get('alphaMode')=='BLEND' else opaque).append(rec)
        out_nodes.append((nd,opaque,blend))
    # write
    bin_=bytearray(); J=dict(asset=dict(version='2.0',generator='beyond roads surfaces'),scene=0,scenes=j['scenes'],nodes=[],meshes=[],accessors=[],bufferViews=[],materials=[dict(name='world_surface',pbrMetallicRoughness=dict(baseColorFactor=[1,1,1,1])),dict(name='world_glass',alphaMode='BLEND',pbrMetallicRoughness=dict(baseColorFactor=[.3,.36,.38,.35],roughnessFactor=.05,metallicFactor=.0))])
    def add(a,t,ct,tg,mm=False,norm=False):
        while len(bin_)%4: bin_.append(0)
        o=len(bin_); bin_.extend(a.tobytes()); J['bufferViews'].append(dict(buffer=0,byteOffset=o,byteLength=a.nbytes,target=tg)); d=dict(bufferView=len(J['bufferViews'])-1,componentType=ct,count=len(a),type=t)
        if mm: d['min']=a.min(0).tolist(); d['max']=a.max(0).tolist()
        if norm: d['normalized']=True
        J['accessors'].append(d); return len(J['accessors'])-1
    mp={}
    tris=0;verts=0;surf=0
    for nd,op,bl in out_nodes:
        pr=[]
        for mi,rs in ((0,op),(1,bl)):
            if not rs: continue
            off=np.cumsum([0]+[len(r['P']) for r in rs]); I=np.concatenate([r['I']+o for r,o in zip(rs,off)]); G=lambda k:np.concatenate([r[k] for r in rs])
            T1=G('T1'); T1[T1[:,0]<0]=0
            flat=G('T1')[:,0]<0
            pr.append(dict(attributes=dict(POSITION=add(G('P').astype('<f4'),'VEC3',5126,34962,True),NORMAL=add(G('N').astype('<f4'),'VEC3',5126,34962),TEXCOORD_0=add(G('T0').astype('<f4'),'VEC2',5126,34962),TEXCOORD_1=add(np.where(flat[:,None],-1,T1).astype('<f4'),'VEC2',5126,34962),COLOR_0=add(np.clip(np.round(G('C')),0,255).astype('u1'),'VEC4',5121,34962,norm=True)),indices=add(I.astype('<u4'),'SCALAR',5125,34963),material=mi)); tris+=len(I)//3; verts+=off[-1]; surf+=1
        mp[id(nd)]=len(J['meshes']); J['meshes'].append(dict(name=nd['name'],primitives=pr))
    for nd in j['nodes']:
        x={k:v for k,v in nd.items() if k in('name','translation','rotation','scale','matrix','children')}
        if id(nd) in mp: x['mesh']=mp[id(nd)]
        J['nodes'].append(x)
    while len(bin_)%4: bin_.append(0)
    J['buffers']=[dict(byteLength=len(bin_))]; s=json.dumps(J,separators=(',',':')).encode(); s+=b' '*(-len(s)%4)
    dst=dst or f'out/{name}.glb'; open(dst,'wb').write(struct.pack('<III',0x46546C67,2,12+8+len(s)+8+len(bin_))+struct.pack('<II',len(s),0x4E4F534A)+s+struct.pack('<II',len(bin_),0x4E4942)+bytes(bin_))
    Image.fromarray(np.clip(shade,0,255).astype('u1')).save(dst[:-4]+'_shade.png')
    tot=sum(stats.values()); open(dst[:-4]+'.json','w').write(json.dumps(dict(dust=spec.get('dust',.35),**(dict(plants=cand) if cand else {}))));print(name,'tris',tris,'verts',verts,'surfaces',surf,{k:round(v/tot,2) for k,v in sorted(stats.items(),key=lambda x:-x[1])})
