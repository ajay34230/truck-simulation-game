import json,subprocess,os,time,zipfile,io
from concurrent.futures import ThreadPoolExecutor
PH='painted_plaster_wall red_brick concrete_wall_008 concrete_floor_worn_001 rough_wood wood_planks bark_brown_02 rusty_metal_02 hessian_230 red_plaster_weathered rough_block_wall leafy_grass metal_plate_02 blue_metal_plate'.split()
AC='Rubber004 Metal032 Metal009 Plastic010 Cardboard004 PaintedMetal006 Asphalt025C'.split()
def g(u,o): return subprocess.run(['curl','-sfSL','-m','90','-o',o,u]).returncode
def ph(n):
    f=f'tx/{n}.json'
    if not os.path.exists(f): g(f'https://api.polyhaven.com/files/{n}',f)
    try: d=json.load(open(f))
    except Exception: return n,'none'
    for k,o in (('Diffuse','c'),('nor_gl','n'),('Rough','r')):
        if k in d and not os.path.exists(f'tx/{n}_{o}.jpg'): g(d[k]['1k']['jpg']['url'],f'tx/{n}_{o}.jpg')
    return n,[os.path.exists(f'tx/{n}_{o}.jpg') for o in 'cnr']
def ac(n):
    z=f'tx/{n}.zip'
    if g(f'https://ambientcg.com/get?file={n}_1K-JPG.zip',z): return n,'fail'
    Z=zipfile.ZipFile(z)
    for k,o in (('Color','c'),('NormalGL','n'),('Roughness','r'),('Metalness','m')):
        for x in Z.namelist():
            if x.endswith(k+'.jpg'): open(f'tx/{n}_{o}.jpg','wb').write(Z.read(x))
    return n,[os.path.exists(f'tx/{n}_{o}.jpg') for o in 'cnrm']
with ThreadPoolExecutor(3) as e: print(list(e.map(ph,PH))+list(e.map(ac,AC)))
