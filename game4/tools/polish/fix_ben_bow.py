import numpy as np, sys
from PIL import Image
from scipy import ndimage
src,dst=sys.argv[1],sys.argv[2]
A=np.array(Image.open(src).convert('RGBA')); FW=96; n=A.shape[1]//FW
rng=np.random.RandomState(1)
report=[]
for k in range(n):
    f=A[:,k*FW:(k+1)*FW]
    op=f[...,3]>0; rgb=f[...,:3].astype(int); r,g,b=rgb[...,0],rgb[...,1],rgb[...,2]
    tan=op&(r>140)&(g>100)&(b>60)&(r-b>35)&(r<250)
    thick=ndimage.binary_erosion(op,np.ones((3,3)),iterations=2)
    body=ndimage.binary_dilation(thick,np.ones((3,3)),iterations=2)
    cx=np.nonzero(thick)[1].mean() if thick.any() else 48
    ys,xs=np.nonzero(tan&~body&(np.arange(FW)[None,:]>cx+3))
    if len(ys)<8: report.append((k,'few',len(ys))); continue
    best=None
    for _ in range(300):
        i=rng.choice(len(ys),3,replace=False)
        if len(set(ys[i]))<3: continue
        c=np.polyfit(ys[i],xs[i],2)
        if abs(c[0])>0.02: continue
        inl=np.abs(np.polyval(c,ys)-xs)<=1.6
        if best is None or inl.sum()>best[1].sum(): best=(c,inl)
    c,inl=best
    c=np.polyfit(ys[inl],xs[inl],2)
    y0,y1=ys[inl].min(),ys[inl].max()
    if inl.sum()<8 or y1-y0<20: report.append((k,'weak',int(inl.sum()))); continue
    lt=np.median(rgb[ys[inl],xs[inl]],0).astype(int)
    dk=(lt*0.72).astype(int)
    added=0
    for y in range(y0,y1+1):
        x=int(round(np.polyval(c,y)))
        for dx,col in ((0,lt),(1,dk)):
            xx=x+dx
            if 0<=xx<FW and (not op[y,xx]):
                f[y,xx,:3]=col; f[y,xx,3]=255; added+=1
    # drop bow-coloured crumbs that are now off the curve (loose 1-2 px bits right of the body)
    lab,nl=ndimage.label(f[...,3]>0,np.ones((3,3)))
    sizes=ndimage.sum(np.ones_like(lab),lab,range(1,nl+1))
    main=np.argmax(sizes)+1
    removed=0
    for i,s in enumerate(sizes):
        if i+1!=main and s<=4:
            f[lab==i+1]=0; removed+=int(s)
    report.append((k,'ok',int(inl.sum()),y0,y1,added,removed))
Image.fromarray(A).save(dst)
for r in report: print(*r)
