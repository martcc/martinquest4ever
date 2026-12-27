# thicken.py in.png out.png [R] : thin parts of the cutout (staff shaft, wing tips) are widened so they survive pixelation
import sys,numpy as np
from PIL import Image
from scipy import ndimage
a=np.array(Image.open(sys.argv[1]).convert('RGBA'))
R=int(sys.argv[3]) if len(sys.argv)>3 else 2
m=a[...,3]>128
op=ndimage.binary_opening(m,np.ones((7,7)))
thin=m&~ndimage.binary_dilation(op,iterations=1)
lab,n=ndimage.label(thin,structure=np.ones((3,3))); sz=ndimage.sum(thin,lab,range(1,n+1))
thin=np.isin(lab,[i+1 for i,z in enumerate(sz) if z>=25])
import os
grow=ndimage.binary_dilation(thin,np.ones((2*R+1,2*R+1)) if os.environ.get('SQ') else np.ones((1,2*R+1)))&~m
idx=ndimage.distance_transform_edt(~m,return_distances=False,return_indices=True)
a[grow,:3]=a[idx[0],idx[1]][grow,:3]; a[grow,3]=255
Image.fromarray(a).save(sys.argv[2])
