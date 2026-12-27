# defringe.py in.png out.png FW : recolor edge pixels that are warmer/lighter than the interior next to them
import sys,numpy as np
from PIL import Image
from scipy import ndimage
a=np.array(Image.open(sys.argv[1]).convert('RGBA')).astype(int); FW=int(sys.argv[3])
H,W=a.shape[:2]; tot=0
for k in range(W//FW):
    f=a[:,k*FW:(k+1)*FW]
    o=f[...,:3]
    sk=(o[...,0]>130)&(o[...,0]>o[...,1]+25)
    lab,nl=ndimage.label(sk,structure=np.ones((3,3)))
    protect=np.isin(lab,[i+1 for i,z in enumerate(ndimage.sum(sk,lab,range(1,nl+1))) if z>=10]) if nl else sk
    protect=ndimage.binary_dilation(protect,np.ones((3,3)))
    for depth in range(1):
        m=f[...,3]>0
        inner=ndimage.binary_erosion(m,np.ones((3,3)),iterations=1+depth)
        edge=m&~ndimage.binary_erosion(m,np.ones((3,3)),iterations=1+depth) if depth==0 else m&~inner&ndimage.binary_dilation(~ndimage.binary_erosion(m,np.ones((3,3)),iterations=depth),np.ones((3,3)))
        rgb=f[...,:3].astype(float)
        changed=0
        for y,x in zip(*np.where(edge)):
            y0,y1,x0,x1=max(0,y-3),min(H,y+4),max(0,x-3),min(FW,x+4)
            im=inner[y0:y1,x0:x1]
            if im.sum()<3: continue
            nb=rgb[y0:y1,x0:x1][im]; med=np.median(nb,0)
            p=rgb[y,x]
            warm=(p[0]-p[1])-(med[0]-med[1])
            light=(p@[.3,.59,.11])-(med@[.3,.59,.11])
            pl=p@[.3,.59,.11]; ml=med@[.3,.59,.11]
            if ml>85 or pl>125 or protect[y,x]: continue
            if (warm>10 and light>-15) or light>30:
                f[y,x,:3]=med.astype(int); changed+=1
        tot+=changed
    a[:,k*FW:(k+1)*FW]=f
print('recolored',tot)
Image.fromarray(a.astype(np.uint8)).save(sys.argv[2])
