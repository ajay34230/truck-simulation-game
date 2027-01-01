import subprocess,os,sys
from PIL import Image
L=eval(sys.argv[1]); at=(.13,-.06,.69)
V=["(eye[:],LOOK[:],22)","((C.x,.02,1.12),(C.x-.23,-.12,.79),42)","((C.x-.62,-.38,.98),(C.x-.22,-.10,.79),45)"]
P=[(i,j,subprocess.Popen(['python3','scene.py','wheel',f'r/h{i}{j}.png','330','280','4',v],env=dict(os.environ,G=repr(g)),stdout=open(f"r/h{i}{j}.txt","w"),stderr=subprocess.DEVNULL)) for i,g in enumerate(L) for j,v in enumerate(V)]
[p.wait() for *_,p in P]
S=Image.new('RGB',(990,280*len(L)))
for i,j,_ in P: S.paste(Image.open(f'r/h{i}{j}.png'),(j*330,i*280))
S.save('r/gt.png')
