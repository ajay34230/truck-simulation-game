#!/usr/bin/env python3
"""Cleans the paint area of the highway truck (red of _orm): only blue painted metal keeps the player's colour, grille,
chrome, wheels and frame keep their own. Run once after make_truck_files.py, from the project folder."""
from PIL import Image, ImageFilter
import numpy as np
f='assets/realism/trucks/semi_truck_tractor'
c=Image.open(f+'_c.jpg').convert('RGB'); o=Image.open(f+'_orm.jpg').convert('RGB'); N=o.size[0]; k=N/800
a=np.asarray(c.resize((N,N),Image.LANCZOS).filter(ImageFilter.GaussianBlur(1.5*k)),np.float32)
sat=(a[...,2]-a[...,0])/np.maximum(a[...,2],1); t=np.clip((sat-.31)/.07,0,1); t=t*t*(3-2*t)
r,g,b=[np.array(x,np.float32) for x in o.split()]; lum=a.mean(-1)
t*=np.clip((150-lum)/40,0,1)
box=lambda x0,y0,x1,y1:(slice(int(y0*k),int(y1*k)),slice(int(x0*k),int(x1*k)))
m=np.minimum(255,r*1.15)*t
old=np.asarray(Image.open(f+'_orm.jpg').convert('RGB'),np.float32)[...,0]
for q in (box(48,330,206,446),box(402,424,560,556)): m[q]=np.maximum(m[q],np.minimum(255,old[q]*1.15))
m[box(338,252,496,408)]=255; m[box(192,590,318,655)]=255; m[box(60,462,205,585)]=0
m=np.asarray(Image.fromarray(m.astype('uint8')).filter(ImageFilter.MedianFilter(5)),np.float32)
for ch in (g,b): # an even bumper: the reduced picture had left blocks in its shine
    q=box(58,552,212,586); part=Image.fromarray(ch[q].astype('uint8')).filter(ImageFilter.GaussianBlur(6*k)); ch[q]=np.asarray(part,np.float32)
Image.merge('RGB',[Image.fromarray(x.astype('uint8')) for x in (m,g,b)]).save(f+'_orm.jpg',quality=92,subsampling=0)
l=(np.asarray(c.resize((N,N)),np.float32)/255)**2.2@np.array([.2126,.7152,.0722]); print('mean',(l*m).sum()/m.sum(),m.mean()/255)
