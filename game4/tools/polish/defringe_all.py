import numpy as np,sys,json,os
from PIL import Image
sys.path.insert(0,''+__import__('os').path.dirname(__file__)+'')
from fringe_scan import fringe_mask
from defringe import defringe_frame
G='/home/user/martinquest4ever/game4/'; OUT='/home/user/polish/defr/'
au=json.load(open('/home/user/polish/audit.json'))
SKIP=('ai_computer','spirit','laser','ghost_coc','/fx','warden','portrait','source/','bodies','blood','token','icon','hud','mary')
res=[]
for p,v in au.items():
    if not (p.startswith('assets/party/') or p.startswith('assets/enemies/')): continue
    if any(s in p for s in SKIP): continue
    fw=v['fw']; a=np.array(Image.open(G+p).convert('RGBA')); b=a.copy(); tot=0
    for k in range(a.shape[1]//fw):
        f=b[:,k*fw:(k+1)*fw]; m0=fringe_mask(f.copy())
        n=defringe_frame(f)
        if n:
            ch=np.any(f!=a[:,k*fw:(k+1)*fw],-1)
            ys=np.nonzero(a[:,k*fw:(k+1)*fw,3].any(1))[0]; keep=np.zeros_like(ch)
            keep[ys.max()-7:]=True                      # white sneakers / feet
            if 'joseph' in p: keep[:ys.min()+8]=True    # white kippah
            f[keep&ch]=a[:,k*fw:(k+1)*fw][keep&ch]; ch&=~keep
            pal=np.unique(a[:,k*fw:(k+1)*fw][(a[:,k*fw:(k+1)*fw,3]>0)&~ch][:,:3],axis=0).astype(int)
            if len(pal):
                px=f[ch][:,:3].astype(int); d=((px[:,None,:]-pal[None])**2).sum(-1)
                f[...,:3][ch]=pal[d.argmin(1)].astype(np.uint8)
            tot+=int(ch.sum())
    if tot:
        os.makedirs(os.path.dirname(OUT+p),exist_ok=True); Image.fromarray(b).save(OUT+p); res.append((tot,p))
for t,p in sorted(res,reverse=True): print(t,p)
print(len(res),'files')
