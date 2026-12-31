import sys,json,os,subprocess; sys.path.insert(0,'.')
WAIT=set()
import retex,specs,auto
from concurrent.futures import ProcessPoolExecutor
reg=json.load(open('reg.json'))
KEEP=set('traffic-sign-set concrete-barrier jersey-barrier road-barrier traffic-cone traffic-barrel traffic-light stop-sign street-name-sign speed-bump street-light utility-pole utility-cabinet bus-stop-shelter park-bench dumpster trash-can mailbox notice-board chain-link-fence metal-fence metal-railing brick-wall bollard flag-pole street-planter manhole-cover storm-drain wall-ac-unit guard-rail wooden-pallet sandbags shipping-container-proz barbed-wire-fence railway-crossing-signal construction-barrier billboard'.split())
def one(a):
    n,g,t=a
    if n in KEEP: return n,'keep'
    if n in WAIT: return n,'wait'
    try:
        s=(auto.building if ((g[:2] in('01','02','03') and n not in THING) or n in BUILD) else auto.car if (g[:2] in('06','07') and n not in NOCAR) else auto.thing)(n); h=specs.S.get(n,{}); 
        if h.get('only') or n in SAMPLE: s=dict(h)
        else: s.update(h)
        s['plants']=(g[:2] in('01','02','03') and n not in THING) or n in BUILD or n in('parking-lot','city-park','rusty-water-tower','construction-site')
        retex.run(n,s); nt=max(1200,min(8000,int(t*.25))); ft=max(250,min(2000,int(t*.06)))
        r=subprocess.run(['node','node/lod.mjs',f'out/{n}.glb',f'lod/{n}.glb',f'lod/{n}_far.glb',str(nt),str(ft)],capture_output=True,text=True); 
        if r.returncode: return n,'lod '+r.stderr[-200:]
        json.dump(json.loads(r.stdout),open(f'lod/{n}.json','w')); return n,'ok'
    except Exception as e: return n,repr(e)[:200]
SAMPLE=set('gas-station mudbrick-house warehouse apartment-building dump-truck tanker-truck fuel-tank milk-can barn feed-trough truck-trailer automatic-gear-selector'.split())
NOCAR=set('farm-trailer hay-wagon utility-trailer horse-cart bicycle boxcar flatcar hopper-car tank-car freight-container-car cargo-ship fishing-boat rusty-car-overgrown forklift diesel-locomotive shipping-container-proz'.split())
BUILD=set('horse-stable chicken-coop corn-crib garden-shed windmill watermill outhouse gold-mine-building site-office factory power-plant skyscraper-under-construction greenhouse village-well lighthouse lighthouse-small signal-box tunnel-entrance tunnel-portal bridge stone-bridge railway-bridge pedestrian-bridge'.split())
THING=set('fuel-pump gas-pump air-pump-station ev-charging-station fuel-tank roller-shutter-door roller-door market-stall fish-market-stall farm-stand bazaar-awning-stall street-snack-cart market-cart parking-lot desert-nomad-tent loading-dock newsstand-kiosk warehouse-interior car-workshop'.split())
if __name__=='__main__':
    sel=sys.argv[1:]; L=[(m,g,t) for n,g,m,t,mb in reg if g[:2] in sel or m in sel]
    with ProcessPoolExecutor(os.cpu_count() or 4) as e: R=list(e.map(one,L))
    print(len(R),[r for r in R if r[1] not in('ok','keep','wait')])
    open('/tmp/l.txt','w').write('\n'.join(f"/root/g3/lod/{n}.glb|/root/g3/out/{n}_shade.png|.25|/root/g3/con/{n}.jpg|35|16|.78" if n not in KEEP else f"/root/g3/glb/{n}.glb|-|0|/root/g3/con/{n}.jpg|35|16|.78" for n,g,t in L)+'\n')
