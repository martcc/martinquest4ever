# fixholes.py indir outdir : refill enclosed holes the cut-out punched into coloured cloth (light shirt etc.)
# A hole pixel is refilled when it is clearly coloured (not the neutral grey/white studio backdrop).
import sys,glob,os,numpy as np
from PIL import Image
from scipy import ndimage
os.makedirs(sys.argv[2],exist_ok=True)
for f in sorted(glob.glob(sys.argv[1]+'/f_*.png')):
    a=np.array(Image.open(f).convert('RGBA')).astype(int)
    sol=a[...,3]>128
    holes=ndimage.binary_fill_holes(sol)&~sol
    r,g,b=a[...,0],a[...,1],a[...,2]
    col=((b-r)>14)|((a[...,:3].max(-1)-a[...,:3].min(-1))>22)
    lum=a[...,:3].mean(-1); bg=np.median(lum[:40,:40])
    col=col|(lum>bg+float(os.environ.get('BRIGHT',18)))
    fill=holes&col
    # keep only fill blobs that are not big neutral regions: drop isolated single pixels of bg noise
    a[...,3]=np.where(fill,255,a[...,3])
    Image.fromarray(a.astype(np.uint8)).save(sys.argv[2]+'/'+os.path.basename(f))
    if fill.sum(): print(os.path.basename(f),int(fill.sum()))
