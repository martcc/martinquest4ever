import numpy as np,sys,json,glob
from PIL import Image
from scipy import ndimage
G='/home/user/martinquest4ever/game4/'
def fringe_mask(f,dl=55,sat=45):
    op=f[...,3]>0; rgb=f[...,:3].astype(int); L=rgb.mean(-1); S=rgb.max(-1)-rgb.min(-1)
    inner=ndimage.binary_erosion(op,np.ones((3,3)))
    edge=op&~inner
    # mean luminance of inner neighbours (8-conn)
    Lin=np.where(inner,L,0); cnt=ndimage.convolve(inner.astype(float),np.ones((3,3)),mode='constant')
    mean=ndimage.convolve(Lin,np.ones((3,3)),mode='constant')/np.maximum(cnt,1)
    mx=ndimage.maximum_filter(np.where(inner,L,-999),size=3,mode='constant',cval=-999)
    # a real fringe is a thin light rim: every inner neighbour is clearly darker
    return edge&(cnt>0)&(L>mean+dl)&(S<sat)&(L>110)&(mx<L-35)
if __name__=='__main__':
    au=json.load(open('/home/user/polish/audit.json'))
    out=[]
    for p in sys.argv[1:]:
        a=np.array(Image.open(G+p).convert('RGBA')); fw=au[p]['fw']
        tot=0;per=[]
        for k in range(a.shape[1]//fw):
            c=int(fringe_mask(a[:,k*fw:(k+1)*fw]).sum()); per.append(c); tot+=c
        out.append((tot,p,per))
    for t,p,per in sorted(out,reverse=True):
        if t: print(t,p,per if len(per)<13 else '')
