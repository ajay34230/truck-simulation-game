P=lambda *c:('paint',c)
S={
'gas-station':dict(coral=('sheet',(150,34,26)),coral_top=('sheet',(130,60,48)),white=('paint',(188,186,178)),grey=('floor',(128,125,118)),cream=('plaster',(190,180,158)),white_top=('concrete',(138,134,124)),butter=P(196,140,30),green=P(40,92,70),names={'trim_white':P(196,194,186)}),
'mudbrick-house':dict(peach=('mud',(190,148,108)),mudc=('mud',(184,142,102)),butter=('thatch',(150,120,74)),cream=('plaster',(188,170,138)),teal=('planks',(52,104,108)),sky=('planks',(44,72,112)),wood=('plaster',(168,104,72)),darkwood=('wood',(112,82,58)),coral=('plaster',(158,92,62)),grey=('concrete',(140,128,110)),white=('plaster',(196,186,166))),
'warehouse':dict(sky=('sheet',(66,96,122)),white=('concrete',(168,164,154)),white_wall=('sheet',(176,176,170)),grey=('floor',(118,115,108)),butter=P(204,150,24),charcoal=P(44,44,46),cream=('plaster',(186,176,156))),
'apartment-building':dict(peach=('plaster',(178,128,92)),cream=('plaster',(190,176,146)),white=('plaster',(198,192,178)),grey=('concrete',(132,128,120)),coral=('brick',(142,86,62)),green=P(56,84,70),wood=('wood',(110,74,48)),names={'flowers|pink':('leaf',(120,60,60)),'mint':('cloth',(58,92,78)),'trim_white':P(196,192,182),'stone':('concrete',(130,124,114))}),
'dump-truck':dict(peach=P(196,92,22),white=('steel',(168,168,166)),grey=('steel',(120,122,124)),charcoal=P(34,34,36),names={'rim|hub|trim_white':('steel',(160,160,156)),'paint_peach':P(120,120,118)},wear=.8,dust=.25),
'tanker-truck':dict(butter=('glass',(232,226,206)),coral=P(150,26,20),pink=P(150,26,20),peach=P(150,26,20),metal=('brushed',(196,199,202)),white=('steel',(190,190,188)),grey=('steel',(130,132,134)),charcoal=P(30,30,32),dust=.2,names={'light|lamp':('glass',(226,222,208)),'rim':('brushed',(180,182,184)),'hubcap':('steel',(120,120,122))},wear=.5),
'fuel-tank':dict(green=P(74,98,74),metal=('steel',(140,144,148)),butter=P(190,136,24),grey=('concrete',(140,136,126)),charcoal=P(36,36,38),wear=.9),
'milk-can':dict(metal=('brushed',(188,192,196)),wood=('wood',(150,116,78)),darkwood=('wood',(110,80,54)),mudc=('wood',(158,150,138)),grey=('wood',(158,150,138)),peach=('wood',(158,122,82))),

'barn':dict(darkwood=('thatch',(190,158,92)),peach=('thatch',(190,158,92)),coral=('planks',(140,52,38)),pink=('planks',(140,52,38)),charcoal=('sheet',(84,88,92)),white=('paint',(196,192,180)),grey=('concrete',(140,134,122)),butter=('thatch',(190,158,92)),wood=('thatch',(190,158,92)),metal=('steel',(130,134,138)),sky=('sheet',(84,88,92)),wear=.5),
'feed-trough':dict(metal=('steel',(146,150,152)),grey=('wood',(158,152,142)),wood=('wood',(140,104,70)),peach=('wood',(150,112,76)),butter=('thatch',(196,164,96)),mudc=('wood',(158,152,142)),darkwood=('wood',(100,74,50))),

'truck-trailer':dict(white=P(204,203,198),grey=('steel',(150,152,154)),cream=P(200,196,184),charcoal=P(36,36,38),darkwood=P(36,36,38),butter=('cloth',(40,72,112)),peach=P(196,192,182),mudc=P(196,192,182),coral=P(150,28,22),names={'trim_white|rim|hub|paint_bau':('steel',(158,158,154)),'light|lamp':('glass',(190,40,30))},wear=.3,dust=.25),
'automatic-gear-selector':dict(sky=('plastic',(40,41,43)),lilac=('plastic',(40,41,43)),charcoal=('plastic',(28,28,30)),metal=('brushed',(176,178,182)),white=('plastic',(210,208,200)),wood=('leather',(92,58,38)),peach=('leather',(92,58,38)),darkwood=('leather',(80,50,34)),grey=('brushed',(170,172,176)),names={'glow':('glass',(96,180,140))},dust=0),

'adobe-house':dict(wood=('mud',(186,140,102)),wood_wall=('mud',(186,140,102)),wood_roof=('mud',(186,140,102)),peach=('mud',(186,140,102)),mudc=('mud',(186,140,102))),
'mudbrick-courtyard-wall':dict(wood=('mud',(182,142,104)),wood_wall=('mud',(182,142,104)),peach=('mud',(182,142,104)),mudc=('mud',(182,142,104)),mudc_wall=('mud',(182,142,104)),coral=('brick',(150,92,64)),coral_wall=('brick',(150,92,64))),
'mudbrick-granary':dict(wood=('mud',(178,136,98)),wood_roof=('mud',(178,136,98)),peach=('mud',(178,136,98)),mudc=('mud',(178,136,98)),mudc_wall=('mud',(178,136,98))),
'container-home':dict(coral=('sheet',(132,48,36)),coral_wall=('sheet',(132,48,36)),sky=('sheet',(56,84,112)),sky_wall=('sheet',(56,84,112))),
'log-cabin':dict(green_roof=('sheet',(74,88,76))),
'stone-house':dict(grey_wall=('stone',(142,134,118)),grey=('stone',(142,134,118)),sky_roof=('slate',(104,108,114))),

'brownstone-house':{k+w:('brick',(122,84,66)) for k in('sky','lilac','darkwood','wood','peach','coral') for w in('','_wall')}|dict(sky=('sheet',(80,84,88)),lilac=('sheet',(80,84,88)),wood=('wood',(104,72,50)),coral=P(96,42,34)),
'walk-up-apartment':{k+w:('brick',(134,86,66)) for k in('peach','coral','pink') for w in('','_wall')}|dict(sky=P(70,76,80),sky_wall=('brick',(134,86,66)),lilac=P(70,76,80)),
'townhouse':{k+'_wall':('brick',(140,88,68)) for k in('peach','coral','pink','lilac')},
'straw-hut':dict(butter=('thatch',(176,144,90)),butter_roof=('thatch',(176,144,90)),coral=('mud',(150,100,72)),coral_wall=('mud',(150,100,72))),
'thatched-cottage':dict(butter=('thatch',(164,136,92)),butter_roof=('thatch',(164,136,92)),coral=('brick',(142,86,64)),coral_wall=('brick',(142,86,64))),
'stilt-house':dict(butter=('thatch',(168,138,88)),butter_roof=('thatch',(168,138,88)),sky_top=('glass',(66,92,92))),
'overgrown-abandoned-house':dict(green=('leaf',(78,96,48)),green_wall=('leaf',(78,96,48)),green_roof=('leaf',(78,96,48)),wear=.9),
'desert-nomad-tent':dict(peach=('cloth',(168,116,76)),coral=('cloth',(132,66,52)),white=('cloth',(200,192,174)),sky=('cloth',(72,92,110)),teal=('cloth',(70,104,104)),wood=('cloth',(168,116,76)),butter=('cloth',(180,150,94))),
'snowy-cabin':dict(white_roof=('plaster',(232,236,240)),white_top=('plaster',(232,236,240)),coral_wall=('planks',(128,48,38)),coral=('planks',(128,48,38))),
'alpine-hut':dict(white_roof=('plaster',(232,236,240)),white_top=('plaster',(232,236,240))),
'farmhouse':dict(coral=('planks',(128,50,40)),coral_wall=('planks',(128,50,40))),
'fishing-hut':dict(grey_wall=('planks',(140,138,130)),white_wall=('planks',(168,164,152))),
'colonial-house':dict(sky_roof=('slate',(96,102,108))),'mansion':dict(sky_roof=('slate',(96,102,108))),'duplex-house':dict(sky_roof=('slate',(96,102,108))),

'warehouse-interior':dict(peach=('card',(172,132,90)),coral=('card',(172,132,90)),grey=('floor',(124,120,112)),white=('plaster',(188,184,172))),
'car-workshop':dict(grey=('floor',(122,118,110)),sky=('plaster',(150,158,160))),
'loading-dock':dict(grey=('concrete',(142,138,128))),
'roller-shutter-door':dict(wear=.25,dust=.3),
'parking-garage':dict(sky=('concrete',(150,146,136)),sky_wall=('concrete',(150,146,136)),teal=('concrete',(150,146,136))),
'parking-lot':dict(green=('leaf',(72,92,42)),green_top=('leaf',(86,104,54)),grey=('concrete',(140,136,126)),charcoal=('asphalt',(70,70,70))),
'bus-station':dict(green=('leaf',(72,92,42)),charcoal=('asphalt',(70,70,70))),
}
S.update({n:dict(coral=('brick',(142,86,66)),coral_wall=('brick',(142,86,66)),peach_wall=('brick',(150,96,72))) for n in('university-building','convenience-store','fire-station-building','train-depot','corner-shop')})
PLANK=lambda c:('planks',c)
STONE=('stone',(150,143,128)); SHEET=('sheet',(156,160,160)); LEAF=('leaf',(88,98,60)); HAY=('thatch',(192,162,98)); SACK=('cloth',(188,170,136)); CARD=('card',(172,132,90))
def A(n,**k): S.setdefault(n,{}).update(k)
def both(k,v): return {k:v,k+'_wall':v}
A('horse-stable',**both('coral',PLANK((128,50,40))),**both('butter',PLANK((168,140,92))))
A('chicken-coop',**both('butter',PLANK((176,142,82))),grey=PLANK((132,126,114)))
A('garden-shed',**both('green',PLANK((84,102,78))),**both('butter',PLANK((168,138,86))))
A('outhouse',**both('peach',PLANK((146,104,70))),**both('green',PLANK((84,102,78))),**both('coral',PLANK((130,62,46))))
for n in('grain-bin','silo'): A(n,metal=SHEET,grey=SHEET,coral=P(136,56,42),dust=.3)
A('corn-crib',metal=SHEET,grey=('wood',(146,140,128)),butter=('wood',(168,140,92)),**{'metal_roof':SHEET,'grey_roof':SHEET})
A('watermill',grey=STONE,**{'grey_wall':STONE})
A('village-well',grey=STONE,**{'grey_wall':STONE,'grey_top':STONE,'metal':STONE})
A('stone-blocks-stack',grey=('concrete',(150,144,132)),metal=('concrete',(150,144,132)),charcoal=('concrete',(120,116,108)),mudc=('concrete',(156,148,134)))
A('stone-wall',only=1,grey=('concrete',(150,145,134)),white=('concrete',(164,158,146)),cream=('concrete',(158,148,128)),mudc=('concrete',(142,128,108)),green=LEAF,sky=('concrete',(130,130,126)),dust=.35)
A('quarry',grey=('rock',(160,150,132)),cream=('rock',(170,158,136)),green=LEAF,wood=('mud',(130,98,70)),charcoal=('concrete',(96,94,90)),metal=('rock',(160,150,132)))
A('mine-entrance',peach=('mud',(172,116,82)),coral=('mud',(150,92,66)),cream=('mud',(188,160,128)),mudc=('mud',(178,142,108)),butter=('mud',(182,146,100)))
A('gold-mine-building',green=LEAF,**{'green_top':LEAF,'green_wall':LEAF},grey=('concrete',(120,117,110)))
A('cooling-tower',grey=('concrete',(162,158,148)),metal=('concrete',(162,158,148)),white=('concrete',(170,166,156)),cream=('concrete',(162,156,142)),mudc=('concrete',(162,156,142)),green=P(120,134,122),teal=P(120,134,128))
for n in('hay-bale','hay-bale-stack'): A(n,butter=HAY,peach=HAY,mudc=HAY,wood=HAY,cream=HAY)
for n in('feed-sack','seed-sack-trio'): A(n,butter=SACK,cream=SACK,white=SACK,mudc=SACK,peach=SACK,wood=SACK,coral=('cloth',(134,62,48)),grey=SACK,green=('cloth',(78,98,68)))
A('cement-bags',white=('card',(196,192,182)),cream=('card',(196,192,182)),grey=('card',(180,176,166)),coral=('card',(150,72,50)),peach=('card',(150,72,50)),wear=0)
A('scarecrow',lilac=('cloth',(92,86,104)),butter=HAY,peach=('cloth',(170,110,72)),coral=('cloth',(150,80,54)),white=SACK,cream=SACK,green=LEAF,charcoal=('cloth',(60,56,54)))
A('bamboo-fence-segment',butter=('wood',(182,156,104)),peach=('wood',(170,134,86)),wood=('wood',(170,138,88)),green=('wood',(142,138,88)),mudc=('wood',(182,156,104)))
A('beehive',butter=PLANK((176,150,98)),white=PLANK((184,180,168)),cream=PLANK((184,176,158)),grey=PLANK((150,146,136)))
A('clay-water-jar-set',wood=('plaster',(168,106,74)),peach=('plaster',(174,114,80)),coral=('plaster',(156,92,66)),mudc=('plaster',(182,142,106)),darkwood=('wood',(104,76,54)),dust=.3)
A('picket-fence',white=PLANK((190,187,178)),grey=PLANK((160,156,146)))
A('conveyor-belt',peach=CARD,coral=CARD)
A('scaffolding',peach=PLANK((160,124,84)),coral=PLANK((160,124,84)))
A('power-line-tower',teal=SHEET,green=SHEET,sky=SHEET)
A('electrical-transformer',grey=('concrete',(146,142,132)),metal=('steel',(140,144,146)))
A('stadium'); A('factory',grey=('floor',(126,122,114)),**{'grey_top':('floor',(126,122,114))})
A('factory-liquid-tank-pair',grey=('concrete',(140,136,126)),wear=.35); A('factory-material-silo',wear=.35); A('blast-furnace',grey=('concrete',(130,126,118)),wear=.8)
A('portable-toilet',wear=.1); A('watermill',**both('peach',PLANK((140,104,72))))
A('harvest-hand-cart',coral=PLANK((132,54,42)),white=PLANK((184,178,164)),cream=PLANK((184,178,164)))
A('construction-site',grey=('floor',(126,120,110)),mudc=('mud',(160,128,96)),peach=('mud',(160,124,90)),green=P(74,98,80))

