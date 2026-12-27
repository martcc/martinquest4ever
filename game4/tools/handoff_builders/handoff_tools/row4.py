# row4.py dir frames out : 4 frames, same scale, bottom aligned, white 1560x760
import sys;from PIL import Image;import numpy as np
d,fr,out=sys.argv[1],[int(x) for x in sys.argv[2].split(',')],sys.argv[3]
crops=[]
for i in fr:
  im=Image.open(f'{d}/f_{i:03d}.png').convert('RGBA');a=np.array(im)[...,3]
  ys,xs=np.nonzero(a>128);crops.append((im,xs.min(),ys.min(),xs.max(),ys.max()))
top=min(c[2] for c in crops);bot=max(c[4] for c in crops)
import os; sc=int(os.environ.get("TH",600))/(bot-top);canvas=Image.new('RGBA',(1560,760),(255,255,255,255))
for k,(im,x0,y0,x1,y1) in enumerate(crops):
  s2=sc
  import os
  if os.environ.get('NORM'): s2=600/(y1-y0)
  c=im.crop((x0,y0,x1+1,y1+1));c=c.resize((max(1,int(c.width*s2)),max(1,int(c.height*s2))),Image.LANCZOS)
  cx=int(1560*(k+0.5)/len(crops))
  y=int(680-c.height) if os.environ.get('NORM') else int(80+(y0-top)*sc)
  canvas.alpha_composite(c,(cx-c.width//2,y))
canvas.convert('RGB').save(out,quality=95)
