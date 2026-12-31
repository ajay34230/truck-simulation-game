from layers import L; from PIL import Image; import numpy as np
for S in (512,1024):
    A=[];N=[]
    for n,f,t,m,(lo,hi),k in L:
        c=(np.asarray(Image.open(f'tx/{f}_c.jpg').convert('RGB').resize((S,S),3))/255.)**2.2
        r=np.asarray(Image.open(f'tx/{f}_r.jpg').convert('L').resize((S,S),3))/255.
        q=np.asarray(Image.open(f'tx/{f}_n.jpg').convert('RGB').resize((S,S),3))/255.
        d=c/c.mean((0,1)); 
        if n in('paint','steel','glass','brushed','plastic','rubber','gloss'): d=np.repeat(d.mean(2,keepdims=True),3,2)
        d=1+(d-1)*k; A.append((np.clip(d/3,0,1)**(1/2.2)*255).astype('uint8'))   # mean 1/3
        a,b=np.percentile(r,2),np.percentile(r,98); r=lo+(hi-lo)*np.clip((r-a)/(b-a+1e-6),0,1)
        N.append((np.dstack([q[...,0],q[...,1],r])*255).astype('uint8'))
    Image.fromarray(np.concatenate(A)).save(f'lib/surfaces_albedo_{S}.png'); Image.fromarray(np.concatenate(N)).save(f'lib/surfaces_normal_rough_{S}.png')
print({n:[int(v) for v in np.asarray(Image.open(f'tx/{f}_c.jpg').convert('RGB')).mean((0,1))] for n,f,*_ in L})
