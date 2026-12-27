# strip.py dir start end step out  -> cutouts on gray, cropped to union height, labeled
import sys,glob,numpy as np
from PIL import Image,ImageDraw
d,s,e,st,out=sys.argv[1],int(sys.argv[2]),int(sys.argv[3]),int(sys.argv[4]),sys.argv[5]
fs=sorted(glob.glob(d+'/f_*.png'))[s:e:st]
ims=[];
for f in fs:
    im=Image.open(f);bb=im.getchannel('A').point(lambda v:255 if v>100 else 0).getbbox()
    c=im.crop((bb[0]-10,bb[1]-10,bb[2]+10,bb[3]+10));c=c.resize((int(c.width*240/c.height),240))
    bg=Image.new('RGBA',c.size,(255,0,255,255));bg.alpha_composite(c);ImageDraw.Draw(bg).text((2,2),f[-7:-4],fill='white');ims.append(bg)
W=sum(i.width for i in ims);sheet=Image.new('RGB',(W,240));x=0
for i in ims: sheet.paste(i,(x,0));x+=i.width
sheet.save(out)