BARK=('bark',(112,88,64)); CONC=('concrete',(150,146,136)); ROPE=('cloth',(176,150,104)); ROCK=('rock',(142,136,124)); BRICK=('brick',(142,88,66)); SAND=('mud',(176,128,88))
# road and street
A('tunnel-entrance',**both('lilac',CONC),**both('pink',CONC),**both('white',CONC),green=LEAF,green_wall=LEAF,green_roof=LEAF,green_top=LEAF,charcoal=('asphalt',(70,70,70)),lilac_roof=CONC,pink_roof=CONC)
A('tunnel-portal',grey=STONE,grey_wall=STONE,**both('cream',('concrete',(166,156,136))),**both('butter',('concrete',(166,156,136))),green=LEAF,green_top=LEAF,green_roof=LEAF,green_wall=LEAF,charcoal=('stone',(84,80,74)))
A('stone-bridge',**both('grey',STONE),grey_top=STONE,**both('charcoal',STONE),**both('metal',STONE),metal_top=STONE,**both('lilac',STONE))
A('bridge',**both('grey',STONE),**both('white',STONE),**both('cream',STONE),green=LEAF)
A('railway-bridge',grey=STONE,**both('white',STONE),**both('cream',STONE),lilac=('stone',(128,120,110)),pink=('stone',(128,120,110)),wood=('wood',(104,80,60)),**{'green_wall':P(76,96,84),'teal_wall':P(76,96,84)},green=P(76,96,84),teal=P(76,96,84),wear=.7)
A('pedestrian-bridge',green=LEAF,green_top=LEAF,charcoal=('asphalt',(70,70,70)),sky=P(66,92,116),sky_wall=P(66,92,116))
A('signal-box',**both('teal',PLANK((92,112,96))),**both('green',PLANK((92,112,96))),grey=BRICK,grey_wall=BRICK)
A('lighthouse',green=LEAF); A('lighthouse-small',**both('peach',('plaster',(150,58,44))),**both('coral',('plaster',(150,58,44))))
A('wooden-pier',wood=('wood',(142,120,94)),darkwood=('wood',(104,84,66)))
A('city-park',green=LEAF,teal=LEAF,peach=LEAF,coral=('claytile',(138,70,48)),coral_top=LEAF,white=P(186,184,174),wood=('bark',(110,86,64)),grey=('concrete',(140,136,126)))
A('fountain',teal=('concrete',(150,146,136)),grey=('concrete',(132,128,120)),charcoal=('concrete',(120,116,108)),cream=('concrete',(170,162,144)),sky=('glass',(96,120,122)),metal=('concrete',(150,146,136)),green=('concrete',(150,146,136)),white=('concrete',(170,162,144)))
A('traffic-cone-stack',sky=('rubber',(44,44,46)),coral=('plastic',(188,72,30)),peach=('plastic',(188,72,30)),white=('plastic',(206,204,196)),cream=('plastic',(206,204,196)),wear=0,dust=.35)
A('traffic-light-portable',butter=P(196,146,40),wear=.4); A('level-crossing-gate',wear=.35); A('highway-billboard-blank',cream=('plastic',(204,202,194)),white=('plastic',(204,202,194)),wear=.3)
A('police-barrier-fence',sky=P(52,74,110)); A('highway-guardrail',lilac=('steel',(160,158,152)),sky=('steel',(160,158,152)),green=('steel',(120,120,114)))
A('windsock',peach=('cloth',(206,98,40)),coral=('cloth',(206,98,40)),white=('cloth',(206,202,192)),wear=0)
A('atm',wear=.15); A('vending-machine-snack',wear=.2)
# goods
A('cardboard-box-stack',**{k:CARD for k in('wood','peach','mudc','darkwood','coral','butter')}); A('factory-product-box-set',peach=CARD,coral=CARD,wood=CARD,mudc=CARD,butter=CARD)
A('factory-pallet-loaded',**{k:CARD for k in('peach','coral','butter')},sky=('plastic',(58,78,104)),wood=PLANK((160,130,92)),darkwood=PLANK((130,100,70)),white=('card',(206,202,192)),cream=('card',(206,202,192)))
A('metal-barrel',sky=P(44,78,122)); A('gas-cylinder',peach=P(150,44,34),wear=.4)
A('harvest-crate-stack',**{k:('wood',(168,134,92)) for k in('butter','green','sky','teal')},coral=('plastic',(150,54,36)),peach=('plastic',(186,96,40)),wear=.3,dust=.15)
A('supply-crate-stack',**{k:('wood',(162,126,84)) for k in('butter','sky','peach')},coral=('wood',(146,104,68)),green=LEAF,teal=LEAF,white=SACK,cream=SACK)
A('coal-pile',only=1,**{k:('rock',(46,45,44)) for k in('charcoal','grey','metal','lilac','sky','white','darkwood')},dust=.12)
A('scrap-metal-pile',grey=('rust',(140,100,76)),wear=1)
A('stone-block-pile',**{k:('concrete',(156,148,132)) for k in('grey','metal','lilac','sky','charcoal')},wood=PLANK((150,118,80)))
A('metal-ingot-stack',metal=('brushed',(196,196,192)),grey=('brushed',(196,196,192)),lilac=('brushed',(196,196,192)),wear=0,dust=.05)
for n in('wood-log-bundle','wood-planks-bundle'): A(n,butter=ROPE,cream=ROPE)
A('wood-log-bundle',darkwood=BARK); A('lumber-log-pile',darkwood=BARK); A('firewood-pile',darkwood=BARK,butter=('wood',(186,152,104)),peach=('wood',(176,136,90)))
A('rope-coil',**{k:ROPE for k in('butter','peach','coral','cream','wood','mudc')},wear=0,dust=.3)
A('bucket',grey=('sheet',(160,158,152)) ,metal=('steel',(164,162,156)))
A('desert-caravan-crates',peach=('cloth',(158,96,66)),coral=('cloth',(134,62,48)),teal=('cloth',(74,102,100)),green=('cloth',(84,98,74)),white=SACK,cream=SACK,sky=('cloth',(66,84,106)),wear=.2)
A('tarp-shelter',sky=('cloth',(44,78,122)),teal=('cloth',(44,78,122)),butter=ROPE,wear=0)
A('factory-raw-material-crates',sky=('rock',(118,112,104)),lilac=('rock',(118,112,104)),metal=('steel',(140,138,132)),teal=PLANK((92,112,98)),green=PLANK((92,112,98)))
A('cable-spool',teal=PLANK((160,126,84)),green=PLANK((160,126,84)))
# plants and rocks
GR=('leaf',(98,112,62)); STRAW=('leaf',(178,150,88)); SOIL=('mud',(124,88,60))
for n in('grass-clump','rice-crop-growth','wheat-crop-stages','sugarcane-crop-growth','corn-plant','cotton-crop-growth','sunflower','hedge-row','bamboo-grove-cluster','date-palm-tree','tumbleweed'):
    A(n,green=GR,teal=GR,leafc=GR,butter=STRAW,cream=STRAW,mudc=SOIL,peach=SOIL,coral=SOIL,wood=SOIL,darkwood=SOIL,charcoal=SOIL,wear=0,dust=.12)
