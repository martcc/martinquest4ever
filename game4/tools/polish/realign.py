"""Shift each frame of the rebuilt strip so it sits exactly where the shipped frame sat (best alpha IoU, +-14 px)."""
import numpy as np,sys,json,os,subprocess
from PIL import Image
O='/home/user/martinquest4ever/game4/'; N='/home/user/repro/game4/'
au=json.load(open('/home/user/polish/audit.json'))
fs=[l[3:].replace('game4/','',1) for l in subprocess.check_output(['git','-C','/home/user/repro','status','--porcelain']).decode().splitlines() if l.endswith('.png') and '/source/' not in l]
SKIP={'assets/enemies/dr_monkey_eat.png'}
def sh(m,dx,dy):
    o=np.zeros_like(m); H,W=m.shape[:2]
    ys=slice(max(dy,0),H+min(dy,0)); yd=slice(max(-dy,0),H+min(-dy,0))
    xs=slice(max(dx,0),W+min(dx,0)); xd=slice(max(-dx,0),W+min(-dx,0))
    o[ys,xs]=m[yd,xd]; return o
for p in sorted(fs):
    if not os.path.exists(O+p): continue
    a=np.array(Image.open(O+p).convert('RGBA')); b=np.array(Image.open(N+p).convert('RGBA'))
    if a.shape!=b.shape: continue
    fw=au.get(p,{}).get('fw',a.shape[1]); moved=[]
    if a.shape[0]<40 or fw<40: continue
    for k in range(a.shape[1]//fw):
        A=a[:,k*fw:(k+1)*fw,3]>0; Bf=b[:,k*fw:(k+1)*fw].copy(); B=Bf[...,3]>0
        if not A.any() or not B.any(): continue
        best=(-1,0,0)
        for dy in (0,):
            for dx in range(-14,15):
                s=sh(B,dx,dy); iou=(s&A).sum()/max((s|A).sum(),1)
                if iou>best[0]+1e-9 or (abs(iou-best[0])<1e-9 and abs(dx)+abs(dy)<abs(best[1])+abs(best[2])): best=(iou,dx,dy)
        iou,dx,dy=best
        if abs(dx)>=1 and p not in SKIP:
            nb=sh(Bf,dx,dy)
            # nothing may be pushed off the frame
            if (nb[...,3]>0).sum()!=B.sum(): moved.append((k,dx,dy,'CLIP')); continue
            b[:,k*fw:(k+1)*fw]=nb; moved.append((k,dx,dy,round(iou,2)))
    if moved:
        Image.fromarray(b).save(N+p); print(p,moved)
