"""Original procedural environment source artwork, no downloaded assets.
Regenerate HD PNGs outside runtime via --source-dir; downsample runtime variants.
"""
import argparse
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw
p=argparse.ArgumentParser();p.add_argument('--source-dir',default='/tmp/beyond_roads_hd');args=p.parse_args()
source=Path(args.source_dir);source.mkdir(parents=True,exist_ok=True)
runtime=Path(__file__).resolve().parents[1]/'assets/environment'
runtime.mkdir(exist_ok=True)
rng=np.random.default_rng(294271)
# Equirectangular-style soft cloud alpha, generated at 2048 x 1024.
w,h=2048,1024
noise=np.zeros((h,w),np.float32)
for n,a in [(5,.34),(12,.27),(28,.19),(65,.13),(145,.07)]:
    im=Image.fromarray((rng.random((n,n*2))*255).astype(np.uint8)).resize((w,h),Image.Resampling.BICUBIC)
    noise+=np.asarray(im,dtype=np.float32)*a/255
alpha=(np.clip((noise-.43)*4,0,1)*215).astype(np.uint8)
cloud=np.zeros((h,w,4),np.uint8);cloud[:,:,:3]=np.array([239,247,250]);cloud[:,:,3]=alpha
img=Image.fromarray(cloud);img.save(source/'cloud_panorama_hd.png');img.resize((512,256),Image.Resampling.LANCZOS).save(runtime/'cloud_layer.png',optimize=True)
# Textured pine silhouette, painterly layered branches, transparent source.
w,h=1024,2048
img=Image.new('RGBA',(w,h));d=ImageDraw.Draw(img)
d.polygon([(480,1980),(530,1980),(521,190),(500,190)],fill=(82,59,39,255))
for level in range(43):
    y=100+level*41; width=40+level*9.5
    for side in (-1,1):
        for j in range(5):
            dx=float(rng.uniform(.68,1.06))*width*side
            yy=y+float(rng.uniform(-24,26))
            c=(int(rng.integers(28,64)),int(rng.integers(69,113)),int(rng.integers(43,77)),255)
            d.polygon([(512,yy-55),(512+dx*.6,yy+9),(512+dx,yy+float(rng.integers(38,100))),(512+dx*.52,yy+35),(512,yy+70)],fill=c)
img.save(source/'pine_hd.png');img.resize((128,256),Image.Resampling.LANCZOS).save(runtime/'pine_cutout.png',optimize=True)
# Original 16kHz 2.6s quiet rumbling thunder; no sourced recordings.
import wave
sr=16000;t=np.arange(int(sr*2.6))/sr
n=rng.normal(0,1,len(t)); kernel=np.ones(32)/32
s=np.convolve(n,kernel,'same')*.75+np.convolve(n,np.ones(150)/150,'same')*.55
env=(1-np.exp(-t*35))*np.exp(-t*1.8)*(0.75+0.25*np.sin(t*27))
s=np.clip(s*env*2.5,-1,1)
with wave.open(str(runtime/'thunder.wav'),'wb') as f:
    f.setnchannels(1);f.setsampwidth(2);f.setframerate(sr);f.writeframes((s*32767).astype('<i2').tobytes())
print([(x.name,x.stat().st_size) for x in runtime.iterdir() if x.is_file()])
