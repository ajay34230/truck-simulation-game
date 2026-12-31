import sys; sys.path.insert(0,'/root/w'); from bake import *
def find(P,I,nmax=9,two=False):
    """wheel places from the side: circles that stand on the ground. returns [(z,r)] in model units, ground y"""
    F=I.reshape(-1,3); C=P[F].mean(1); g=P[:,1].min(); H=np.ptp(P[:,1]); L=np.ptp(P[:,2]); Q=P[P[:,1]<g+.6*H]; X=np.abs(P[:,0]).max(); Q=Q[(np.abs(Q[:,0])>.45*X)|two]
    a=np.unique((Q[:,1:]*400).round(),axis=0)/400; best=[]
    for z in np.arange(P[:,2].min(),P[:,2].max(),.004):
        for r in np.arange(.05*L if two is False else .09*L,(.30 if two else .16)*L,.004):
            if r*2>.95*H: continue
            for y in(g+r,g+r+.006):
                d=np.hypot(a[:,0]-y,a[:,1]-z); m=np.abs(d-r)<.0045; th=np.degrees(np.arctan2(a[m,0]-y,a[m,1]-z)).astype(int)//12
                cov=len(np.unique(th)); 
                if cov>=17: best.append((cov/30-.6*(d<r*.0).mean()+.15*r/L,z,y,r))
    best.sort(reverse=True); out=[]
    for s,z,y,r in best:
        if all(abs(z-q[0])>.85*(r+q[2]) for q in out): out.append((round(z,3),round(y,3),round(r,3),round(s,2)))
    return sorted(out)[:nmax],g
if __name__=='__main__':
    from PIL import ImageDraw
    for k in sys.argv[1:]:
        P,N,U,I,T=load(f'dv/{k}/{k}.glb'); w,g=find(P,I); print(k,np.ptp(P,0).round(2),w)
