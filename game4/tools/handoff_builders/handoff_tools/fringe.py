# fringe.py in out [--dry] : recolour pale, washed-out outline pixels (background blend) with the colour just inside them.
# Works at native resolution (detects 2x/3x/4x upscales). Silhouette is kept; nothing is deleted.
# Real pale parts are kept: a pixel is only changed when it is much lighter AND greyer than what is right inside it,
# and the bottom 12% of every figure (shoes, socks) is never touched.
import sys, numpy as np
from PIL import Image
from scipy import ndimage
src,dst=sys.argv[1],sys.argv[2]
T=float(__import__('os').environ.get('FT','30')); BOT=float(__import__('os').environ.get('FBOT','0.12'))
im=Image.open(src).convert('RGBA'); A=np.array(im)
k=1
for s in (4,3,2):
    if A.shape[0]%s==0 and A.shape[1]%s==0:
        sm=A[::s,::s]
        if np.array_equal(np.repeat(np.repeat(sm,s,0),s,1),A): k=s; break
a=A[::k,::k].astype(int).copy(); m=a[...,3]>0; H,W=m.shape
dist=ndimage.distance_transform_edt(np.pad(m,1))[1:-1,1:-1]
lab,n=ndimage.label(m,np.ones((3,3))); prot=np.zeros_like(m)
for i,sl in enumerate(ndimage.find_objects(lab)):
    y0,y1=sl[0].start,sl[0].stop; cut=y1-max(1,int(round((y1-y0)*BOT)))
    prot[cut:y1,sl[1]]|=(lab[cut:y1,sl[1]]==i+1)
# real pale objects (white hat, shoes, stole, collar): pale blobs that are mostly away from the outline
rgb0=a[...,:3]; pl=m&(rgb0.min(-1)>140)&((rgb0.max(-1)-rgb0.min(-1))<50)
pls,pn=ndimage.label(pl,np.ones((3,3)))
if pn:
    deep=ndimage.sum(pl&(dist>=2.5),pls,range(1,pn+1)); sz=ndimage.sum(pl,pls,range(1,pn+1))
    keep=[i+1 for i in range(pn) if deep[i]>=3 and deep[i]>=float(__import__('os').environ.get('FDEEP','0.3'))*sz[i]]
    prot|=np.isin(pls,keep)
def L(c): return c@np.array([.3,.59,.11])
tot=0; changed=np.zeros_like(m)
for lo,hi in (((1.5,2.5),(0,1.5)) if __import__('os').environ.get('FB2')=='1' else ((0,1.5),)):
    rgb=a[...,:3]; lum=L(rgb); mn=rgb.min(-1); rng=rgb.max(-1)-mn; sat=rng/np.maximum(rgb.max(-1),1)
    band=m&(dist>=lo)&(dist<hi)&~prot&(mn>int(__import__('os').environ.get('FMINMN','95')))&(rng<int(__import__('os').environ.get('FRNG','60')))&(lum<=float(__import__('os').environ.get('FMAXL','999')))
    ref=m&(dist>=hi)
    for y,x in zip(*np.where(band)):
        y0,y1,x0,x1=max(0,y-3),min(H,y+4),max(0,x-3),min(W,x+4)
        r=ref[y0:y1,x0:x1]
        if r.sum()<3: continue
        # thick pale (the pixel just inside is just as pale): a real white part, not a 1px rim
        yy0,yy1,xx0,xx1=max(0,y-1),min(H,y+2),max(0,x-1),min(W,x+2)
        inw=(dist[yy0:yy1,xx0:xx1]>dist[y,x]+0.4)&m[yy0:yy1,xx0:xx1]
        if __import__('os').environ.get('FTHICK','1')=='1' and (inw&(mn[yy0:yy1,xx0:xx1]>95)&(rng[yy0:yy1,xx0:xx1]<60)&(np.abs(lum[yy0:yy1,xx0:xx1]-lum[y,x])<30)).any(): continue
        nb=rgb[y0:y1,x0:x1][r]
        med=np.median(nb,0); ml=L(med); ms=(med.max()-med.min())/max(med.max(),1)
        if lum[y,x]>ml+T and sat[y,x]<=ms+0.08:
            a[y,x,:3]=med.astype(int); tot+=1; changed[y,x]=True
print(f'{src}: native x{k}, recoloured {tot}')
out=np.repeat(np.repeat(a,k,0),k,1).astype(np.uint8)
Image.fromarray(out).save(dst)
np.save(dst+'.chg.npy',np.repeat(np.repeat(changed,k,0),k,1))



