import sys,json; sys.path.insert(0,'.'); from PIL import Image,ImageDraw,ImageFont; import pal
F=lambda s: ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',s)
G={'1-your-models-and-trucks':[('truck-trailer','Trailer (yours)'),('automatic-gear-selector','Gear selector (yours)'),('tanker-truck','Tanker truck'),('dump-truck','Tipper truck')],
'2-buildings':[('mudbrick-house','Village mud house'),('apartment-building','City flats'),('gas-station','Fuel station'),('warehouse','Warehouse')],
'3-farm-and-goods':[('barn','Barn'),('feed-trough','Fodder rack'),('milk-can','Milk cans'),('fuel-tank','Fuel tank')]}
D='/mnt/project-files/truck-game/screenshots/v0.8-realism/'
def cnt(f):
    j,b=pal.load(f); P=[p for m in j['meshes'] for p in m['primitives']]; return len(P),sum(j['accessors'][p['indices']]['count']//3 for p in P)
w,h=800,500; T={}
for g,L in G.items():
    im=Image.new('RGB',(2*w,len(L)*h)); d=ImageDraw.Draw(im)
    for i,(n,t) in enumerate(L):
        a,b=cnt(f'glb/{n}.glb'),cnt(f'out/{n}.glb'); T[n]=(a,b)
        for s,k in enumerate('ab'):
            im.paste(Image.open(f'shots/{n}_{k}.jpg').resize((w,h),3),(s*w,i*h)); x='Original' if k=='a' else 'New surfaces'
            q=f'{t}: {x}'; tw=d.textlength(q,font=F(24)); d.rectangle((s*w,i*h,s*w+tw+24,i*h+40),fill='#111'); d.text((s*w+12,i*h+6),q,font=F(24),fill='white')
        d.line((0,i*h,2*w,i*h),fill='white',width=3)
    d.line((w,0,w,len(L)*h),fill='white',width=3); im.save(f'{D}model-surfaces-{g}.jpg',quality=88); im.resize((w,len(L)*h//2)).save(f'/tmp/f{g[0]}.jpg')
json.dump(T,open('cnt.json','w')); print(T)
