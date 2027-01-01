# other colours from the paint masks: python3 tint.py out_dir file.glb r,g,b file.glb r,g,b ...
import sys,json,struct,io,os,numpy as np; from PIL import Image
def tint(f,out,col):
    d=open(f,'rb').read(); n=struct.unpack('<I',d[12:16])[0]; j=json.loads(d[20:20+n]); b=d[28+n:]; i=j['materials'][0]['pbrMetallicRoughness']['baseColorTexture']['index']; im=j['images'][j['textures'][i]['source']]; v=j['bufferViews'][im['bufferView']]; o=v.get('byteOffset',0)
    B=Image.open(io.BytesIO(b[o:o+v['byteLength']])).convert('RGB'); A=np.asarray(B)/255.; M=np.asarray(Image.open(f[:-4]+'_paint.png').convert('L').resize(B.size))/255.; y=A@[.3,.59,.11]; r=(y*M).sum()/M.sum(); c=np.array(col)/255.; T=np.clip((y/r)[...,None]*c,0,1); q=io.BytesIO(); Image.fromarray(((A*(1-M[...,None])+T*M[...,None])*255).astype('u1')).save(q,'JPEG',quality=88); q=q.getvalue()
    b=b.ljust(-(-len(b)//4)*4,b'\0'); j['bufferViews'].append(dict(buffer=0,byteOffset=len(b),byteLength=len(q))); im['bufferView']=len(j['bufferViews'])-1; im['mimeType']='image/jpeg'; b+=q; b=b.ljust(-(-len(b)//4)*4,b'\0'); j['buffers'][0]['byteLength']=len(b); J=json.dumps(j).encode(); J=J.ljust(-(-len(J)//4)*4)
    open(out,'wb').write(struct.pack('<4sIIII',b'glTF',2,28+len(J)+len(b),len(J),0x4E4F534A)+J+struct.pack('<II',len(b),0x4E4942)+b)
if __name__=='__main__':
    os.makedirs(sys.argv[1],exist_ok=True); a=sys.argv[2:]
    for f,c in zip(a[::2],a[1::2]): tint(f,sys.argv[1]+'/'+os.path.basename(f),[int(x) for x in c.split(',')])
