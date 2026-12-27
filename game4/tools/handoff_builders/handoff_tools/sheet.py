# sheet.py out W H frame...  -> frames side by side, same scale, feet aligned, on white
import sys,numpy as np
from PIL import Image
out,W,H=sys.argv[1],int(sys.argv[2]),int(sys.argv[3]); fs=sys.argv[4:]
ims=[Image.open(f) for f in fs]; bbs=[i.getchannel('A').point(lambda v:255 if v>100 else 0).getbbox() for i in ims]
top=min(b[1] for b in bbs); bot=max(b[3] for b in bbs); n=len(ims); cw=W//n
sc=min((H*0.9)/(bot-top),cw*0.92/max(b[2]-b[0] for b in bbs)); sheet=Image.new('RGBA',(W,H),(255,255,255,255)); meta=[]
for k,(im,b) in enumerate(zip(ims,bbs)):
    c=im.crop((b[0],top,b[2],bot)); c=c.resize((max(1,int(c.width*sc)),int(c.height*sc)),Image.LANCZOS)
    x=k*cw+(cw-c.width)//2; y=int(H*0.05); sheet.alpha_composite(c,(x,y)); meta.append((x,y,c.width,c.height))
sheet.convert('RGB').save(out,quality=88); print(meta)
