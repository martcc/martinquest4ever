"""Recolour pale background-fringe pixels on a strip's outline from the pixels just inside (alpha unchanged)."""
import numpy as np,sys
from PIL import Image
from scipy import ndimage
sys.path.insert(0,''+__import__('os').path.dirname(__file__)+'')
from fringe_scan import fringe_mask
def defringe_frame(f,passes=2):
    n=0
    for _ in range(passes):
        m=fringe_mask(f)
        if not m.any(): break
        op=f[...,3]>0; inner=ndimage.binary_erosion(op,np.ones((3,3)))
        src=inner&~m
        w=src.astype(float); k=np.ones((3,3))
        cnt=ndimage.convolve(w,k,mode='constant')
        for c in range(3):
            s=ndimage.convolve(np.where(src,f[...,c],0).astype(float),k,mode='constant')
            f[...,c]=np.where(m&(cnt>0),np.clip(s/np.maximum(cnt,1),0,255),f[...,c])
        n+=int((m&(cnt>0)).sum())
    return n
if __name__=='__main__':
    src,dst,fw=sys.argv[1],sys.argv[2],int(sys.argv[3])
    a=np.array(Image.open(src).convert('RGBA'))
    tot=0
    for k in range(a.shape[1]//fw):
        f=a[:,k*fw:(k+1)*fw]; tot+=defringe_frame(f)
    Image.fromarray(a).save(dst); print(dst,tot)
