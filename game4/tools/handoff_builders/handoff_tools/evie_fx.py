# evie_fx.py in out FW [front] : glowing orb hovering just above the staff tip + glowing arc halo behind her back over her head
import sys,os,numpy as np
from PIL import Image
from scipy import ndimage
a=np.array(Image.open(sys.argv[1]).convert('RGBA')).astype(int); FW=int(sys.argv[3]); FRONT=len(sys.argv)>4
core=(255,252,225); mid=(255,236,140); outer=(250,200,70)
def put(s,m,y,x,c,behind=False):
    if 0<=y<s.shape[0] and 0<=x<s.shape[1] and (not behind or not m[y,x]): s[y,x]=(*c,255)
for k in range(a.shape[1]//FW):
    s=a[:,k*FW:(k+1)*FW]; m=s[...,3]>0
    ys,xs=np.where(m); top=ys.min()
    r,g,b=s[...,0],s[...,1],s[...,2]
    hair=m&(r>110)&(r>g*1.45)&(r>b*1.7)
    hy,hx=np.where(hair)
    # --- staff: longest vertical-ish run of opaque pixels right of the hair (front: rightmost region)
    x0=hx.max()+2 if not FRONT else int(np.median(xs))+10
    if FRONT and os.environ.get('TIPS'):
        best=None
    best=None
    for x in (range(x0,FW) if not (FRONT and os.environ.get('TIPS')) else []):
        col=m[:,x]
        if not col.any(): continue
        lab,n=ndimage.label(col)
        for i in range(1,n+1):
            yy=np.where(lab==i)[0]
            if best is None or len(yy)>best[0]: best=(len(yy),x,yy.min(),yy.max())
    # follow the staff up: topmost opaque pixel within +-3 cols of the shaft, connected
    if best:
        sm=m.copy(); sm[:, :x0]=False
        lab,n=ndimage.label(sm,structure=np.ones((3,3)))
        L=lab[(best[2]+best[3])//2,best[1]]
        py,px=np.where(lab==L); ty=py.min(); tx=int(round(px[py<=ty+1].mean()))
        oy,ox=ty-3,tx
    if os.environ.get('TIPS'):
        tx,ty=[int(v) for v in os.environ['TIPS'].split(';')[k].split(',')]; ox,oy=tx,ty-4
    # --- halo arc behind her: centre at the upper back
    cx=(hx.mean()-2) if not FRONT else float(np.median(np.where(m[top:top+6])[1])); cy=top+16
    R=19 if not FRONT else 15
    angs=np.radians(np.linspace(210,60,220)) if not FRONT else np.radians(np.linspace(195,-15,300))
    for t in (angs if os.environ.get('NOHALO')!='1' else []):
        for rr,c in ((R+0.0,mid),(R+1.0,outer),(R-1.0,outer)):
            yy=int(round(cy-rr*np.sin(t))); xx=int(round(cx+rr*np.cos(t)))
            put(s,m,yy,xx,c if rr!=R else core if abs(np.degrees(t)-115)<45 else mid,behind=True)
    m=s[...,3]>0
    # --- orb
    for y in range(oy-4,oy+5):
        for x in range(ox-4,ox+5):
            d=((y-oy)**2+(x-ox)**2)**.5
            if d<=1.2: put(s,m,y,x,core)
            elif d<=2.3: put(s,m,y,x,mid)
            elif d<=3.3: put(s,m,y,x,outer,behind=True)
    print(k,'orb',ox,oy)
Image.fromarray(a.astype(np.uint8)).save(sys.argv[2])
