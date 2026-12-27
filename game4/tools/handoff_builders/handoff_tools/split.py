# split.py img n outdir [model] -> n RGBA cutouts f_000.. by connected components
import sys,os,numpy as np
from PIL import Image
from rembg import remove,new_session
from scipy import ndimage
src,n,od=sys.argv[1],int(sys.argv[2]),sys.argv[3]; model=sys.argv[4] if len(sys.argv)>4 else 'birefnet-general'
os.makedirs(od,exist_ok=True)
im=Image.open(src).convert('RGB'); a=np.array(im)
m=np.array(remove(im,session=new_session(model),only_mask=True)); m[:int(__import__('os').environ.get('TOPCUT',40))]=0; m[-10:]=0
b=m>60; lab,k=ndimage.label(b,structure=np.ones((3,3))); sz=ndimage.sum(b,lab,range(1,k+1))
order=np.argsort(sz)[::-1]; H0=b.shape[0]
figs=sorted(order[:n],key=lambda i:(int(ndimage.center_of_mass(b,lab,i+1)[0]>H0/2),ndimage.center_of_mass(b,lab,i+1)[1]))
fc=[ndimage.center_of_mass(b,lab,i+1)[1] for i in figs]
assign={f:j for j,f in enumerate(figs)}
for i in order[n:]:
    if sz[i]<150: continue
    cy,cx=ndimage.center_of_mass(b,lab,i+1); fcy=[ndimage.center_of_mass(b,lab,f+1)[0] for f in figs]; assign[i]=int(np.argmin([abs(cx-c)+abs(cy-d) for c,d in zip(fc,fcy)]))
print('sizes',[int(sz[i]) for i in figs],'extra',len(assign)-n)
for j in range(n):
    ids=[i+1 for i,v in assign.items() if v==j]; keep=ndimage.binary_dilation(np.isin(lab,ids),iterations=1)
    Image.fromarray(np.dstack([a,np.where(keep,m,0)]).astype(np.uint8)).save(f'{od}/f_{j:03d}.png')
