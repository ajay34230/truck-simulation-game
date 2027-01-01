# closes a hand around any mesh: palm is pushed on until it touches, then every finger joint bends until the skin touches
from mathutils.bvhtree import BVHTree
from mathutils import Quaternion as Q
def tree(objs):
    V=[];Fc=[]
    for o in objs:
        k=len(V); V+=[o.matrix_world@v.co for v in o.data.vertices]; o.data.calc_loop_triangles(); Fc+=[tuple(k+i for i in t.vertices) for t in o.data.loop_triangles]
    return BVHTree.FromPolygons(V,Fc)
def skin(a,Z):
    h=next(o for o in bpy.data.objects if o.type=='MESH' and o.name.startswith('Hand_'+Z)); names=[g.name for g in h.vertex_groups]; N=len(h.data.vertices)
    W=np.zeros((N,len(names)))
    for v in h.data.vertices:
        for g in v.groups: W[v.index,g.group]=g.weight
    W/=np.maximum(W.sum(1,keepdims=True),1e-9); bpy.context.view_layer.update(); Mh=REST[a.name]@a.matrix_world.inverted()@h.matrix_world; co=np.array([(Mh@v.co)[:]+(1,) for v in h.data.vertices]); return names,W,co
def verts(a,S,idx,rest0):
    names,W,co=S; out=np.zeros((len(idx),3)); mw=a.matrix_world
    for j,nm in enumerate(names):
        w=W[idx,j]
        if not w.any() or nm not in a.pose.bones: continue
        b=a.pose.bones[nm]; M=np.array(mw@b.matrix@b.bone.matrix_local.inverted()@rest0.inverted()); out+=w[:,None]*(co[idx]@M.T)[:,:3]
    return out
def sd(bv,P):
    m=9
    for p in P:
        l,nr,i,d=bv.find_nearest(Vector(p)); s=d if (Vector(p)-l).dot(nr)>=0 or d>.03 else -d; m=min(m,s)
    return m
def grasp(a,side,bv,thumb='Straight',th=0,limits=(85,100,62),open_='Straight',shut='Grip 1',spread=.25,tol=-.002,push=None,relax=(4,6,3),close=True,thclose=True,thmax=.8):
    Z=side.upper(); rest0=REST[a.name]; S=skin(a,Z); names,W,co=S; dom=W.argmax(1); A=one(a,side,open_); B=one(a,side,shut); T=one(a,side,thumb)
    bn={b.name:b for b in a.pose.bones}; ax={}
    for nm,b in bn.items():
        if nm.startswith(('Wrist','Fore','Upper')): b.matrix_basis=Matrix.Identity(4); continue
        l,q,_=A[nm].decompose(); d=q.inverted()@B[nm].decompose()[1]; d=-d if d.w<0 else d; ax[nm]=(l,q)+d.to_axis_angle()
        if nm.startswith('Thumb'): l2,q2,_=T[nm].decompose(); l3,q3,_=B[nm].decompose(); b.matrix_basis=Matrix.Translation(l2)@q2.slerp(q3,th).to_matrix().to_4x4()
        else: b.matrix_basis=A[nm]
    up_=lambda:bpy.context.view_layer.update(); up_()
    palm=[i for i in range(len(dom)) if names[dom[i]].split('_')[1:2]==['Metacarpal'] or names[dom[i]].startswith('Wrist')]
    palm=[i for i in palm][::2]
    if push is not None:                       # push = world direction from the hand to the thing
        P=verts(a,S,palm,rest0); lo=-.045
        while lo<.045 and sd(bv,P+np.array(push)*lo)>-.0015: lo+=.0015
        a.matrix_world=Matrix.Translation(Vector(push)*lo)@a.matrix_world; up_(); print('INFO palm shift',side,round(lo*1000,1),'mm')
    segs={}
    for nm in bn:
        idx=[i for i in range(len(dom)) if names[dom[i]]==nm]; segs[nm]=idx[::max(1,len(idx)//45)]
    def ang(nm,t): l,q,axis,_=ax[nm]; bn[nm].matrix_basis=Matrix.Translation(l)@(q@Q(axis,math.radians(t))).to_matrix().to_4x4()
    fg=('Index','Middle','Ring','Little'); J={f:[next(x for x in bn if x.startswith(f+'_'+p)) for p in('Proximal','Intermediate','Distal')] for f in fg}; tip={f:next((x for x in bn if x.startswith(f+'_Tip')),None) for f in fg}
    T_={f:list(relax) for f in fg}; low={f:0 for f in fg}
    for f in fg:
        for k in range(3): ang(J[f][k],T_[f][k])
    up_()
    if close:
        for step in range(40):
            old={f:list(T_[f]) for f in fg}; mov=False
            for f in fg:
                for k in range(low[f],3):
                    if T_[f][k]<limits[k]: T_[f][k]+=(3,4,2.2)[k]; ang(J[f][k],T_[f][k]); mov=True
            if not mov: break
            up_()
            for f in fg:
                hit=-1
                for k in range(low[f],3):
                    idx=segs[J[f][k]]+(segs[tip[f]] if k==2 and tip[f] else [])
                    if sd(bv,verts(a,S,idx,rest0))<tol: hit=k
                if hit>=0:
                    for k in range(low[f],3): T_[f][k]=old[f][k]; ang(J[f][k],T_[f][k])
                    low[f]=hit+1
            up_()
        for f,g in(('Little','Ring'),('Ring','Middle'),('Index','Middle')):      # a finger that found nothing follows its neighbour
            if low[f]==0 and low[g]>0:
                T_[f]=[x*1.12 for x in T_[g]]
                for k in range(3): ang(J[f][k],T_[f][k])
        up_()
    print('INFO',side,'fingers',{f[0]:[round(x) for x in T_[f]] for f in fg})
    tb=[n for n in bn if n.startswith('Thumb')]; ti=[i for n in tb for i in segs[n]]
    def tset(t):
        for nm in tb: l2,q2,_=T[nm].decompose(); l3,q3,_=B[nm].decompose(); bn[nm].matrix_basis=Matrix.Translation(l2)@q2.slerp(q3,t).to_matrix().to_4x4()
        up_()
    if thclose:
        t=th
        while t<thmax:
            tset(t)
            if sd(bv,verts(a,S,ti,rest0))<tol: break
            t+=.05
        tset(max(t-.05,0)); print('INFO',side,'thumb',round(t-.05,2))
