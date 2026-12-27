# Peel cast shadows / light fringe off a cutout: grow the transparent area inward
# through pixels that look like shadow (grey, light) and stop at the real object.
import sys, json, numpy as np
from PIL import Image
from scipy import ndimage
def peel(a, sat_max=22, lum_min=150, lum_max=256, y0=0.0, x0=0.0, x1=1.0, iters=200, open_=True, g=999):
    rgb=a[...,:3].astype(int); A=a[...,3]>0
    H,W=A.shape
    lum=rgb.mean(2); sat=rgb.max(2)-rgb.min(2)
    yy,xx=np.mgrid[0:H,0:W]
    ys,xs=np.where(A); top,bot=ys.min(),ys.max(); left,right=xs.min(),xs.max()
    region=(yy>=top+(bot-top)*y0)&(xx>=left+(right-left)*x0)&(xx<=left+(right-left)*x1)
    L=ndimage.gaussian_filter(lum,0.8); gm=np.hypot(ndimage.sobel(L,0),ndimage.sobel(L,1))/4
    cand=A&(gm<g)&(sat<=sat_max)&(lum>=lum_min)&(lum<lum_max)&region
    out=~A
    for _ in range(iters):
        grow=ndimage.binary_dilation(out)&cand&~out
        if not grow.any(): break
        out|=grow
    m=~out
    if open_: m=ndimage.binary_opening(m,np.ones((3,3)))
    lab,n=ndimage.label(m)
    if n>1:
        sz=ndimage.sum(m,lab,range(1,n+1)); m=np.isin(lab,[i+1 for i,z in enumerate(sz) if z>=0.03*sz.max()])
    b=a.copy(); b[...,3]=m*255
    return b
if __name__=='__main__':
    cfg=json.loads(sys.argv[1])
    for name,p in cfg.items():
        a=np.array(Image.open(f'cuts_bak/{name}_cut.png').convert('RGBA'))
        b=peel(a,**p)
        Image.fromarray(b).save(f'peel_{name}.png')
