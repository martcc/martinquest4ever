# straight_staff.py in.png out.png FW : redraw Joseph's pole as one straight rigid 2 px shaft (game colours) in every frame
import sys,numpy as np
from PIL import Image
a=np.array(Image.open(sys.argv[1]).convert('RGBA')).astype(int); FW=int(sys.argv[3]); H=a.shape[0]
LIGHT=(196,112,52); DARK=(150,78,34)
# the upright hot dog head from Joseph's game strip (joseph_anims frame 4, x55-61, y45-60)
G=np.array(Image.open('/c/Users/marti/Documents/MartinQuest4Ever/assets/party/joseph_anims.png'.replace('/c/','C:/')).convert('RGBA')).astype(int)[45:61,4*96+55:4*96+62].copy()
gs=(G[...,0]>150)&(G[...,1]<130)|(G[...,0]>170)&(G[...,1]>100)&(G[...,2]<120)|(G[...,:3].min(-1)>200)
G[...,3]=np.where(gs&(G[...,3]>0),255,0)
def skin(p): return (p[...,0]>170)&(p[...,1]>95)&(p[...,0]-p[...,2]>40)&(p[...,1]-p[...,2]>15)
def brown(p): return (p[...,0]>p[...,1]+25)&(p[...,0]<215)&(p[...,2]<110)&~skin(p)
for k in range(a.shape[1]//FW):
    f=a[:,k*FW:(k+1)*FW]; op=f[...,3]>0
    xs=np.full(H,-1); w=np.zeros(H,int)
    for y in range(H):
        o=np.where(op[y])[0]
        if len(o)==0: continue
        x0=o[0]; run=1
        while x0+run<FW and op[y,x0+run]: run+=1
        xs[y]=x0; w[y]=run
    rows=np.where(xs>=0)[0]; top_any=rows[0]
    # hot dog = the wide run at the top-left; pole starts below its last wide row
    left=[y for y in rows if xs[y]<xs[rows].min()+12]
    hd=[y for y in left if w[y]>=4 and y<top_any+20]
    ptop=(max(hd)+1) if hd else top_any+6
    cand=[y for y in range(ptop,H) if xs[y]>=0 and brown(f[y,xs[y]][None])[0]]
    if len(cand)<10: continue
    ys=np.array(cand); xx=np.array([xs[y] for y in cand],float)
    for _ in range(3):
        m,c=np.polyfit(ys,xx,1); r=np.abs(xx-(m*ys+c)); keep=r<1.6
        ys,xx=ys[keep],xx[keep]
    m,c=np.polyfit(ys,xx,1); pbot=ys.max()
    # erase the sideways hot dog: the left cluster rows above the pole
    for y in range(top_any,ptop):
        if xs[y]>=0 and xs[y]<xs[rows].min()+14:
            x=xs[y]
            while x<FW and op[y,x] and not skin(f[y,x][None])[0]: f[y,x,3]=0; x+=1
    for y in range(ptop,pbot+1):
        xc=m*y+c
        for x in range(int(np.floor(xc))-1,int(np.floor(xc))+3):
            if 0<=x<FW and op[y,x] and brown(f[y,x][None])[0]: f[y,x,3]=0
        x0=int(round(xc))
        for x,col in ((x0,LIGHT),(x0+1,DARK)):
            if 0<=x<FW and not (f[y,x,3]>0 and skin(f[y,x][None])[0]): f[y,x,:3]=col; f[y,x,3]=255
    x0=int(round(m*ptop+c)); gy=ptop-G.shape[0]; gx=x0-1
    for y in range(max(0,top_any-2),ptop+1):
        for x in range(max(0,x0-7),min(FW,x0+7)):
            p=f[y,x]
            if p[3] and p[0]>110 and p[0]>p[2]+30 and not (y==ptop and x in (x0,x0+1)): f[y,x,3]=0
    for yy in range(G.shape[0]):
        for xx_ in range(G.shape[1]):
            if G[yy,xx_,3] and 0<=gy+yy<H and 0<=gx+xx_<FW: f[gy+yy,gx+xx_]=G[yy,xx_]
Image.fromarray(a.astype(np.uint8)).save(sys.argv[2])
