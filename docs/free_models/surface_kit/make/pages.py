import subprocess,os,time,json,re,html
os.makedirs('pg',exist_ok=True); cat={}
for l in open('../urls'):
    m=re.match(r'https://grab3d.com/models/([a-z-]+)/([a-z0-9-]+)/$',l.strip())
    if m: cat[m[2]]=m[1]
R=[];seen=set()
for l in open('sel.txt'):
    g,*N=l.split()
    for n in N:
        if n in seen or n not in cat: print('skip',n); continue
        seen.add(n); f=f'pg/{n}.html'; u=f'https://grab3d.com/models/{cat[n]}/{n}/'
        for k in range(3):
            if os.path.exists(f): break
            if subprocess.run(['curl','-sfS','-m','40','-o',f,u]).returncode==0: time.sleep(.3)
            else: time.sleep(3)
        s=html.unescape(open(f).read()); t=re.sub(r'(?s)<(script|style)[^>]*>.*?</\1>','',s); t=re.sub(r'<[^>]+>','\n',t); t=re.sub(r'\s*\n\s*','\n',t)
        dl={}
        for m in re.finditer(r'\{"v":"([^"]+)","q":"([^"]+)","f":"glb","u":"([^"]+)","s":"([^"]+)"\}',s): dl.setdefault((m[1]+'/'+m[2]),(m[3],m[4]))
        ab=re.search(r'About this model\n(.*?)\nGood for',t,re.S)
        cc='creativecommons.org/publicdomain/zero/1.0' in s and '$0 · CC0' in t
        R.append(dict(g=g,n=n,u=u,dl=dl,cc0=cc,about=ab[1] if ab else ''))
json.dump(R,open('sel.json','w'),indent=0)
print(len(R),'not cc0:',[r['n'] for r in R if not r['cc0']],'no dl:',[r['n'] for r in R if not r['dl']])
def mb(s): v,u=s.split(); v=float(v.replace(',','')); return v/1024 if u=='KB' else v
for g in sorted({r['g'] for r in R}): print(g,len([r for r in R if r['g']==g]),round(sum(mb(r['dl'].get('static/full',list(r['dl'].values() or [('','0 MB')])[0])[1]) for r in R if r['g']==g)),'MB')
for n in ('cow','farmer'): print([ (r['dl'],r['about'][:500]) for r in R if r['n']==n])
