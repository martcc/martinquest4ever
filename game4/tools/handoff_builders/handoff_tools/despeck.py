# despeck.py in out FW : light/warm pixels sitting in dark areas (hair, cloak) take the color of their neighbours
import sys,numpy as np
from PIL import Image
from scipy import ndimage
a=np.array(Image.open(sys.argv[1]).convert('RGBA')).astype(int); FW=int(sys.argv[3]); H=a.shape[0]
tot=0
import os
FRONT=os.environ.get('FRONT')=='1'
for k in range(a.shape[1]//FW):
    f=a[:,k*FW:(k+1)*FW]
    o=f[...,:3]
    sk=(o[...,0]>130)&(o[...,0]>o[...,1]+25)
    lab,nl=ndimage.label(sk,structure=np.ones((3,3)))
    protect=np.isin(lab,[i+1 for i,z in enumerate(ndimage.sum(sk,lab,range(1,nl+1))) if z>=12]) if nl else sk
    m0=f[...,3]>0; ys,xs=np.where(m0); top=ys.min()
    hrows=np.arange(top,top+14)
    hx=np.median(np.where(m0[top:top+6])[1])  # head centre x
    for it in range(3):
        m=f[...,3]>0; rgb=f[...,:3].copy(); lum=rgb@np.array([.3,.59,.11])
        ch=0
        for y,x in zip(*np.where(m&~protect)):
            y0,y1,x0,x1=max(0,y-1),min(H,y+2),max(0,x-1),min(FW,x+2)
            nm=m[y0:y1,x0:x1].copy(); nm[y-y0,x-x0]=False
            if nm.sum()<2: continue
            nb=rgb[y0:y1,x0:x1][nm]; nl_=lum[y0:y1,x0:x1][nm]
            dark=nl_<75
            if dark.sum()<max(2,0.6*len(nb)): continue
            med=np.median(nb[dark],0); ml=med@[.3,.59,.11]
            if y<top+14 and (FRONT or x>=hx-1): continue          # face (front view: whole head)
            if med[2]>med[1]+3: continue                # jeans / shirt (blue), leave alone
            if lum[y,x]>ml+35 or ((rgb[y,x,0]-rgb[y,x,1])>(med[0]-med[1])+18 and lum[y,x]>ml+12):
                f[y,x,:3]=med.astype(int); ch+=1
        tot+=ch
        if ch==0: break
    a[:,k*FW:(k+1)*FW]=f
print('fixed',tot)
Image.fromarray(a.astype(np.uint8)).save(sys.argv[2])
