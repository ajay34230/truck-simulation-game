#!/usr/bin/env python3
"""Cross-fades opposite edges of a texture so it repeats without a visible line.
Usage: python3 tools/make_tileable.py assets/environment/cloud_layer.png"""
import sys
import numpy as np
from PIL import Image
def tile(a, axis, band):
    a=np.moveaxis(a,axis,0); n=a.shape[0]
    ramp=np.linspace(0,1,band).reshape((-1,)+(1,)*(a.ndim-1)); ramp=ramp*ramp*(3-2*ramp)
    out=a[:n-band].copy()
    out[:band]=a[:band]*ramp+a[n-band:]*(1-ramp)
    return np.moveaxis(out,0,axis)
def edge(a): return float(np.abs(a[:,0]-a[:,-1]).mean()),float(np.abs(a[0]-a[-1]).mean())
path=sys.argv[1]; im=Image.open(path); a=np.asarray(im).astype(float)
b=tile(tile(a,1,im.width//4),0,im.height//4)
print(im.size,im.mode,"edge difference before",edge(a),"after",edge(b))
Image.fromarray(np.clip(b.round(),0,255).astype("uint8"),im.mode).resize(im.size,Image.BICUBIC).save(path,optimize=True)
