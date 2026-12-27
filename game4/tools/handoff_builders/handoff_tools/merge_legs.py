# merge_legs.py v2_native v3_native out_prefix : v2 (dressed) upper/cloak + v3 (real) legs
import sys,numpy as np
from PIL import Image
from scipy import ndimage
A=np.array(Image.open(sys.argv[1]).convert('RGBA')).astype(int); B=np.array(Image.open(sys.argv[2]).convert('RGBA')).astype(int); out=sys.argv[3]
FWa,FWb=80,96; n=A.shape[1]//FWa
FW,FH=96,100
def info(f):
    m=f[...,3]>0; ys,xs=np.where(m); top,bot=ys.min(),ys.max(); hx=xs[ys<top+8].mean(); return top,bot,hx
# v2 pants color ramp from v2 legs (navy pixels in lower rows)
frames=[]
for k in range(n):
    a=np.zeros((FH,FW,4),int); a[FH-A.shape[0]:,8:8+FWa]=A[:,k*FWa:(k+1)*FWa]
    b=B[:,k*FWb:(k+1)*FWb].copy()
    ta,ba,ha=info(a); tb,bb,hb=info(b)
    # align b to a: feet bottom and head x
    dy=ba-bb; dx=int(round(ha-hb))
    b=np.roll(np.roll(b,dy,0),dx,1)
    Ha=ba-ta; hip=ta+int(0.50*Ha)
    r,g,bl=a[...,0],a[...,1],a[...,2]
    Y=np.arange(FH)[:,None]
    lower=(Y>=hip)&(a[...,3]>0)
    olive=(g>=bl+10)&(r>=bl)&(r<g+22)&(r<150)&(r+g+bl<450)  # cloak / bow
    keepA=~lower|olive
    removed=lower&~olive
    a0=a.copy()
    a[~keepA]=0
    # despeckle tiny bits left from old legs
    lab,nl=ndimage.label(a[...,3]>0,structure=np.ones((3,3)))
    if nl>1:
        s=ndimage.sum(a[...,3]>0,lab,range(1,nl+1)); a[(lab>0)&~np.isin(lab,[i+1 for i,z in enumerate(s) if z>=6])]=0
    rb,gb,bb_=b[...,0],b[...,1],b[...,2]
    bm=b[...,3]>0
    green=(gb>bb_+6)&(gb>=rb-10)&(rb<170)
    skin=np.zeros_like(bm)
    shoe=bm&(Y>=bb-int(0.075*Ha))&~green
    legs=bm&(Y>=hip-1)&~green&~skin
    # remove quiver/brown bits: keep only components touching the floor
    lab,nl=ndimage.label(legs,structure=np.ones((3,3)))
    if nl>1:
        s_=ndimage.sum(legs,lab,range(1,nl+1)); legs=np.isin(lab,[i+1 for i,z in enumerate(s_) if z>=15])
    legs=ndimage.binary_fill_holes(legs)
    blue=legs&~shoe
    # recolor: navy pants like v2, white shoes like v2
    lum=(0.3*rb+0.59*gb+0.11*bb_)
    pm=np.median(lum[legs&~shoe]) if (legs&~shoe).any() else 60
    lum=np.where(legs&~shoe,np.clip(lum,0,pm*1.6),lum)
    navy=np.stack([22+0.35*lum,30+0.4*lum,52+0.6*lum],-1)
    white=np.stack([175+0.45*lum]*3,-1)-np.array([0,0,6])
    col=np.where(shoe[...,None],white,navy)
    col=np.clip(col,0,255)
    o=a.copy()
    # fill cloak gaps left by removed old legs: behind the new legs -> cloak shadow
    for y in range(hip,FH):
        lx=np.where(legs[y])[0]
        if len(lx)==0: continue
        back=lx.min()
        xs=np.where(removed[y])[0]; xs=xs[xs<back]
        o[y,xs,:3]=(46,50,24); o[y,xs,3]=255
    o[legs,:3]=col[legs]; o[legs,3]=255
    # sole line: lowest pixel of each shoe column darker
    for x in range(FW):
        yy=np.where(shoe[:,x]&legs[:,x])[0]
        if len(yy): o[yy.max(),x,:3]=(120,118,112)
    # keep the bow over the legs: v2 bright yellow pixels below hip
    bow=(a[...,3]>0)&(r>140)&(g>110)&(bl<110)&lower
    o[bow]=a[bow]
    lab,nl=ndimage.label(o[...,3]>0,structure=np.ones((3,3)))
    if nl>1:
        s=ndimage.sum(o[...,3]>0,lab,range(1,nl+1)); o[(lab>0)&(lab!=1+int(np.argmax(s)))&~np.isin(lab,[i+1 for i,z in enumerate(s) if z>=12])]=0
    frames.append(o.astype(np.uint8))
S=Image.fromarray(np.concatenate(frames,1))
q=S.convert('RGB').quantize(48,method=Image.MEDIANCUT,dither=0).convert('RGB')
S=Image.merge('RGBA',(*q.split(),S.getchannel('A')))
S.save(out+'_native.png')
