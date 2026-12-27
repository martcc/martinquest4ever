# hybrid.py costume_native.png raw_native.png FW out_prefix [hipfrac]
# Costume upper body + real legs from the video (recolored to jeans + white sneakers).
import sys,numpy as np
from PIL import Image
C=np.array(Image.open(sys.argv[1]).convert('RGBA')).astype(int); R=np.array(Image.open(sys.argv[2]).convert('RGBA')).astype(int)
FW=int(sys.argv[3]); out=sys.argv[4]; hipf=float(sys.argv[5]) if len(sys.argv)>5 else 0.50
n=C.shape[1]//FW; H=C.shape[0]; frames=[]
def head(a):
    al=a[...,3]>0; ys=np.where(al.any(1))[0]
    # head = topmost rows that are wide enough (skip bow tips)
    w=al.sum(1); rows=[y for y in ys if w[y]>=3]; y0=rows[0]
    xs=np.where(al[y0:y0+6].any(0))[0]; return y0,xs.mean()
for k in range(n):
    c=C[:,k*FW:(k+1)*FW].copy(); r=R[:,k*FW:(k+1)*FW]
    cy,cx=head(c); ry,rx=head(r)
    # shift costume so heads match
    dy,dx=int(round(ry-cy)),int(round(rx-cx)); cs=np.zeros_like(c)
    ys,xs=np.where(c[...,3]>0)
    for y,x in zip(ys,xs):
        if 0<=y+dy<H and 0<=x+dx<FW: cs[y+dy,x+dx]=c[y,x]
    ral=r[...,3]>0; rys=np.where(ral.any(1))[0]; top,bot=rys[0],rys[-1]
    lum0=r[...,:3].mean(-1); hip=None
    for y in range(int(top+(bot-top)*0.4),bot):
        row=ral[y]; 
        if row.sum()>0 and (lum0[y][row]<38).mean()>0.6: hip=y; break
    hip=hip or int(top+(bot-top)*hipf)
    # remove costume's own legs below the hip: keep only cloak-green and bow pixels
    rgb=cs[...,:3]; g=(rgb[...,1]>=rgb[...,2]+5)&(rgb[...,1]>=rgb[...,0]-25)&(rgb.sum(-1)<330)  # olive cloak
    bow=(rgb[...,0]>rgb[...,2]+40)&(rgb[...,0]>110)                                                # wood
    low=np.zeros((H,FW),bool); low[hip:]=True
    cs[low&~(g|bow),3]=0
    # recolor real legs: pants -> jeans, shoes -> white
    o=cs.copy()
    lum=r[...,:3].mean(-1)
    shoe_y=bot-int((bot-top)*0.06)
    for y in range(hip,H):
        for x in range(FW):
            if not ral[y,x]: continue
            L=lum[y,x]
            if y>=shoe_y-1 and L>70: col=(int(200+L*0.2),)*3
            elif y>=shoe_y and L<=70: col=(225,225,228)
            elif L>=45 and y<hip+6: col=tuple(r[y,x,:3])
            else: t=min(1,L/70); col=(int(34+30*t),int(52+40*t),int(92+55*t))
            o[y,x]=(*col,255)
    frames.append(o)
sheet=np.concatenate(frames,1).astype(np.uint8); Image.fromarray(sheet).save(out+'_native.png')
big=Image.fromarray(sheet).resize((sheet.shape[1]*5,H*5),Image.NEAREST); big.save(out+'_x5.png')
g=[]
for k in range(n):
    fr=big.crop((k*FW*5,0,(k+1)*FW*5,H*5)); bg=Image.new('RGBA',fr.size,(70,70,80,255)); bg.alpha_composite(fr); g.append(bg.convert('RGB'))
g[0].save(out+'.gif',save_all=True,append_images=g[1:],duration=110,loop=0)
