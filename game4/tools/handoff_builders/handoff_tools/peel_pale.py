# peel_pale.py in out FW ymax : peel off pale grey edge pixels (background fringe) touching transparency above row ymax; repeats until stable
import sys,numpy as np
from PIL import Image
from scipy import ndimage
a=np.array(Image.open(sys.argv[1]).convert('RGBA')); FW=int(sys.argv[3]); YM=int(sys.argv[4])
rgb=a[...,:3].astype(int); pale=(rgb.min(2)>140)&((rgb.max(2)-rgb.min(2))<45)
pale[YM:]=False
tot=0
for it in range(4):
    m=a[...,3]>0
    edge=m&ndimage.binary_dilation(~m,np.ones((3,3)))
    kill=edge&pale
    if not kill.any(): break
    a[...,3][kill]=0; tot+=kill.sum()
print('peeled',tot)
Image.fromarray(a).save(sys.argv[2])
