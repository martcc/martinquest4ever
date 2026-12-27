import sys
from PIL import Image
d,out=sys.argv[1],sys.argv[2]; idx=[int(x) for x in sys.argv[3:]]
ims=[]
for i in idx:
  im=Image.open(f'{d}/f_{i:03d}.png'); b=im.getbbox()
  c=im.crop((b[0]-10,b[1]-10,b[0]+190,b[3]+5)); bg=Image.new('RGB',c.size,(255,0,255)); bg.paste(c,mask=c.split()[3]); ims.append(bg)
H=max(i.height for i in ims); W=sum(i.width for i in ims); s=Image.new('RGB',(W,H),(255,0,255)); x=0
from PIL import ImageDraw
dr=ImageDraw.Draw(s)
for i,n in zip(ims,idx): s.paste(i,(x,H-i.height)); dr.text((x+3,3),str(n),fill=(0,0,0)); x+=i.width
s.thumbnail((2400,600)); s.save(out)
