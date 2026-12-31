from bake import *; import os
def quat(q):
    x,y,z,w=q; return np.array([[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],[2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],[2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]])
def loadg(f):
    '''gltf with files beside it: [(node name, material, P, N, U, triangles)], materials with pictures'''
    j=json.load(open(f)); D=os.path.dirname(f)+'/'; bf=[np.fromfile(D+b['uri'],'u1') for b in j['buffers']]
    def acc(i):
        a=j['accessors'][i]; v=j['bufferViews'][a['bufferView']]; o=v.get('byteOffset',0)+a.get('byteOffset',0); c=NC[a['type']]; d=np.dtype(CT[a['componentType']]); n=d.itemsize*c; s=v.get('byteStride') or n; x=np.lib.stride_tricks.as_strided(bf[v['buffer']][o:],(a['count'],n),(s,1)); return np.ascontiguousarray(x).view(d).reshape(a['count'],c)
    im=lambda t:None if not t else Image.open(D+j['images'][j['textures'][t['index']]['source']]['uri'])
    M=[]
    for m in j['materials']: r=m.get('pbrMetallicRoughness',{}); M.append(dict(name=m['name'],base=im(r.get('baseColorTexture')),orm=im(r.get('metallicRoughnessTexture')),nor=im(m.get('normalTexture')),alpha=m.get('alphaMode','OPAQUE'),mat=m))
    out=[]
    for n in j['nodes']:
        if 'mesh' not in n: continue
        R=quat(n.get('rotation',[0,0,0,1])); S=np.array(n.get('scale',[1,1,1.])); T=np.array(n.get('translation',[0,0,0.]))
        for p in j['meshes'][n['mesh']]['primitives']: a=p['attributes']; out.append((n['name'],p['material'],(acc(a['POSITION'])*S)@R.T+T,acc(a['NORMAL'])@R.T,(acc(a['TEXCOORD_0']) if 'TEXCOORD_0' in a else np.zeros((j['accessors'][a['POSITION']]['count'],2))).astype('f8'),acc(p['indices']).reshape(-1,3).astype('i8')))
    return out,M
