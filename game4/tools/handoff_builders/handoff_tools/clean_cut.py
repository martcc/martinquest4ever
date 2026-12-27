# clean_cut.py in.png out.png : drop pale background-blend pixels (keeps white shoes at the bottom), hard alpha
import sys,numpy as np
from PIL import Image
from scipy import ndimage
a=np.array(Image.open(sys.argv[1]).convert('RGBA')).astype(int)
ys,xs=np.where(a[...,3]>128); top,bot=ys.min(),ys.max(); H=bot-top
rgb=a[...,:3]; mx=rgb.max(-1); mn=rgb.min(-1); sat=(mx-mn)/np.maximum(mx,1)
Y=np.arange(a.shape[0])[:,None]
keepwhite=float(sys.argv[3]) if len(sys.argv)>3 else 0.09
pale=(mn>175)&(sat<0.22)&(Y<bot-keepwhite*H)
soft=(a[...,3]<230)&(mn>140)&(sat<0.3)&(Y<bot-keepwhite*H)
import os
if os.environ.get('PALE_OUTSIDE'):
    # only pale pixels connected to the transparent background (keeps white letters/trim inside)
    out=a[...,3]<=128
    cand=pale|soft|out
    lab0,_=ndimage.label(cand)
    bgl=np.unique(lab0[out]); bgl=bgl[bgl>0]
    reach=np.isin(lab0,bgl)
    near=ndimage.distance_transform_edt(~out)<=int(os.environ.get('PALE_DIST',6))
    pale=pale&reach&near; soft=soft&reach&near
a[...,3]=np.where(pale|soft,0,a[...,3]); a[...,3]=np.where(a[...,3]>140,255,0)
lab,n=ndimage.label(a[...,3]>0,structure=np.ones((3,3))); s=ndimage.sum(a[...,3]>0,lab,range(1,n+1))
a[...,3]=np.where(np.isin(lab,[j+1 for j,z in enumerate(s) if z>=40]),a[...,3],0)
Image.fromarray(a.astype(np.uint8)).save(sys.argv[2])
