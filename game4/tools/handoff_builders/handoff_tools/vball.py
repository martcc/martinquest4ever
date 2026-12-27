# vball.py in out FW "x,y;x,y;...|-" : erase pale ball remnants above the shoes, draw a pixel volleyball per frame ('-' = none)
import sys,numpy as np
from PIL import Image
from scipy import ndimage
a=np.array(Image.open(sys.argv[1]).convert('RGBA')).astype(int); FW=int(sys.argv[3]); R=float(sys.argv[5]) if len(sys.argv)>5 else 4.2
pos=sys.argv[4].split(';')
for i,p in enumerate(pos):
    f=a[:,i*FW:(i+1)*FW]; m=(f[...,3]>0)&(f[...,:3].min(2)>150); m[85:]=False
    l,n=ndimage.label(m,np.ones((3,3)))
    if __import__('os').environ.get('ERASE','1')=='0': n=0
    for k in range(1,n+1):
        if (l==k).sum()<=20: f[ndimage.binary_dilation(l==k)&(f[...,3]>0)&(f[...,:3].min(2)>120)]=0
    if p=='-': continue
    cx,cy=map(float,p.split(','))
    for y in range(int(cy-R-1),int(cy+R+2)):
        for x in range(int(cx-R-1),int(cx+R+2)):
            d=np.hypot(x-cx,y-cy)
            if d>R or not(0<=y<f.shape[0] and 0<=x<FW): continue
            c=(242,240,232)
            if (x-cx)+(y-cy)>R*0.6: c=(205,203,196)
            if abs((x-cx)-0.6*(y-cy))<0.6 or abs(np.hypot(x-cx+R*1.4,y-cy)-R*1.25)<0.5: c=(178,176,170)
            if d>R-1: c=(140,140,146)
            f[y,x]=(*c,255)
    a[:,i*FW:(i+1)*FW]=f
Image.fromarray(a.astype(np.uint8)).save(sys.argv[2])
