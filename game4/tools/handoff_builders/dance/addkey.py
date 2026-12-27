# addkey.py rawdir cutdir outdir : add thin props (bow, arrows) that the cut-out model dropped, by keying the plain white
# backdrop of the raw frame; only pieces touching or near the cut-out figure are kept, floor rows excluded.
import sys,glob,os,numpy as np
from PIL import Image
from scipy import ndimage
os.makedirs(sys.argv[3],exist_ok=True)
for f in sorted(glob.glob(sys.argv[2]+'/f_*.png')):
    n=os.path.basename(f); c=np.array(Image.open(f).convert('RGBA')); r=np.array(Image.open(sys.argv[1]+'/'+n).convert('RGB')).astype(int)
    m=c[...,3]>128
    if not m.any(): continue
    bgl=np.median(r[:20].sum(-1))
    key=(bgl-r.sum(-1))>int(os.environ.get('KT',110))
    soles=np.where(m.any(1))[0].max(); key[soles-4:]=False
    near=ndimage.binary_dilation(m,iterations=int(os.environ.get('NEAR',25)))
    lab,k=ndimage.label(key,structure=np.ones((3,3)))
    ids=np.unique(lab[near&key]); ids=ids[ids>0]
    add=np.isin(lab,ids)&~m
    c[...,:3]=np.where(add[...,None],r,c[...,:3]); c[...,3]=np.where(add,255,c[...,3])
    Image.fromarray(c).save(sys.argv[3]+'/'+n)
