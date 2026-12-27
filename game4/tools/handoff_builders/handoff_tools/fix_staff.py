# fix_staff.py in out FW FLOOR TIPS : redraw the staff at frame 0's length in every frame (planted on the floor, she grips it lower as she crouches)
# TIPS = "x,y;x,y;..." staff-head tips per frame (from staff_tips.py)
import sys,numpy as np
from PIL import Image
a=np.array(Image.open(sys.argv[1]).convert('RGBA')).astype(int); FW=int(sys.argv[3]); FLOOR=int(sys.argv[4])
tips=[tuple(int(v) for v in t.split(',')) for t in sys.argv[5].split(';')]
def lum(p): return p[...,0]*.3+p[...,1]*.59+p[...,2]*.11
def shaft_x(f,tx,ty):
    m=f[...,3]>0; L=lum(f); best=(-1,tx)
    for x in range(tx-5,tx+3):
        n=(m[ty+10:FLOOR-1,x]&(L[ty+10:FLOOR-1,x]>135)).sum()
        if n>best[0]: best=(n,x)
    return best[1]
f0=a[:,0:FW]; tx0,ty0=tips[0]; sx0=shaft_x(f0,tx0,ty0)
HB=(ty0-1,ty0+7,sx0-4,sx0+6)   # head box rows/cols relative to frame0
head=f0[HB[0]:HB[1],HB[2]:HB[3]].copy()
hair=(head[...,0]>100)&(head[...,0]>head[...,1]*1.4); head[hair]=0; head[:, :2]=0
light=np.median(np.array([f0[y,sx0,:3] for y in range(ty0+12,FLOOR-2) if f0[y,sx0,3] and lum(f0[y,sx0])>135]),0).astype(int)
gold=np.array([214,170,90]); L=FLOOR-ty0
print('frame0 shaft',sx0,'tip',ty0,'length',L)
for k in range(1,len(tips)):
    f=a[:,k*FW:(k+1)*FW]; m=f[...,3]>0; tx,ty=tips[k]; sx=shaft_x(f,tx,ty)
    glove=m&(lum(f)<100)
    kill=np.zeros_like(m)
    kill[ty-1:ty+8,sx-4:sx+6]=True                      # old head
    for y in range(ty+6,FLOOR+2):                       # old shaft, following its tilt from tip to floor
        x=int(round(tx-2+(sx-(tx-2))*(y-ty)/max(1,FLOOR-ty)))
        kill[y,x:x+2]=True
        if lum(f[y,x-1])>150: kill[y,x-1]=True
    kill&=m&~glove
    f[kill]=0
    tip=FLOOR-L
    gy,gx=np.where(glove[ty+6:FLOOR-8,min(sx,tx)-3:max(sx,tx)+3]); 
    if len(gy):
        hy=ty+6+int(np.median(gy)); sx=int(round(tx-2+(sx-(tx-2))*(hy-ty)/max(1,FLOOR-ty)))
    for y in range(tip+7,FLOOR+1):
        if not glove[y,sx]:
            f[y,sx]=(*(gold if (y-tip) in (9,10) or y>=FLOOR-1 else light),255)
    hm=head[...,3]>0
    for yy in range(head.shape[0]):
        for xx in range(head.shape[1]):
            if hm[yy,xx]: f[tip-1+yy,sx-4+xx]=head[yy,xx]
    print(k,'shaft',sx,'old tip',ty,'new tip',tip)
    a[:,k*FW:(k+1)*FW]=f
Image.fromarray(a.astype(np.uint8)).save(sys.argv[2])
