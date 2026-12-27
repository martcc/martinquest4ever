import sys, numpy as np
from PIL import Image, ImageEnhance
from scipy import ndimage
SRC='icons_src'; OUT='icons_out'
picks={'heart':('sB',0,0),'sneaker':('sB',0,1),'crystal':('sB',0,2),'brain':('sA',1,0),'helmet':('sB',1,1),
 'sword':('sA',1,2),'backpack':('sB',2,0),'halo':('sA',2,1),'stars':('sA',2,2)}
OPT={'sneaker':(243,12,True),'halo':(222,26,False)}
X0,X1,H=399,1170,772
def cell(sh,r,c):
    im=Image.open(f'{SRC}/{sh}.jpg').convert('RGB')
    cw=(X1-X0)/3; ch=H/3
    box=(int(X0+c*cw)+6,int(r*ch)+6,int(X0+(c+1)*cw)-6,int((r+1)*ch)-6)
    return im.crop(box)
def cutout(im,lt=222,st=26,fill=True):
    a=np.array(im).astype(int)
    # background = near-white/light-grey connected to the border
    lum=a.mean(2); sat=a.max(2)-a.min(2)
    bgish=(lum>lt)&(sat<st)
    lab,n=ndimage.label(bgish)
    border=set(np.unique(np.concatenate([lab[0],lab[-1],lab[:,0],lab[:,-1]])))-{0}
    bg=np.isin(lab,list(border))
    fg=~bg if fill else ~bgish
    fg=ndimage.binary_opening(fg,np.ones((3,3)))
    lab,n=ndimage.label(fg)
    if n>1:
        sz=ndimage.sum(fg,lab,range(1,n+1)); keep=[i+1 for i,z in enumerate(sz) if z>=0.02*sz.max()]
        fg=np.isin(lab,keep)
    fg=ndimage.binary_closing(fg,np.ones((5,5)))
    if fill: fg=ndimage.binary_fill_holes(fg)
    return np.dstack([a,fg*255]).astype(np.uint8)
def pixel(rgba,N,pal=20):
    A=rgba[...,3]>128
    ys,xs=np.where(A); y0,y1,x0,x1=ys.min(),ys.max()+1,xs.min(),xs.max()+1
    rgba=rgba[y0:y1,x0:x1]; A=A[y0:y1,x0:x1]
    h,w=A.shape; s=max(h,w); pad=int(s*0.04)+1; S=s+2*pad
    canvas=np.zeros((S,S,4),np.uint8); oy=(S-h)//2; ox=(S-w)//2
    canvas[oy:oy+h,ox:ox+w]=rgba
    A=canvas[...,3]>128
    idx=ndimage.distance_transform_edt(~A,return_distances=False,return_indices=True)
    rgb=canvas[...,:3][idx[0],idx[1]]
    im=Image.fromarray(rgb); im=ImageEnhance.Color(im).enhance(1.35); im=ImageEnhance.Contrast(im).enhance(1.2)
    inner=N-2
    small=np.array(im.resize((inner,inner),Image.BOX))
    al=np.array(Image.fromarray((A*255).astype(np.uint8)).resize((inner,inner),Image.BOX))>110
    q=Image.fromarray(small).quantize(pal,method=Image.Quantize.MEDIANCUT,dither=Image.Dither.NONE).convert('RGB')
    q=np.array(q)
    out=np.zeros((N,N,4),np.uint8); out[1:-1,1:-1,:3]=q; out[1:-1,1:-1,3]=al*255
    # dark outline around the shape
    m=out[...,3]>0; ring=ndimage.binary_dilation(m,np.ones((3,3)))&~m
    # outline colour: darkened local colour
    near=ndimage.distance_transform_edt(~m,return_distances=False,return_indices=True)
    col=out[...,:3][near[0],near[1]].astype(int)//5
    out[ring,:3]=np.clip(col[ring]+np.array([10,8,16]),0,255); out[ring,3]=255
    return out
for name,(sh,r,c) in picks.items():
    rg=cutout(cell(sh,r,c),*OPT.get(name,()))
    Image.fromarray(rg).save(f'{OUT}/{name}_cut.png')
    for N in (16,24,32):
        Image.fromarray(pixel(rg,N)).save(f'{OUT}/{name}_{N}.png')
# preview: on two backgrounds, x4
names=list(picks)
pv=Image.new('RGBA',(len(names)*140,300),(26,22,38,255))
for i,n in enumerate(names):
    a=Image.open(f'{OUT}/{n}_32.png').resize((128,128),Image.NEAREST); pv.paste(a,(i*140+6,6),a)
    b=Image.open(f'{OUT}/{n}_24.png').resize((96,96),Image.NEAREST); pv.paste(b,(i*140+20,150),b)
    cut=Image.open(f'{OUT}/{n}_cut.png'); cut.thumbnail((48,48)); pv.paste(cut,(i*140+80,250),cut)
pv.save('icons_preview2.png')
