# glowtip.py in out FW : finds the staff head (pixels right of the hair, near the top) and paints a glowing orb on it
import sys,numpy as np
from PIL import Image
a=np.array(Image.open(sys.argv[1]).convert('RGBA')).astype(int); FW=int(sys.argv[3])
core=(255,252,225); mid=(255,236,140); outer=(250,200,70)
for k in range(a.shape[1]//FW):
    s=a[:,k*FW:(k+1)*FW]; m=s[...,3]>0
    ys,xs=np.where(m); top=ys.min()
    r,g,b=s[...,0],s[...,1],s[...,2]
    hair=m&(r>120)&(r>g*1.5)&(r>b*1.8)
    hx=np.where(hair)[1].max()
    cand=m.copy(); cand[:, :hx+3]=False; cand[top+28:]=False
    cy,cx=np.where(cand)
    ty=cy.min(); sel=cy<=ty+2; tx=int(round(cx[sel].mean())); ty=ty+1
    for y in range(ty-4,ty+5):
        for x in range(tx-4,tx+5):
            if not(0<=y<s.shape[0] and 0<=x<FW): continue
            d=((y-ty)**2+(x-tx)**2)**.5
            if d<=1.2: s[y,x]=(*core,255)
            elif d<=2.3: s[y,x]=(*mid,255)
            elif d<=3.3 and (not m[y,x] or (x>hx+1)): s[y,x]=(*outer,255)
    print(k,'tip',tx,ty)
Image.fromarray(a.astype(np.uint8)).save(sys.argv[2])
