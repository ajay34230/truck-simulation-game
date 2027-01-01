# NAME_paint.png: white where the main body colour is. python3 paint.py file.glb ...
import sys; sys.path.insert(0,'/root/w'); from bake import *
BASE=dict(red_cargo_truck=(.62,.12,.14),red_commuter_motorcycle=(.75,.12,.12),brown_suv=(.66,.42,.28),farm_pickup_truck=(.38,.48,.6),cargo_auto_rickshaw=(.2,.6,.75),logging_truck=(.13,.3,.2),beverage_delivery_truck=(.75,.13,.17),electric_rickshaw=(.85,.2,.24),red_farm_tractor=(.75,.15,.15),tractor_with_trolley=(.7,.15,.17),luxury_sleeper_bus=(.93,.47,.3))
def paint(f,res=512):
    j,acc,im=read(f); B=im(0).convert('RGB').resize((res,res),Image.LANCZOS); n=next(x for x in j['nodes'] if x['name']=='body'); p=j['meshes'][n['mesh']]['primitives'][0]; U=acc(p['attributes']['TEXCOORD_0'])[acc(p['indices']).reshape(-1)].reshape(-1,3,2)
    tri,_=raster(U.astype('f8'),res); m=tri>=0; c=np.asarray(B)[m]/255.; y=c.mean(1); ok=y>.14; q=(c[ok]*12).astype(int); u,k=np.unique(q,axis=0,return_counts=True); s=k*(1+7*np.ptp(u,1)/12); b=c[ok][(q==u[s.argmax()]).all(1)].mean(0)
    k=f.split('/')[-1][:-4]; b=np.array(BASE.get(k,b)); g=np.ptp(b)<.09
    h=lambda v:v/(v.sum(-1,keepdims=True)+.03); d=np.linalg.norm(h(c)-h(b),axis=1)*2.2+np.maximum(0,np.abs(y-b.mean())-.13)*(.5 if k=='1990s_family_sedan' else 2.6 if g else .9)+3*(y<.45*b.mean())*(k!='1990s_family_sedan'); a=np.clip((.34-d)/.12,0,1); 
    if np.ptp(b)/b.max()>.42 and k not in('1990s_family_sedan','army_cargo_truck'):
        import colorsys; hb=colorsys.rgb_to_hsv(*b)[0]; mx=c.max(1); mn=c.min(1); sp=(mx-mn)+1e-6; hh=np.where(mx==c[:,0],((c[:,1]-c[:,2])/sp)%6,np.where(mx==c[:,1],(c[:,2]-c[:,0])/sp+2,(c[:,0]-c[:,1])/sp+4))/6; dh=np.abs((hh-hb+.5)%1-.5); a=np.clip((.065-dh)/.02,0,1)*np.clip((sp/(mx+1e-6)-.2)/.12,0,1)*np.clip((mx-.12)/.08,0,1)
    M=np.zeros((res,res),'u1'); M[m]=a*255
    G=fill(M[...,None],tri)[...,0]
    for m2 in j['meshes']:
        if m2['name']!='body': p2=m2['primitives'][0]; G[raster(acc(p2['attributes']['TEXCOORD_0'])[acc(p2['indices']).reshape(-1)].reshape(-1,3,2).astype('f8'),res)[0]>=0]=0
    Image.fromarray(G).save(f[:-4]+'_paint.png',optimize=True); return b.round(2),round(float((a>.5).mean()),2)
if __name__=='__main__':
    for f in sys.argv[1:]: print(f,*paint(f))
