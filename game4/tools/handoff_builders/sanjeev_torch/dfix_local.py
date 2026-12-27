# dfix.py in out FW frames(comma, or all) : repaint the back "D" as a clean pixel glyph
# local copy of Handoff tools/dfix.py with XMAX: only look for the old D left of column XMAX (skips a pale hand/torch grip)
import sys,numpy as np
from PIL import Image
from scipy import ndimage
G=["XXXX.","XX.XX","XX.XX","XX.XX","XX.XX","XX.XX","XX.XX","XX.XX","XXXX."]
W=np.array([238,236,226]);
a=np.array(Image.open(sys.argv[1]).convert('RGBA')).astype(int);FW=int(sys.argv[3])
fr=range(a.shape[1]//FW) if sys.argv[4]=='all' else [int(v) for v in sys.argv[4].split(',')]
for k in fr:
    f=a[:,k*FW:(k+1)*FW];m=f[...,3]>0
    ys,xs=np.nonzero(m);top,bot=ys.min(),ys.max()
    rgb=f[...,:3];pale=m&(rgb.min(-1)>120)&((rgb.max(-1)-rgb.min(-1))<90)
    pale[int(top+0.62*(bot-top)):]=False; pale[:int(top+0.18*(bot-top))]=False
    import os as _o
    if _o.environ.get("XMAX"): pale[:,int(_o.environ["XMAX"]):]=False
    lab,n=ndimage.label(pale,np.ones((3,3)))
    if n==0: print(k,'no D');continue
    s=ndimage.sum(pale,lab,range(1,n+1));j=int(np.argmax(s))+1
    py,px=np.nonzero(lab==j);cy=(py.min()+py.max())/2
    # wipe the old letter (and grayish blend around it) to robe blue
    zone=np.zeros_like(m);zone[py.min()-1:py.max()+2,max(0,px.min()-2):px.max()+3]=True
    blue=m&(rgb[...,2]>rgb[...,0]+40)&~zone
    near=blue[py.min()-3:py.max()+4,max(0,px.min()-6):px.max()+7]
    nb=rgb[py.min()-3:py.max()+4,max(0,px.min()-6):px.max()+7][near]
    base=np.median(nb,0).astype(int) if len(nb) else np.array([20,60,150])
    dark=(base*0.72).astype(int)
    wipe=zone&m&~((rgb[...,2]>rgb[...,0]+40)&(rgb.min(-1)<120))
    rgb[wipe]=base
    extra=pale&(rgb.min(-1)>150)&(np.arange(FW)[None,:]<px.max()+3)
    rgb[extra]=base
    # place glyph: top so it's centred on the old letter, left at the back edge +1
    t=int(round(cy-4))
    import os
    if os.environ.get('DOFF'): t=top+int(os.environ['DOFF'])
    for left0 in range(px.min()-2,px.max()+3):
        ok=all(m[t+r,left0+c] for r,row in enumerate(G) for c,ch in enumerate(row) if ch=='X')
        # keep one robe pixel between letter and the outline where possible
        if ok and m[t+4,left0-1]: break
    else:
        left0=px.min()
    for r,row in enumerate(G):
        for c,ch in enumerate(row):
            y,x=t+r,left0+c
            if not m[y,x]: continue
            rgb[y,x]=W if ch=='X' else dark
    print(k,'D at',t,left0)
    a[:,k*FW:(k+1)*FW]=f
Image.fromarray(a.astype(np.uint8)).save(sys.argv[2])
