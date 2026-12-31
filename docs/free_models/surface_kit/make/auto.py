import numpy as np,hashlib
import pal,retex
from retex import family,FAM,FI
from layers import ID
W=[(182,166,134),(160,116,88),(172,150,110),(154,130,120),(184,178,162),(142,148,148),(142,150,134),(168,138,104),(148,102,82),(176,158,138)]  # wall washes seen on real houses
PA=dict(coral=[(132,48,38),(116,42,36),(146,66,46)],peach=[(186,98,42),(168,104,60)],butter=[(186,142,58),(176,148,88)],green=[(66,92,70),(80,96,72),(58,80,64)],teal=[(56,94,96),(70,102,98)],sky=[(62,88,114),(76,96,112),(50,72,98)],lilac=[(84,84,108),(104,98,112)],pink=[(148,100,92),(136,90,84)],leafc=[(74,92,40)])
TILE=[(142,74,48),(128,70,50),(118,84,66)]
def pick(n,k,l): return l[int(hashlib.md5((n+k).encode()).hexdigest(),16)%len(l)]
def stats(n):
    j,b=pal.load(f'glb/{n}.glb'); o={}
    for m in j['meshes']:
        for p in m['primitives']:
            q=j['materials'][p['material']].get('pbrMetallicRoughness',{})
            P=pal.acc(j,b,p['attributes']['POSITION']); I=pal.acc(j,b,p['indices']).reshape(-1,3).astype(int)
            if 'baseColorTexture' not in q:
                c=np.array(q.get('baseColorFactor',[1,1,1,1])[:3])**(1/2.2)*255; f=np.full(len(I),family(c[None],np.array([q.get('roughnessFactor',1)*255]),np.array([q.get('metallicFactor',1)*255]))[0])
            else:
             U=pal.acc(j,b,p['attributes']['TEXCOORD_0'])%1.0000001
             C=np.asarray(pal.img(j,b,q['baseColorTexture']['index']).resize((512,512),4)); R=np.asarray(pal.img(j,b,q['metallicRoughnessTexture']['index']).resize((512,512),4)) if 'metallicRoughnessTexture' in q else np.full(C.shape,(0,150,0))
             f=retex.vote(family(C,R[...,1].astype(int),R[...,2].astype(int)),U[I],512)
            e=np.cross(P[I[:,1]]-P[I[:,0]],P[I[:,2]]-P[I[:,0]]); a=np.linalg.norm(e,axis=1)/2; ny=e[:,1]/(2*a+1e-12)
            for k in np.unique(f):
                s=f==k; z=o.setdefault(FAM[k],np.zeros(5)); z+= [a[s&(abs(ny)<.25)].sum(),a[s&(ny>.25)&(ny<.985)].sum(),a[s&(ny>=.985)].sum(),(s&(ny>.25)&(ny<.985)).sum(),a[s].sum()]
    return o
COL=('coral','peach','butter','green','teal','sky','lilac','pink')
def building(n):
    o=stats(n); T=sum(z[4] for z in o.values()); s=dict(wear=.4,dust=.3)
    for k in COL: s[k]=('paint',pick(n,k,PA[k]))
    s['cream']=('plaster',pick(n,'c',[(196,184,158),(188,172,140)])); s['white']=('paint',(192,189,180)); s['grey']=('concrete',(134,130,121)); s['wood']=('wood',(126,94,66)); s['mudc']=('plaster',(176,146,112)); s['charcoal']=('paint',(46,47,50)); s['darkwood']=('wood',(84,62,46))
    walls=sorted([k for k in COL+('white','mudc') if k in o and o[k][0]>.025*T],key=lambda k:-o[k][0])
    for i,k in enumerate(walls):
        s[k+'_wall']=('plaster',(200,195,182) if k=='white' else pick(n,k+'w',W) if k not in('sky','green','teal') else pick(n,k+'w',[(126,140,146),(138,148,134),(150,154,144)]))
    # roof: colour with most sloped area
    r=[k for k in o if k!='glass' and o[k][1]>.035*T and o[k][1]>.4*o[k][0]]
    for k in r:
        small=o[k][1]/max(o[k][3],1)<.05
        if k in('coral','peach','wood','mudc','darkwood'): c=('plaster',pick(n,'t',TILE)) if small else ('claytile',(138,78,52))
        elif k in('charcoal','grey','lilac'): c=('paint',(70,72,76)) if small else ('slate',(98,99,102))
        elif k in('white','cream'): c=('concrete',(150,146,136))
        elif k=='butter': c=('thatch',(170,142,92)) if small else ('claytile',(150,96,62))
        else: c=('sheet',{'sky':(92,104,114),'green':(74,86,76),'teal':(80,98,98)}.get(k,(120,98,92)))
        s[k+'_roof']=c; s[k]=(('paint' if c[0] in('claytile','slate') else c[0]),c[1])
    if o.get('white',[0]*5)[2]>.05*T: s['white_top']=('concrete',(146,142,133))
    if o.get('cream',[0]*5)[2]>.05*T: s['cream_top']=('concrete',(150,142,126))
    return s
def thing(n):
    s=dict(wear=.6,dust=.2)
    for k in COL: s[k]=('paint',pick(n,k,PA[k]))
    s['white']=('paint',(196,193,184)); s['cream']=('paint',(190,180,158)); s['grey']=('steel',(146,143,136)); s['metal']=('steel',(158,156,150)); s['wood']=('wood',(140,104,72)); s['mudc']=('wood',(156,140,118)); s['charcoal']=('paint',(44,45,48))
    return s

CAR=dict(coral=[(150,24,20),(120,20,24)],peach=[(196,84,24),(170,70,30)],butter=[(214,158,28),(206,176,96)],green=[(34,66,48),(70,88,74)],teal=[(30,74,84),(50,84,88)],sky=[(34,62,112),(58,84,116)],lilac=[(142,146,152),(98,102,112)],pink=[(120,40,48)],leafc=[(74,92,40)])
def car(n):
    s=dict(wear=.0,dust=.3)
    for k in COL: s[k]=('gloss',pick(n,k,CAR[k]))
    s['white']=('gloss',(212,211,206)); s['cream']=('gloss',(206,198,176)); s['grey']=('plastic',(88,89,90)); s['metal']=('brushed',(184,185,184)); s['charcoal']=('plastic',(34,35,37)); s['wood']=('leather',(104,70,48)); s['darkwood']=('leather',(66,46,36)); s['mudc']=('cloth',(150,134,112)); s['glass']=('glass',(24,30,34))
    s['names']={'bumper|grille_metal|trim_metal|trim_chrome':('brushed',(188,189,188)),'headlight|head_light|lamp_glass':('glass',(222,222,214)),'tail|brake_light':('glass',(150,20,16))}
    return s
