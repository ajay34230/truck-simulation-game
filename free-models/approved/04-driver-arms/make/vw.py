import subprocess,os,sys
from PIL import Image
# list of (mode, env, view)
Vw={'d':None,'dz':'((C.x,.37,1.30),(C.x-.34,-.05,.68),48)','w':"((C.x,.10,1.16),(C.x-.23,-.12,.79),42)",'s':"((C.x-.62,-.38,.98),(C.x-.22,-.10,.79),45)",'l':"((C.x,.10,1.16),(C.x+.23,-.12,.79),42)",'g':"((-.35,-.38,.92),(.13,-.02,.67),42)",'gt':"((.13,.12,1.12),(.13,-.02,.67),45)",'h':"((C.x+.35,.0,1.1),(C.x,-.1,.8),42)"}
L=eval(sys.argv[1]); w,h,s=[int(x) for x in (sys.argv[3:6] or (400,280,4))]
for k in range(0,len(L),4):
    P=[subprocess.Popen(['python3','scene.py',m,f'r/z{k+i}.png',str(w),str(h),str(s)]+([Vw[v]] if Vw[v] else []),env=dict(os.environ,**{a:str(b) for a,b in e.items()}),stdout=open(f'r/z{k+i}.txt','w'),stderr=subprocess.STDOUT) for i,(m,e,v) in enumerate(L[k:k+4])]; [p.wait() for p in P]
c=int(sys.argv[6]) if len(sys.argv)>6 else 3; S=Image.new('RGB',(c*w,-(-len(L)//c)*h))
for i in range(len(L)): S.paste(Image.open(f'r/z{i}.png'),(i%c*w,i//c*h))
S.save(sys.argv[2])
