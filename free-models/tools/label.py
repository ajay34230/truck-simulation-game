# numbered sheet: python3 label.py group cols cell yaw out
import sys,json,subprocess; from PIL import Image,ImageDraw,ImageFont
g,cols,cell,yaw,out=sys.argv[1],int(sys.argv[2]),int(sys.argv[3]),sys.argv[4],sys.argv[5]; L=[x for q in g.split('+') for x in sorted(json.load(open('groups.json'))[q])]
subprocess.run(['python3','rn.py',out,str(cell),str(cols),yaw]+[x[2] for x in L],stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL); im=Image.open(out).convert('RGB'); d=ImageDraw.Draw(im); F=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',int(cell*.062)); f=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',int(cell*.05))
for i,(n,name,_) in enumerate(L):
    x,y=i%cols*cell+10,(i//cols+1)*cell-int(cell*.09); d.text((x,y),str(n),font=F,fill=(20,20,20)); d.text((x+int(cell*.14),y+int(cell*.012)),name[:27],font=f,fill=(45,45,45))
im.save(out,quality=88)
