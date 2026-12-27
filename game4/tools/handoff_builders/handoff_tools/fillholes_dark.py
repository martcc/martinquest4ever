# fillholes_dark.py in out [lum_max] : fill only alpha holes whose surrounding ring is mostly dark (logos/numbers on a dark shirt), leave real background gaps open
import sys,numpy as np
from PIL import Image
from scipy import ndimage
LM=float(sys.argv[3]) if len(sys.argv)>3 else 70
a=np.array(Image.open(sys.argv[1]).convert('RGBA')); m=a[...,3]>128
h=ndimage.binary_fill_holes(m)&~m
lab,n=ndimage.label(h); lum=a[...,:3].astype(float)@[0.299,0.587,0.114]
kept=0
for k in range(1,n+1):
    c=lab==k; ring=ndimage.binary_dilation(c,iterations=3)&~c&m
    if ring.sum()==0: continue
    if (lum[ring]<LM).mean()>0.85: a[...,3][c]=255; kept+=c.sum()
# also drop partial alpha inside holes: make sure the hole pixels that stay open are fully transparent
print(sys.argv[1],'holes',n,'filled px',kept)
Image.fromarray(a).save(sys.argv[2])
