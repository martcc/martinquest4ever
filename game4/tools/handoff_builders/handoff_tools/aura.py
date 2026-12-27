# aura.py out.png N R : healing-aura bubble sheet (N frames of 128x128, transparent outside), pulses and has rising sparkles
import sys,numpy as np
from PIL import Image
out,N,R=sys.argv[1],int(sys.argv[2]),float(sys.argv[3]); S=128; c=S/2
yy,xx=np.mgrid[0:S,0:S]+0.5
sheet=np.zeros((S,S*N,4),np.uint8)
rng=np.random.default_rng(3); sp=[(rng.uniform(-0.6,0.6),rng.uniform(0,1),rng.integers(0,2)) for _ in range(7)]
for k in range(N):
    ph=np.sin(2*np.pi*k/N); r=R+1.2*ph
    d=np.hypot(xx-c,yy-c); f=np.zeros((S,S,4),np.uint8)
    inside=d<r-2
    f[inside]=(255,246,200,int(46+10*ph))
    rim=(d>=r-2)&(d<r)
    f[rim]=(255,240,170,int(150+30*ph))
    # highlight arc upper-left
    ang=np.degrees(np.arctan2(c-yy,xx-c))
    hl=(d>=r-4)&(d<r-2)&(ang>110)&(ang<165)
    f[hl]=(255,255,235,200)
    # soft inner rim glow
    ig=(d>=r-5)&(d<r-2)&~hl
    f[ig]=(255,244,190,int(80+15*ph))
    # sparkles rising inside the bubble
    for (sx,sy0,big) in sp:
        sy=((sy0-k/N)%1.0); px=int(c+sx*r*0.8); py=int(c+r*0.75-sy*r*1.5)
        if np.hypot(px-c,py-c)>r-5: continue
        a=int(230*(1-abs(sy-0.5)*1.4))
        pts=[(0,0)]+([(1,0),(-1,0),(0,1),(0,-1)] if big else [])
        for dx,dy in pts: f[py+dy,px+dx]=(255,255,225,max(60,a) if (dx,dy)==(0,0) else max(40,a//2))
    sheet[:,k*S:(k+1)*S]=f
Image.fromarray(sheet).save(out)
