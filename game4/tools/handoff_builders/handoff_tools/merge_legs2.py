# merge_legs2.py v2_native(80w) v3_native(96w) v3_legs(96w) out_native
import sys,numpy as np
from PIL import Image
from scipy import ndimage
A=np.array(Image.open(sys.argv[1]).convert('RGBA')).astype(int)
B=np.array(Image.open(sys.argv[2]).convert('RGBA')).astype(int)
Lg=np.array(Image.open(sys.argv[3]).convert('RGBA')).astype(int)
FWa,FWb=80,96; n=A.shape[1]//FWa; FW,FH=96,100
def info(f):
    m=f[...,3]>0; ys,xs=np.where(m); top,bot=ys.min(),ys.max(); hx=xs[ys<top+8].mean(); return top,bot,hx
Y=np.arange(FH)[:,None]
frames=[]
for k in range(n):
    a=np.zeros((FH,FW,4),int); a[FH-A.shape[0]:,8:8+FWa]=A[:,k*FWa:(k+1)*FWa]
    b=B[:,k*FWb:(k+1)*FWb]; l=Lg[:,k*FWb:(k+1)*FWb]
    ta,ba,ha=info(a); tb,bb,hb=info(b)
    dy=ba-bb; dx=int(round(ha-hb))
    l=np.roll(np.roll(l,dy,0),dx,1)
    Ha=ba-ta; hip=ta+int(0.50*Ha)
    r,g,bl=a[...,0],a[...,1],a[...,2]; am=a[...,3]>0
    lower=(Y>=hip)&am
    olive=(g>=bl+10)&(r>=bl)&(r<g+22)&(r<150)&(r+g+bl<450)
    bow=(r>110)&(r>bl+40)&(r<g+55)&(g>80)
    # v2 pants navy sample for color ramp
    navy_px=a[lower&(bl>r+5)&~olive][:, :3]
    nav=np.median(navy_px,0) if len(navy_px) else np.array([30,40,70])
    # cloak = largest olive component
    lab,nl=ndimage.label(olive&am,structure=np.ones((3,3)))
    cloak=lab==(1+int(np.argmax(ndimage.sum(olive&am,lab,range(1,nl+1))))) if nl else olive&am
    # bow = rightmost pixel per row when tan, plus its left neighbour
    bowm=np.zeros_like(am)
    for y in range(FH):
        xs=np.where(am[y])[0]
        if len(xs)==0: continue
        x=xs.max()
        for xx in (x,x-1):
            if am[y,xx] and bow[y,xx]: bowm[y,xx]=True
    keep=~lower|cloak|bowm
    removed=lower&~keep
    o=a.copy(); o[~keep]=0
    lm=l[...,3]>0
    lm=ndimage.binary_closing(lm,np.ones((3,3)))&(Y>=hip-2)
    lm=ndimage.binary_fill_holes(lm)
    lr,lgc,lb=l[...,0],l[...,1],l[...,2]
    lum=(0.3*lr+0.59*lgc+0.11*lb)
    shoe=lm&(Y>=ba-int(0.075*Ha))
    # fill holes made by closing with neighbor colors
    solid=l[...,3]>0
    idx=ndimage.distance_transform_edt(~solid,return_distances=False,return_indices=True)
    lumf=lum[idx[0],idx[1]]
    ln=np.clip(lumf/max(np.median(lumf[lm&~shoe]),1),0.6,1.6)
    pants=np.clip(nav[None,None,:]*ln[...,None],0,255)
    white=np.stack([np.clip(200+0.3*lumf,0,255)]*3,-1)-np.array([0,0,5])
    col=np.where(shoe[...,None],white,pants)
    # cloak shadow behind legs where old legs were removed
    for y in range(hip,FH):
        lx=np.where(lm[y])[0]
        if len(lx)==0: continue
        cx=np.where(cloak[y])[0]
        if len(cx)==0: continue
        xs=np.where(removed[y])[0]; xs=xs[(xs<lx.min())&(xs>cx.min())]
        o[y,xs,:3]=(46,50,24); o[y,xs,3]=255
    o[lm,:3]=col[lm]; o[lm,3]=255
    # sole line
    for x in range(FW):
        yy=np.where(shoe[:,x])[0]
        if len(yy): o[yy.max(),x,:3]=(128,124,118)
    # bow in front of legs
    bw=bowm&lower; o[bw]=a[bw]
    # complete the lower limb of the bow by mirroring the upper limb around the grip
    ys,xs=np.where(bowm&(Y<hip+2))
    if len(ys)>6:
        p=np.polyfit(ys,xs,2)
        grip=int(round(-p[1]/(2*p[0]))) if p[0]<0 else hip
        grip=min(max(grip,hip-12),hip+6)
        for y,x in zip(*np.where(bowm&(Y<=grip))):
            y2=2*grip-y
            if 0<=y2<FH and not bowm[y2,x]:
                o[y2,x]=a[y,x]; o[y2,x,3]=255
    # cleanup: keep the main shape plus big parts
    lab,nl=ndimage.label(o[...,3]>0,structure=np.ones((3,3)))
    if nl>1:
        s=ndimage.sum(o[...,3]>0,lab,range(1,nl+1)); big=1+int(np.argmax(s))
        o[(lab>0)&(lab!=big)]=0
    frames.append(o.astype(np.uint8))
S=Image.fromarray(np.concatenate(frames,1))
q=S.convert('RGB').quantize(48,method=Image.MEDIANCUT,dither=0).convert('RGB')
Image.merge('RGBA',(*q.split(),S.getchannel('A'))).save(sys.argv[4])
