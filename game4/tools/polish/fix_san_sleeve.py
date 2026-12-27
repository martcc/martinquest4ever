import numpy as np, sys
from PIL import Image
from scipy import ndimage
src,dst=sys.argv[1],sys.argv[2]
A=np.array(Image.open(src).convert('RGBA')); FW=96; n=A.shape[1]//FW
for k in range(n):
    f=A[:,k*FW:(k+1)*FW]; rgb=f[...,:3].astype(int); op=f[...,3]>0
    r,g,b=rgb[...,0],rgb[...,1],rgb[...,2]; mx,mn=rgb.max(-1),rgb.min(-1)
    blue=op&(b>r+40)&(b>g+20)&(mx-mn>60)
    grey=op&(mx-mn<50)&(mx>80)&(b>=r)
    rows=blue.sum(1); chest=np.argmax(rows>=10)
    cand=grey.copy(); cand[chest-1:]=False
    lab,nl=ndimage.label(cand,np.ones((3,3)))
    sel=np.zeros_like(cand)
    for i in range(1,nl+1):
        m=lab==i
        if m.sum()>=4: sel|=m
    if sel.sum()<9: continue
    # robe palette by luminance
    L=rgb.mean(-1)
    bl=rgb[blue]; bL=L[blue]; o=np.argsort(bL); bl=bl[o]; bL=bL[o]
    gL=L[sel]; q=(gL-gL.min())/max(1,gL.max()-gL.min())
    lo,hi=np.percentile(bL,25),np.percentile(bL,97)
    tgt=lo+q*(hi-lo)
    idx=np.clip(np.searchsorted(bL,tgt),0,len(bL)-1)
    f[sel,:3]=bl[idx]
    print(k,int(sel.sum()),chest)
Image.fromarray(A).save(dst)
