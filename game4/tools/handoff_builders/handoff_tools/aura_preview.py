# aura_preview.py sprite_native.png FW order ms out.gif aura.png [scale] : sprite with aura layer, on grass, as a gif
import sys,numpy as np
from PIL import Image
src,FW,order,ms,out,aur=sys.argv[1],int(sys.argv[2]),[int(v) for v in sys.argv[3].split(',')],int(sys.argv[4]),sys.argv[5],sys.argv[6]; sc=int(sys.argv[7]) if len(sys.argv)>7 else 4
sp=Image.open(src).convert('RGBA'); au=Image.open(aur).convert('RGBA'); N=au.width//128
fr=[]
for j,i in enumerate(order):
    f=sp.crop((i*FW,0,(i+1)*FW,sp.height)); a=np.array(f)[...,3]>0; ys,xs=np.where(a)
    cy,cx=(ys.min()+ys.max())/2,(xs.min()+xs.max())/2
    bg=Image.new('RGBA',(128,128),(86,140,58,255))
    ox,oy=int(64-cx),int(64-cy)
    bg.alpha_composite(au.crop((j%N*128,0,(j%N+1)*128,128))); bg.alpha_composite(f,(ox,oy))
    fr.append(bg.convert('RGB').resize((128*sc,128*sc),Image.NEAREST))
fr[0].save(out,save_all=True,append_images=fr[1:],duration=ms,loop=0)
