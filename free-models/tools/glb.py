import json,struct,io,numpy as np
from PIL import Image
CT={5120:'i1',5121:'u1',5122:'<i2',5123:'<u2',5125:'<u4',5126:'<f4'}; NC={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}
def read(f):
    b=open(f,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+n]); B=b[28+n:]
    def acc(i):
        a=j['accessors'][i]; v=j['bufferViews'][a['bufferView']]; o=v.get('byteOffset',0)+a.get('byteOffset',0); c=NC[a['type']]; d=np.dtype(CT[a['componentType']]); s=v.get('byteStride') or d.itemsize*c
        x=np.lib.stride_tricks.as_strided(np.frombuffer(B,'u1',offset=o,count=s*(a['count']-1)+d.itemsize*c),(a['count'],d.itemsize*c),(s,1)); x=np.ascontiguousarray(x).view(d).reshape(a['count'],c)
        if a.get('normalized'): x=x/np.iinfo(d).max
        return x
    def im(i):
        v=j['bufferViews'][j['images'][i]['bufferView']]; o=v.get('byteOffset',0); return Image.open(io.BytesIO(B[o:o+v['byteLength']]))
    return j,acc,im
def load(f):
    j,acc,im=read(f); p=j['meshes'][0]['primitives'][0]; A=p['attributes']; P=acc(A['POSITION']).astype('f8'); N=acc(A['NORMAL']).astype('f8'); U=acc(A['TEXCOORD_0']).astype('f8'); I=acc(p['indices']).reshape(-1).astype('u4')
    for n in j['nodes']:
        if n.get('mesh')==0 and any(k in n for k in('matrix','rotation','scale','translation')): print('NODE XFORM',f,n)
    m=j['materials'][p['material']]; tx=lambda t:None if not t else im((lambda q:q['source'] if 'source' in q else next(iter(q['extensions'].values()))['source'])(j['textures'][t['index']]))
    r=m.get('pbrMetallicRoughness',{}); return P,N,U,I,dict(base=tx(r.get('baseColorTexture')),orm=tx(r.get('metallicRoughnessTexture')),nor=tx(m.get('normalTexture')),mat=m)
class W:
    def __init__(s): s.b=b'';s.v=[];s.a=[]
    def view(s,d,t=None):
        s.b+=b'\0'*(-len(s.b)%4); s.v.append({'buffer':0,'byteOffset':len(s.b),'byteLength':len(d),**({'target':t} if t else {})}); s.b+=d; return len(s.v)-1
    def acc(s,x,t,tg=None,mm=False):
        x=np.ascontiguousarray(x); c={'<f4':5126,'<u2':5123,'<u4':5125,'|u1':5121}[x.dtype.str]; a={'bufferView':s.view(x.tobytes(),tg),'componentType':c,'count':len(x),'type':t}
        if mm: a['min']=[float(q) for q in x.min(0)]; a['max']=[float(q) for q in x.max(0)]
        s.a.append(a); return len(s.a)-1
    def save(s,o,f):
        o['bufferViews']=s.v;o['accessors']=s.a;s.b+=b'\0'*(-len(s.b)%4);o['buffers']=[{'byteLength':len(s.b)}]; j=json.dumps(o,separators=(',',':')).encode(); j+=b' '*(-len(j)%4)
        open(f,'wb').write(struct.pack('<III',0x46546c67,2,28+len(j)+len(s.b))+struct.pack('<II',len(j),0x4e4f534a)+j+struct.pack('<II',len(s.b),0x4e4942)+s.b)
def jpg(im,res,q=88):
    im=im.convert('RGB'); im=im.resize((res,res),Image.LANCZOS) if im.size!=(res,res) else im; b=io.BytesIO(); im.save(b,'JPEG',quality=q); return b.getvalue()
import ctypes as ct
from meshoptimizer._loader import lib as _L
def mosimp(out,I,V,A,w,t,er,opt):
    f=_L.meshopt_simplifyWithAttributes; vp=ct.c_void_p; z=ct.c_size_t; f.restype=z; f.argtypes=[vp,vp,z,vp,z,z,vp,z,vp,z,vp,z,ct.c_float,ct.c_uint,vp]
    V=np.ascontiguousarray(V);A=np.ascontiguousarray(A); return f(out.ctypes.data,I.ctypes.data,len(I),V.ctypes.data,len(V),12,A.ctypes.data,A.shape[1]*4,w.ctypes.data,len(w),None,t,er,opt,None)
def simp(P,N,U,I,nt,wn=.4,wu=1.2,err=.05,opt=8):
    if len(I)//3<=nt: return P,N,U,I
    ext=np.ptp(P,0).max(); at=np.c_[N,U].astype('f4'); V=(P/ext).astype('f4'); out=np.zeros(len(I),'u4'); e=np.zeros(1,'f4')
    for er in(err,.2,1.):
        n=mosimp(out,I.astype('u4'),V,at,np.array([wn]*3+[wu]*2,'f4'),nt*3,er,opt)
        if n<=nt*3*1.12: break
    J=out[:n].copy()
    k,J=np.unique(J,return_inverse=True); return P[k],N[k],U[k],J.astype('u4')
def prim(w,P,N,U,I,mat=0):
    I=I.reshape(-1); d='<u2' if len(P)<65536 else '<u4'
    return {'attributes':{'POSITION':w.acc(P.astype('<f4'),'VEC3',34962,True),'NORMAL':w.acc(N.astype('<f4'),'VEC3',34962),'TEXCOORD_0':w.acc(U.astype('<f4'),'VEC2',34962)},'indices':w.acc(I.astype(d).reshape(-1,1),'SCALAR',34963),'material':mat}
def head(w,T,name,rb,rn=None):
    rn=rn or rb//2; m=T['mat']; im=[];tx=[]
    def add(i,r):
        if i is None: return None
        im.append({'bufferView':w.view(jpg(i,min(r,i.size[0]))),'mimeType':'image/jpeg'}); tx.append({'source':len(im)-1,'sampler':0}); return {'index':len(tx)-1}
    b,n,o=add(T['base'],rb),add(T['nor'],rn),add(T['orm'],rn); r={'baseColorTexture':b}
    if o: r['metallicRoughnessTexture']=o
    for k in('metallicFactor','roughnessFactor','baseColorFactor'):
        if k in m.get('pbrMetallicRoughness',{}): r[k]=m['pbrMetallicRoughness'][k]
    M={'name':name,'pbrMetallicRoughness':r}
    if n: M['normalTexture']=n
    return {'asset':{'version':'2.0','generator':'Beyond Roads light models'},'scene':0,'images':im,'textures':tx,'samplers':[{'magFilter':9729,'minFilter':9987}],'materials':[M]}
def static(src,dst,name,nt,scale,rb,rn=None,yaw=0,**k):
    P,N,U,I,T=load(src); c=(P.min(0)+P.max(0))/2; P=(P-[c[0],P[:,1].min(),c[2]])*scale; a=np.radians(yaw); R=np.array([[np.cos(a),0,np.sin(a)],[0,1,0],[-np.sin(a),0,np.cos(a)]]); P=P@R.T; N=N@R.T
    P,N,U,I=simp(P,N,U,I,nt,**k); w=W(); o=head(w,T,name,rb,rn); o['nodes']=[{'name':name,'mesh':0}]; o['scenes']=[{'nodes':[0]}]; o['meshes']=[{'name':name,'primitives':[prim(w,P,N,U,I)]}]; w.save(o,dst); return len(I)//3,np.ptp(P,0).round(2)
