# staff_tips.py NH FW FH [SC] cutout1.png ... : prints the staff tip of each cutout in native sprite coords (same placement as pix.py)
import sys,os,numpy as np
from PIL import Image
from scipy import ndimage
NH=float(sys.argv[1]); FW=int(sys.argv[2]); FH=int(sys.argv[3]); fs=sys.argv[4:]
SC=float(os.environ['SC']) if os.environ.get('SC') else None
def headtop(m):
    w=m.sum(1); return np.where(w>max(8,0.12*w.max()))[0][0]
ms=[np.array(Image.open(f).getchannel('A'))>128 for f in fs]
H=np.median([np.where(m.any(1))[0].max()-headtop(m) for m in ms]); sc=SC or NH/H
for m in ms:
    op=ndimage.binary_opening(m,np.ones((9,9))); thin=m&~op
    lab,n=ndimage.label(thin,structure=np.ones((3,3)))
    X=np.where(m.any(0))[0]; xc=X.min()+0.62*(X.max()-X.min())
    Y=[];XX=[]
    for i in range(1,n+1):
        y,x=np.where(lab==i)
        if len(y)<30: continue
        if (x.mean()>X.min()+0.38*(X.max()-X.min()) if os.environ.get('SIDE')=='left' else x.mean()<xc) or (y.max()-y.min()+1)<1.5*(x.max()-x.min()+1): continue
        Y.append(y);XX.append(x)
    if not Y:
        for i in range(1,n+1):
            y,x=np.where(lab==i)
            if len(y)>=30 and x.mean()>=xc: Y.append(y);XX.append(x)
    best=(0,np.concatenate(Y),np.concatenate(XX))
    _,y,x=best; p=np.polyfit(y,x,1)
    ty=y.min()
    while ty>0:
        xx=int(round(np.polyval(p,ty-1)))
        if m[ty-1,max(0,xx-6):xx+7].any(): ty-=1
        else: break
    tx=np.polyval(p,ty)
    b=Image.fromarray((m*255).astype(np.uint8)).getbbox()
    cx=(b[0]+b[2])/2*sc; bot=b[3]*sc
    print(round(tx*sc+round(FW/2-cx)),round(ty*sc+round(FH-2-bot)))
