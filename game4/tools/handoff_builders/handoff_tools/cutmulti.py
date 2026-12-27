# cutmulti.py in.png outprefix N : rembg mask of the whole sheet, keep the N largest components, save each (sorted left->right, then top->bottom rows) as its own full-size RGBA cutout
import sys,numpy as np
from PIL import Image
from rembg import remove,new_session
from scipy import ndimage
im=Image.open(sys.argv[1]).convert('RGB'); N=int(sys.argv[3])
m=np.array(remove(im,session=new_session('birefnet-general'),only_mask=True)); b=m>128
lab,n=ndimage.label(b,structure=np.ones((3,3)))
sz=ndimage.sum(b,lab,range(1,n+1)); keep=np.argsort(sz)[::-1][:N]+1
objs=ndimage.find_objects(lab)
info=[(k,objs[k-1]) for k in keep]
rowh=im.height/ (int(sys.argv[4]) if len(sys.argv)>4 else 1)
info.sort(key=lambda t:(int(((t[1][0].start+t[1][0].stop)/2)//rowh),t[1][1].start))
for i,(k,sl) in enumerate(info):
    a=np.dstack([np.array(im),np.where(lab==k,m,0).astype(np.uint8)])
    Image.fromarray(a).save(f'{sys.argv[2]}{i}.png'); print(i,sz[k-1],sl)
