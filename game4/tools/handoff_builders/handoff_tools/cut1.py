# cut1.py in.png out.png [model] : RGBA cutout of one image, keeping the largest piece plus nearby parts
import sys,numpy as np
from PIL import Image
from rembg import remove,new_session
from scipy import ndimage
im=Image.open(sys.argv[1]).convert('RGB')
m=np.array(remove(im,session=new_session(sys.argv[3] if len(sys.argv)>3 else 'birefnet-general'),only_mask=True))
b=m>60; lab,n=ndimage.label(b,structure=np.ones((3,3))); sz=ndimage.sum(b,lab,range(1,n+1))
keep=np.isin(lab,[i+1 for i,z in enumerate(sz) if z>=150])
Image.fromarray(np.dstack([np.array(im),np.where(keep,m,0)]).astype(np.uint8)).save(sys.argv[2])
