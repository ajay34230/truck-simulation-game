# NAME_paint.png: white where the main body colour is. python3 paint.py file.glb ...
import sys; sys.path.insert(0,'/root/w'); from bake import *
def paint(f,res=512):
    j,acc,im=read(f); B=im(0).convert('RGB').resize((res,res),Image.LANCZOS); n=next(x for x in j['nodes'] if x['name']=='body'); p=j['meshes'][n['mesh']]['primitives'][0]; U=acc(p['attributes']['TEXCOORD_0'])[acc(p['indices']).reshape(-1)].reshape(-1,3,2)
    tri,_=raster(U.astype('f8'),res); m=tri>=0; c=np.asarray(B)[m]/255.; y=c.mean(1); ok=y>.14; q=(c[ok]*12).astype(int); u,k=np.unique(q,axis=0,return_counts=True); s=k*(1+2.5*np.ptp(u,1)/12); b=c[ok][(q==u[s.argmax()]).all(1)].mean(0)
    h=lambda v:v/(v.sum(-1,keepdims=True)+.03); d=np.linalg.norm(h(c)-h(b),axis=1)*2.2+np.maximum(0,np.abs(y-b.mean())-.13)*.9; a=np.clip((.34-d)/.12,0,1); M=np.zeros((res,res),'u1'); M[m]=a*255
    Image.fromarray(fill(M[...,None],tri)[...,0]).save(f[:-4]+'_paint.png',optimize=True); return b.round(2),round(float((a>.5).mean()),2)
if __name__=='__main__':
    for f in sys.argv[1:]: print(f,*paint(f))
