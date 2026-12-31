import subprocess,os,sys
from PIL import Image
L=eval(sys.argv[1]); at=(.13,-.06,.69)
V=["((-.30,-.32,.86),(.13,-.06,.69),42)",'(eye[:],(.2,-.3,.62),32)',"((.13,.03,1.15),(.13,-.06,.69),45)"]
P=[(i,j,subprocess.Popen(['python3','scene.py','gear',f'r/h{i}{j}.png','330','280','4',v],env=dict(os.environ,G=repr(g)),stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL)) for i,g in enumerate(L) for j,v in enumerate(V)]
[p.wait() for *_,p in P]
S=Image.new('RGB',(990,280*len(L)))
for i,j,_ in P: S.paste(Image.open(f'r/h{i}{j}.png'),(j*330,i*280))
S.save('r/gt.png')
