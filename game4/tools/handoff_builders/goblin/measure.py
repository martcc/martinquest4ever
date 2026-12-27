import glob, numpy as np
from PIL import Image
for f in sorted(glob.glob('cut/sheet*_?.png')):
    a = np.asarray(Image.open(f)).astype(int)
    r,g,b,al = a[...,0],a[...,1],a[...,2],a[...,3]
    purple = (al>200)&(b>r)&(r>g+10)&(b<140)
    green = (al>200)&(g>r+10)&(g>b+15)   # skin
    print(f, a.shape[1], a.shape[0], 'shirt', purple.sum(), 'sqrt', int(purple.sum()**.5), 'skin', green.sum())
