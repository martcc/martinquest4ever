import sys,os;from PIL import Image,ImageDraw;import numpy as np
d,fr,out=sys.argv[1],[int(x) for x in sys.argv[2].split(',')],sys.argv[3]
H=int(os.environ.get('H',220));tiles=[]
for i in fr:
  im=Image.open(f'{d}/f_{i:03d}.png').convert('RGBA');a=np.array(im)[...,3]
  ys,xs=np.nonzero(a>128);b=(max(xs.min()-10,0),max(ys.min()-10,0),xs.max()+10,ys.max()+10)
  bg=Image.new('RGBA',im.size,(255,255,255,255));bg.alpha_composite(im);c=bg.crop(b).convert('RGB')
  c=c.resize((int(c.width*H/c.height),H));dr=ImageDraw.Draw(c);dr.text((2,2),f'{i} h{b[3]-b[1]}',fill='red');tiles.append(c)
W=sum(t.width for t in tiles);s=Image.new('RGB',(W,H),'white');x=0
for t in tiles:s.paste(t,(x,0));x+=t.width
s.save(out)
