# outliers.py in out FW : single-pixel specks that don't match their neighbours take the neighbours' colour;
# pale blue-gray fringe on jeans becomes jeans; lone white spikes above shoes are dropped.
import sys,numpy as np
from PIL import Image
from scipy import ndimage
a=np.array(Image.open(sys.argv[1]).convert('RGBA')).astype(int); FW=int(sys.argv[3]); H=a.shape[0]
tot=0
import os
JEANS=os.environ.get('JEANS','1')=='1'
for k in range(a.shape[1]//FW):
    f=a[:,k*FW:(k+1)*FW]; m=f[...,3]>0
    o=f[...,:3]
    sk=(o[...,0]>130)&(o[...,0]>o[...,1]+25)
    lab,nl=ndimage.label(sk,structure=np.ones((3,3)))
    protect=np.isin(lab,[i+1 for i,z in enumerate(ndimage.sum(sk,lab,range(1,nl+1))) if z>=12]) if nl else sk
    ys,xs=np.where(m); bot=ys.max()
    for it in range(2):
        rgb=f[...,:3].copy(); lum=rgb@np.array([.3,.59,.11]); mx=rgb.max(-1); mn=rgb.min(-1); sat=(mx-mn)/np.maximum(mx,1)
        for y,x in zip(*np.where(m)):
            y0,y1,x0,x1=max(0,y-1),min(H,y+2),max(0,x-1),min(FW,x+2)
            nm=m[y0:y1,x0:x1].copy(); nm[y-y0,x-x0]=False
            n=nm.sum()
            if n<3: continue
            nb=rgb[y0:y1,x0:x1][nm]; nlum=lum[y0:y1,x0:x1][nm]
            blue=(nb[:,2]>nb[:,0]+15)
            # pale fringe on jeans
            if JEANS and blue.sum()>=0.6*n and lum[y,x]>nlum.mean()+25 and sat[y,x]<0.45 and y<bot-1:
                f[y,x,:3]=np.median(nb[blue],0).astype(int); tot+=1; continue
            if protect[y,x] or n<5: continue
            d=np.abs(nlum-lum[y,x])
            if (d>40).all() and nlum.std()<25:
                f[y,x,:3]=np.median(nb,0).astype(int); tot+=1
    # lone white pixels sticking up out of the shoes
    rgb=f[...,:3]; white=m&(rgb.min(-1)>170)
    for y,x in zip(*np.where(white)) if os.environ.get('SPIKES','1')=='1' else []:
        if y>=bot-2: continue
        wn=white[max(0,y-1):y+2,max(0,x-1):x+2].sum()-1
        below=white[y+1:y+3,max(0,x-1):x+2].sum()
        if wn<=2:
            nb=f[max(0,y-1):y+2,max(0,x-1):x+2][m[max(0,y-1):y+2,max(0,x-1):x+2]&~white[max(0,y-1):y+2,max(0,x-1):x+2]]
            if len(nb)>=3: f[y,x,:3]=np.median(nb[:,:3],0).astype(int)
            else: f[y,x]=0
            tot+=1
    a[:,k*FW:(k+1)*FW]=f
print('fixed',tot)
Image.fromarray(a.astype(np.uint8)).save(sys.argv[2])
