import os, numpy as np
from PIL import Image, ImageEnhance
from scipy import ndimage
OUT='icons_out'; DST='repo/game4/assets/icons'
INK=np.array([12,10,20])
names=sorted(f[:-8] for f in os.listdir(OUT) if f.endswith('_cut.png'))
def clean_mask(m):
    for _ in range(2):
        n4=ndimage.convolve(m.astype(int),np.array([[0,1,0],[1,0,1],[0,1,0]]),mode='constant')
        n8=ndimage.convolve(m.astype(int),np.array([[1,1,1],[1,0,1],[1,1,1]]),mode='constant')
        m=(m&(n8>=1))|(~m&(n4>=3))   # drop lone pixels, fill notches
    return m
def pixel(rgba,N,pal=20):
    A=rgba[...,3]>128
    # strip the anti-aliased fringe left by the white backdrop
    # colours come only from well inside the shape, so the white fringe never shows
    C=ndimage.binary_erosion(A,iterations=3)
    C|=A&~ndimage.binary_dilation(C,iterations=4)   # thin parts keep their own colour
    lab,n=ndimage.label(A)
    if n>1:
        sz=ndimage.sum(A,lab,range(1,n+1)); A=np.isin(lab,[i+1 for i,z in enumerate(sz) if z>=0.03*sz.max()])
    ys,xs=np.where(A); y0,y1,x0,x1=ys.min(),ys.max()+1,xs.min(),xs.max()+1
    rgb=rgba[y0:y1,x0:x1,:3]; A=A[y0:y1,x0:x1]; C=C[y0:y1,x0:x1]
    h,w=A.shape; s=max(h,w); pad=int(s*0.03)+1; S=s+2*pad
    cv=np.zeros((S,S,3),np.uint8); M=np.zeros((S,S),bool); oy=(S-h)//2; ox=(S-w)//2
    cv[oy:oy+h,ox:ox+w]=rgb; M[oy:oy+h,ox:ox+w]=A
    CC=np.zeros_like(M); CC[oy:oy+h,ox:ox+w]=C
    idx=ndimage.distance_transform_edt(~CC,return_distances=False,return_indices=True)
    cv=cv[idx[0],idx[1]]   # every pixel takes the nearest object colour: no white bleeds in
    im=ImageEnhance.Contrast(ImageEnhance.Color(Image.fromarray(cv)).enhance(1.3)).enhance(1.2)
    inner=N-2
    small=np.array(im.resize((inner,inner),Image.BOX))
    al=np.array(Image.fromarray((M*255).astype(np.uint8)).resize((inner,inner),Image.BOX))
    m=al>(90 if N==16 else 110 if N<64 else 128)
    m=clean_mask(m)
    q=np.array(Image.fromarray(small).quantize(pal,method=Image.Quantize.MEDIANCUT,dither=Image.Dither.NONE).convert('RGB'))
    out=np.zeros((N,N,4),np.uint8); out[1:-1,1:-1,:3]=q; mm=np.zeros((N,N),bool); mm[1:-1,1:-1]=m
    # soft inner rim: shade the shape's own edge pixels a touch darker for weight
    rim=mm&~ndimage.binary_erosion(mm,np.array([[0,1,0],[1,1,1],[0,1,0]]))
    out[rim,:3]=(out[rim,:3]*0.82).astype(np.uint8)
    out[mm,3]=255
    # one clean, uniform 1px ink outline (4-connected: crisp pixel corners)
    ring=ndimage.binary_dilation(mm,np.array([[0,1,0],[1,1,1],[0,1,0]]))&~mm
    out[ring,:3]=INK; out[ring,3]=255
    return out
for n in names:
    rg=np.array(Image.open(f'{OUT}/{n}_cut.png').convert('RGBA'))
    for N in (16,24,32,64):
        Image.fromarray(pixel(rg,N)).save(f'{DST}/{n}_{N}.png')
pv=Image.new('RGBA',(len(names)*104,212),(22,19,33,255))
for i,n in enumerate(names):
    a=Image.open(f'{DST}/{n}_16.png').resize((96,96),Image.NEAREST); pv.paste(a,(i*104+4,4),a)
    b=Image.open(f'{DST}/{n}_24.png').resize((96,96),Image.NEAREST); pv.paste(b,(i*104+4,110),b)
pv.save('icons_all.png')
