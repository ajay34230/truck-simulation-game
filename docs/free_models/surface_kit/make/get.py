import json,os,subprocess,time,struct
from concurrent.futures import ThreadPoolExecutor
R=json.load(open('sel.json')); os.makedirs('glb',exist_ok=True)
def ok(f):
    try: d=open(f,'rb'); h=d.read(12); return h[:4]==b'glTF' and struct.unpack('<I',h[8:12])[0]==os.path.getsize(f)
    except: return False
def one(r):
    d=r['dl']; k=('rigged/light' if 'rigged/light' in d else 'rigged/full' if 'rigged/full' in d else 'static/light' if 'static/light' in d else 'static/full') if r['g'][:2] in('11','12') else ('static/full' if 'static/full' in d else list(d)[0])
    f=f"glb/{r['n']}.glb"
    for i in range(4):
        if ok(f): break
        subprocess.run(['curl','-sS','-m','120','-o',f,'https://grab3d.com'+d[k][0]],stderr=subprocess.DEVNULL); time.sleep(.4+2*i)
    return r['n'],k,ok(f)
with ThreadPoolExecutor(3) as e: X=list(e.map(one,sorted(R,key=lambda r:r['g'][:2] in('11','12'))))
json.dump(X,open('got.json','w')); print(len(X),'bad',[x for x in X if not x[2]])
