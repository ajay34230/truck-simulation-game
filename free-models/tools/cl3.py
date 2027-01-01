import bpy,numpy as np,os
from PIL import Image
from scipy import ndimage as N
im=bpy.data.images.load(os.path.abspath('c8.hdr')); w,h=im.size; a=np.empty(w*h*4,'f4'); im.pixels.foreach_get(a); t=a.reshape(h,w,4)[::-1,:,:3][:h//2]; k=w/1400
Image.fromarray((np.clip(t[::8,::8]*1.0/(1+t[::8,::8]*.35),0,1)**(1/2.2)*255).astype('u1')).save('r/sky8.jpg')
def cut(x0,y0,x1,y1):
    c=t[int(y0*k):int(y1*k),int(x0*k):int(x1*k)]; s=(c.max(2)-c.min(2))/(c.max(2)+1e-6); s=N.gaussian_filter(s,1.2); al=np.clip((.50-s)/.20,0,1); al=al*al*(3-2*al)
    l,n=N.label(N.gaussian_filter(al,3)>.12); sz=N.sum(al>.1,l,range(1,n+1)); keep=N.gaussian_filter(N.binary_dilation(l==1+int(np.argmax(sz)),iterations=10).astype('f4'),5)
    H,W=al.shape; f=int(.06*W); yy,xx=np.mgrid[:H,:W]; e=np.minimum.reduce([xx,W-1-xx,yy,H-1-yy])/f; e=np.clip(e,0,1); e=e*e*(3-2*e); al=al*keep*e
    x=c*1.15; x=np.clip(x/(1+x*.35),0,1)**(1/2.2); g=x.mean(2,keepdims=True); x=np.clip((g*.88+x*.12)*1.03,0,1); r=Image.fromarray((np.dstack([x,al])*255).astype('u1'),'RGBA'); r=r.crop(r.getchannel('A').point(lambda v:255 if v>6 else 0).getbbox()); r.thumbnail((1024,1024),Image.LANCZOS); return r
if __name__=='__main__':
    B=eval(open('cb.txt').read()); C=[cut(*b) for b in B]; S=Image.new('RGB',(1500,320*(-(-len(C)//4))),(92,132,186))
    os.makedirs('cloudpng',exist_ok=True)
    for i,c in enumerate(C): c.save(f'cloudpng/cloud_{i+1}.png'); j=c.copy(); j.thumbnail((365,310)); S.paste(j,(i%4*375,i//4*320),j); print(i+1,c.size)
    S.save('r/cl.jpg')