A('sunflower',butter=('leaf',(214,160,34)),peach=('leaf',(206,140,30)),wood=('mud',(92,62,40)),darkwood=('mud',(80,54,36)))
A('hedge-row',green=('leaf',(76,86,50)),teal=('leaf',(76,86,50))); A('bamboo-grove-cluster',butter=('wood',(150,146,84)),peach=GR)
A('sugarcane-crop-growth',lilac=('wood',(130,96,78))); A('cotton-crop-growth',white=('cloth',(222,218,206)),cream=('cloth',(222,218,206)))
A('date-palm-tree',wood=BARK,darkwood=BARK,mudc=BARK,cream=BARK,butter=SAND,white=BARK,grey=BARK)
A('tumbleweed',**{k:('wood',(160,128,86)) for k in('butter','peach','wood','darkwood','grey','lilac','mudc','cream','metal')})
for n in('dead-tree','tree-stump','fallen-log'): A(n,**{k:BARK for k in('wood','darkwood','grey')},peach=('wood',(168,130,88)),butter=('wood',(176,140,96)),green=LEAF,teal=LEAF)
for n in('boulder-rock-set','small-rock-set','cliff-face'): A(n,**{k:ROCK for k in('grey','metal','lilac','sky','charcoal','white','cream','butter')},green=LEAF,teal=LEAF,mudc=('rock',(150,134,110)),peach=('rock',(150,134,110)),wear=0,dust=.35)
A('desert-rock-arch',coral=('mud',(150,86,58)),peach=('mud',(172,112,74)),butter=('mud',(196,156,108)),cream=('mud',(196,156,108)),wood=('mud',(150,92,62)),mudc=('mud',(180,132,90)),green=LEAF,teal=LEAF,wear=0)

