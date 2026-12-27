"""Swap the isnet alpha of every cached cut for birefnet's, in a target tree (default: /home/user/repro/game4).
new alpha = birefnet mask >= 128, limited to the old cut grown by R px (so figure ownership and splits stay put).
RGB always comes from the untouched raw render."""
import json,os,sys,glob
import numpy as np
from PIL import Image
from scipy import ndimage
SRC='/home/user/martinquest4ever/game4/'
DST=sys.argv[1] if len(sys.argv)>1 else '/home/user/repro/game4/'
R=12
def grow(a,r): return ndimage.binary_dilation(a,structure=np.ones((3,3)),iterations=r)
def mask_for(raw,x0,y0,w,h):
    p='/home/user/polish/masks/'+raw.replace('/','__')+'.png'
    if not os.path.exists(p): return None
    m=np.array(Image.open(p).convert('L'))
    return m[y0:y0+h,x0:x0+w]
def rawrgb(raw,x0,y0,w,h):
    return np.array(Image.open(SRC+raw).convert('RGB'))[y0:y0+h,x0:x0+w]
log=[]
def redo(cutpath,info):
    old=np.array(Image.open(SRC+cutpath).convert('RGBA')); h,w=old.shape[:2]
    m=mask_for(info['raw'],info['x0'],info['y0'],w,h)
    if m is None: log.append(('nomask',cutpath)); return None
    rgb=rawrgb(info['raw'],info['x0'],info['y0'],w,h)
    newa=(m>=128)&grow(old[...,3]>0,R)
    out=np.zeros((h,w,4),np.uint8); out[...,:3]=rgb; out[...,3]=np.where(newa,255,0)
    # keep birefnet's soft edge as alpha so the builders' own thresholds work like before
    soft=np.where(grow(newa,1)&(m>0)&~newa, m, 0)
    out[...,3]=np.where(newa,np.maximum(m,128),soft).astype(np.uint8)
    out[out[...,3]==0,:3]=0
    Image.fromarray(out).save(DST+cutpath)
    log.append(('ok',cutpath,int((old[...,3]>0).sum()),int((out[...,3]>0).sum())))
    return out,old
full=json.load(open('/home/user/polish/fullmatch.json')); caches=json.load(open('/home/user/polish/cutmatch.json'))
for k,v in caches.items():
    if v['err'] is None or v['err']>3: continue
    redo(k,v)
for k,v in full.items():
    if any(s in k for s in ['warden','memory_unlock','party/source/martin']): continue
    r=redo(k,v)
    if r is None: continue
    new,old=r
    d=os.path.dirname(k); name=os.path.basename(k)[:-len('_full.png')]
    bp=SRC+d+f'/{name}_boxes.json'
    if not os.path.exists(bp): log.append(('noboxes',k)); continue
    boxes=json.load(open(bp))
    for i,(x0,y0,x1,y1) in enumerate(boxes):
        fp=f'{d}/{name}_{i}.png'
        if not os.path.exists(SRC+fp): continue
        of=np.array(Image.open(SRC+fp).convert('RGBA'))
        if of.shape[:2]!=(y1-y0,x1-x0): log.append(('boxsize',fp)); continue
        own=grow(of[...,3]>0,R)
        nf=new[y0:y1,x0:x1].copy(); nf[~own]=0
        Image.fromarray(nf).save(DST+fp)
for l in log: print(*l)
