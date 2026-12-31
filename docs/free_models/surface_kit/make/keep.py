import os,sys,subprocess,json; os.chdir('/root/g3'); sys.path.insert(0,'.'); import batch
from concurrent.futures import ThreadPoolExecutor as X
t={r[2]:r[3] for r in batch.reg}
def f(n):
    r=subprocess.run(['node','node/keep.mjs',f'glb/{n}.glb',f'small/{n}.glb',f'small/{n}_far.glb',str(max(1000,min(6000,int(t[n]*.4)))),str(max(200,int(t[n]*.08)))],capture_output=True,text=True)
    if r.returncode: return n,r.stderr[-300:]
    v=json.loads(r.stdout.strip().split("\n")[-1]); json.dump(v,open(f'small/{n}.json','w')); return n,v,os.path.getsize(f'small/{n}.glb')//1000
if __name__=='__main__':
    for r in X(3).map(f,sorted(batch.KEEP)): print(*r)
