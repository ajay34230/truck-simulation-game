import json,re,os,sys; os.chdir('/root/g3'); sys.path.insert(0,'.'); import batch
T='/mnt/project-files/truck-game/free-assets/grab3d'; G={d[:2]:d for d in os.listdir(T) if re.match(r'\d\d-',d)}; R={r[0]:r for r in batch.reg}; OKG=set(sys.argv[1].split(','))
o=[]
for l in open(T+'/INDEX.md').read().split('\n'):
    if l.startswith('| No.'): l='| No. | Model | Triangles | File | Page | Surfaces | Approved | Phone triangles, near / far |'
    elif l.startswith('|---') and l.count('|')<12: l='|---|---|---|---|---|---|---|---|'
    m=re.match(r'\| (\d+) \|',l)
    if m:
        r=R[int(m[1])]; c=[x.strip() for x in l.strip('|').split('|')][:7]; j=json.load(open(f'{T}/textured/{G[r[1][:2]]}/{r[2]}.json')); t=j['triangles']
        c[5]='own pictures' if j['material']!='surface kit' else 'surface kit'; c[6]='yes, 31 Dec 2026' if r[1][:2] in OKG else 'not yet'; c.append(f"{t['near']:,} / {t['far']:,}"); l='| '+' | '.join(c)+' |'
    o.append(l)
s='\n'.join(o); a=s.index('Nothing here is in the game yet.'); b=s.index('## Houses')
s=s[:a]+f'''Nothing here is in the game yet. The owner approved groups {", ".join(sorted(OKG))} (all numbers) on 31 December 2026; the other groups wait for his look at the new pictures.

| Folder | Holds |
|---|---|
| `01-houses` to `13-plants-and-rocks` | the original downloads, unchanged |
| `textured/` | light phone copies with the new surfaces: `NAME.glb` for near, `NAME_far.glb` for far, `NAME_shade.png`, `NAME.json` (triangles, dust, places for plants) |
| `sheets/`, `sheets-new/` | numbered pictures of the originals and of the new look |
| `surface-kit/` | the shared material, how to use it, and the scripts |

"Surface kit" means the shared material from `surface-kit/`. "Own pictures" means the model keeps its own photo pictures, made smaller. People and some animals have bones and movements (run, walk and more). The toy-looking round bushes and trees were taken off houses and yards; `plants` in the JSON file lists where real ones belong (place, height, width in metres).

Still heavy for a phone, use few or none: chain-link-fence, barbed-wire-fence, stop-sign, brick-wall.

'''+s[b:]
open(T+'/INDEX.md','w').write(s)
