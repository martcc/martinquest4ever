# dropspecks.py in out FW [MIN] : remove pieces smaller than MIN pixels from every frame (keeps body and staff)
import sys,numpy as np
from PIL import Image
from scipy import ndimage
a=np.array(Image.open(sys.argv[1]).convert('RGBA')); FW=int(sys.argv[3]); MIN=int(sys.argv[4]) if len(sys.argv)>4 else 20
for k in range(a.shape[1]//FW):
    s=a[:,k*FW:(k+1)*FW]; m=s[...,3]>0; lab,n=ndimage.label(m,structure=np.ones((3,3)))
    sz=ndimage.sum(m,lab,range(1,n+1)); bad=np.isin(lab,[i+1 for i,z in enumerate(sz) if z<MIN]); s[bad]=0
Image.fromarray(a).save(sys.argv[2])
