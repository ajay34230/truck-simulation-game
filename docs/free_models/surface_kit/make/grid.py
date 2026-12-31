import sys,json; from PIL import Image,ImageDraw
reg=json.load(open('/root/g3/reg.json')); sel=sys.argv[2:]; P=[r for r in reg if r[1][:2] in sel or r[2] in sel]; c=6
im=Image.new('RGB',(c*300,-(-len(P)//c)*225)); d=ImageDraw.Draw(im)
for i,r in enumerate(P):
    im.paste(Image.open(f'/root/g3/con/{r[2]}.jpg').resize((300,225)),(i%c*300,i//c*225)); d.text((i%c*300+4,i//c*225+3),f'{r[0]} {r[2]}',fill='white')
im.save(sys.argv[1],quality=84)
