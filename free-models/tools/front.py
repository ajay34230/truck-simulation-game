# straight front pictures of the light vehicles with a grid in metres, to find makers' badges
import sys; sys.path.insert(0,'/root/w'); from glb import load; import numpy as np; from PIL import Image,ImageDraw
def view(k):
    P,N,U,I,T=load(f'lv/{k}.glb'); F=I.reshape(-1,3); X=P[F]; a=np.linalg.norm(np.cross(X[:,1]-X[:,0],X[:,2]-X[:,0]),axis=1)*(X[...,2].mean(1)<P[:,2].min()+1.2); n=2500000; r=np.random.default_rng(1); t=np.searchsorted(np.cumsum(a),r.random(n)*a.sum()).clip(0,len(F)-1); w=r.random((n,2)); w[w.sum(1)>1]=1-w[w.sum(1)>1]; w=np.c_[1-w.sum(1),w]; Q=(X[t]*w[...,None]).sum(1); u=(U[F[t]]*w[...,None]).sum(1); B=np.asarray(T['base'].convert('RGB')); c=B[(u[:,1]*len(B)).astype(int).clip(0,len(B)-1),(u[:,0]*len(B)).astype(int).clip(0,len(B)-1)]
    S=260; H=650; Wd=660; x=(Q[:,0]*S+Wd/2).astype(int); y=(H-(Q[:,1]-.3)*S).astype(int); m=(x>=0)&(x<Wd)&(y>=0)&(y<H); o=np.argsort(-Q[m,2]); im=np.full((H,Wd,3),255,'u1'); im[y[m][o],x[m][o]]=c[m][o]; I2=Image.fromarray(im); d=ImageDraw.Draw(I2)
    for v in np.arange(.4,2.8,.2): yy=H-(v-.3)*S; d.line([(0,yy),(14,yy)],fill='red'); d.text((16,yy-5),f'{v:.1f}',fill='red')
    for v in np.arange(-1.2,1.3,.2): xx=v*S+Wd/2; d.line([(xx,H-12),(xx,H)],fill='red'); d.text((xx-8,H-26),f'{v:.1f}',fill='red')
    return I2
K=sys.argv[1:]; o=Image.new('RGB',(660*3,650*2)); [o.paste(view(k),(i%3*660,i//3*650)) for i,k in enumerate(K)]; o.save('r/front.png')
