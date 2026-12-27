# grid.py out cols rows W H frame... -> frames in a grid, same scale, feet aligned per row, on white
import sys,numpy as np
from PIL import Image
out,C,R,W,H=sys.argv[1],int(sys.argv[2]),int(sys.argv[3]),int(sys.argv[4]),int(sys.argv[5]); fs=sys.argv[6:]
ims=[Image.open(f) for f in fs]; bbs=[i.getchannel('A').point(lambda v:255 if v>100 else 0).getbbox() for i in ims]
hh=max(b[3]-b[1] for b in bbs); ww=max(b[2]-b[0] for b in bbs); cw,ch=W//C,H//R
sc=min(ch*0.88/hh,cw*0.92/ww); sheet=Image.new('RGBA',(W,H),(255,255,255,255))
for k,(im,b) in enumerate(zip(ims,bbs)):
    c=im.crop(b); c=c.resize((max(1,int(c.width*sc)),max(1,int(c.height*sc))),Image.LANCZOS)
    col,row=k%C,k//C; x=col*cw+(cw-c.width)//2; y=row*ch+int(ch*0.94)-c.height; sheet.alpha_composite(c,(x,y))
sheet.convert('RGB').save(out,quality=90)
