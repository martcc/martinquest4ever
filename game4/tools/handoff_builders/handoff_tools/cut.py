# usage: cut.py indir outdir [model]  -> RGBA cutouts of the largest person
import sys,glob,os,numpy as np
from PIL import Image
from rembg import remove,new_session
from scipy import ndimage
ind,outd=sys.argv[1],sys.argv[2]; model=sys.argv[3] if len(sys.argv)>3 else 'u2net_human_seg'
os.makedirs(outd,exist_ok=True); s=new_session(model)
for f in sorted(glob.glob(ind+'/f_*.png')):
    im=Image.open(f).convert('RGB')
    m=np.array(remove(im,session=s,only_mask=True))
    b=m>128
    lab,n=ndimage.label(b)
    if n==0: continue
    sizes=ndimage.sum(b,lab,range(1,n+1)); keep=lab==(np.argmax(sizes)+1)
    a=np.where(keep,m,0).astype(np.uint8)
    rgba=np.dstack([np.array(im),a])
    Image.fromarray(rgba).save(outd+'/'+os.path.basename(f))