for n in('bus-station','city-park','parking-lot'): pass
S['university-building'].update(peach=('brick',(150,96,72)))
A('gold-mine-building',grey=('rock',(140,134,122)))
A('beehive',butter=('wood',(176,150,98)),white=('wood',(184,180,168)),cream=('wood',(184,176,158)),grey=('wood',(150,146,136)))
S['walk-up-apartment'].update({k+w:('brick',(134,86,66)) for k in('butter','cream','green','mudc','teal') for w in('_wall',)})
A('lighthouse',**both('coral',('plaster',(158,52,40))),**both('pink',('plaster',(158,52,40))),**both('lilac',('plaster',(158,52,40))))

DP=('plastic',(40,41,44)); DG=('plastic',(58,59,62)); RUB=('rubber',(36,36,37)); ST=('steel',(150,148,143)); BR=('brushed',(186,186,184)); LEA=('leather',(46,42,40))
INT=dict(sky=DP,lilac=DG,teal=DP,green=DG,charcoal=('plastic',(28,29,31)),grey=DG,peach=('leather',(110,72,48)),coral=('plastic',(140,30,24)),mudc=('leather',(140,116,90)),wood=('leather',(110,72,48)),darkwood=('leather',(70,48,36)),wear=0,dust=.05)
for n in 'steering-wheel instrument-cluster gear-shift handbrake-lever car-pedals car-seat car-radio car-navigation-screen car-dashboard car-air-vent sun-visor glove-box rearview-mirror headlight tail-light side-mirror bus-interior'.split(): A(n,**INT)
A('car-seat',sky=LEA,grey=('leather',(58,54,52)),lilac=LEA,metal=('leather',(58,54,52)),green=LEA,teal=LEA); A('gear-shift',sky=LEA,metal=BR); A('steering-wheel',sky=LEA,green=DP); A('sun-visor',mudc=('cloth',(176,168,152)),wood=('cloth',(176,168,152)),cream=('cloth',(176,168,152)),white=('cloth',(176,168,152)))
A('bus-interior',sky=('cloth',(52,72,104)),green=('floor',(96,98,98)),teal=('floor',(96,98,98)))
A('side-mirror',coral=('gloss',(150,24,20)),grey=BR,metal=BR); A('car-pedals',grey=ST,metal=ST)
TY=dict(charcoal=RUB,sky=RUB,lilac=RUB,grey=RUB,wear=0,dust=.3)
for n in('car-tire','tire-stack'): A(n,**TY,metal=RUB,glass=RUB,darkwood=RUB,coral=('rubber',(120,40,34)))
A('alloy-wheel',charcoal=RUB,sky=RUB,metal=BR,grey=BR,wear=0); A('tire-stack-display',charcoal=RUB)
A('brake-disc',sky=ST,metal=BR,grey=BR,coral=('gloss',(150,28,22)),wear=.2); A('turbocharger',sky=('rust',(150,126,108)),metal=ST,coral=ST)
A('air-filter',sky=DP,green=DG); A('oil-filter',charcoal=('gloss',(24,44,86)),sky=('gloss',(24,44,86)),metal=ST); A('car-battery',charcoal=DP,sky=DP,wear=0)
A('car-engine',coral=('gloss',(140,26,20)),charcoal=DP); A('bench-vise',green=P(50,72,96)); A('mechanic-creeper',green=('leather',(40,40,42)),sky=P(140,34,28))
A('pallet-rack',peach=CARD,coral=P(190,84,28),butter=CARD); A('workbench',sky=P(70,84,96)); A('oil-can',charcoal=ST,sky=ST); A('pegboard-tool-wall',wear=0); A('pallet-jack',butter=P(196,60,28))
for n in('tank-car',): A(n,charcoal=('brushed',(170,172,172)),butter=P(196,150,40))
A('hopper-car',only=0); A('flatcar',darkwood=BARK,wood=BARK); A('farm-trailer',butter=('mud',(196,160,96))); A('hay-wagon',butter=HAY,cream=HAY); A('horse-cart',grey=('wood',(120,96,72)))
A('tanker-truck'); A('garbage-truck',wear=.2); A('snow-plow',wear=.25)
A('truck-trailer',only=1)
A('city-park',plantfam=['pink','coral'])
A('garden-shed',plantfam=['lilac','pink'])
A('old-barrel',**{k:('wood',(128,92,60)) for k in('wood','peach','coral','darkwood','mudc','butter')},metal=('rust',(120,112,104)),grey=('rust',(120,112,104)),sky=('rust',(120,112,104)),lilac=('rust',(120,112,104)))
A('power-pole',**{k:('wood',(120,98,76)) for k in('wood','peach','coral','darkwood','mudc')},grey=ST,metal=ST,lilac=ST,sky=ST)
