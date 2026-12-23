import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage
import sys; sys.path.insert(0, "."); from peel import peel
def poly_mask(shape, pts):
    im=Image.new('L',(shape[1],shape[0]),0); ImageDraw.Draw(im).polygon(pts,fill=1); return np.array(im)>0
def clean(a):
    m=a[...,3]>0
    m=ndimage.binary_opening(m,np.ones((3,3)))
    lab,n=ndimage.label(m)
    if n>1:
        sz=ndimage.sum(m,lab,range(1,n+1)); m=np.isin(lab,[i+1 for i,z in enumerate(sz) if z>=0.03*sz.max()])
    a[...,3]=m*255; return a
def drop_in(a, pts, sat=30, lum=140):
    rgb=a[...,:3].astype(int); L=rgb.mean(2); S=rgb.max(2)-rgb.min(2)
    k=poly_mask(a.shape,pts)&(S<=sat)&(L>=lum); a[k,3]=0; return a
def drop_holes(a, lum=225, sat=22, minsz=30):
    rgb=a[...,:3].astype(int); L=rgb.mean(2); S=rgb.max(2)-rgb.min(2)
    w=(a[...,3]>0)&(L>=lum)&(S<=sat); lab,n=ndimage.label(w)
    for i in range(1,n+1):
        if (lab==i).sum()>=minsz: a[lab==i,3]=0
    return a
L=lambda n: np.array(Image.open(f'cuts_bak/{n}_cut.png').convert('RGBA'))
out={}
out['whistle']=drop_in(L('whistle'),[(55,168),(70,172),(100,184),(130,192),(150,198),(165,199),(185,193),(205,190),(205,225),(55,225)],sat=20,lum=150)
out['whistle']=drop_in(out['whistle'],[(12,22),(115,22),(115,95),(12,95)],sat=30,lum=170)
out['sneaker']=drop_in(L('sneaker'),[(100,192),(140,191),(160,190),(185,186),(205,180),(222,173),(232,168),(245,165),(245,215),(100,215)],sat=32,lum=40)
out['power_cell']=drop_in(L('power_cell'),[(188,145),(215,145),(215,205),(110,205),(110,195),(140,185),(165,175),(185,162)],sat=20,lum=140)
out['silver']=drop_in(L('silver'),[(163,135),(190,135),(190,190),(60,190),(60,178),(100,178),(150,172),(160,165)],sat=20,lum=140)
out['potion']=drop_in(L('potion'),[(60,199),(180,199),(180,215),(60,215)],sat=80,lum=130)
out['banana']=drop_in(peel(L('banana'),sat_max=60,lum_min=120),[(40,192),(110,188),(110,215),(40,215)],sat=90,lum=100)
b=peel(L('bash'),sat_max=25,lum_min=170,y0=0.6); b[170:,:,3]=0; out['bash']=drop_in(b,[(215,158),(245,158),(245,175),(215,175)],sat=40,lum=60)
out['key']=drop_holes(peel(L('key'),sat_max=20,lum_min=150))
n=L('note'); n[167:,135:,3]=0; out['note']=n
for k,v in out.items():
    Image.fromarray(clean(v)).save(f'icons_out/{k}_cut.png')
names=list(out)
sh=Image.new('RGBA',(len(names)*250,250),(30,30,60,255))
for i,k in enumerate(names):
    a=Image.open(f'icons_out/{k}_cut.png'); sh.paste(a,(i*250,0),a)
sh=sh.resize((sh.width*2//1,500),Image.NEAREST); sh.save('fixed_cuts.png')

# enclosed background holes: open them
def hole_at(a, box, lum=215, sat=28):
    rgb=a[...,:3].astype(int); Lm=rgb.mean(2); S=rgb.max(2)-rgb.min(2)
    w=(a[...,3]>0)&(Lm>=lum)&(S<=sat); lab,k=ndimage.label(w)
    x0,y0,x1,y1=box; ids=set(np.unique(lab[y0:y1+1,x0:x1+1]))-{0}
    for i in ids: a[lab==i,3]=0
    return a
H={'backpack':[(129,29,142,43)],'backshot':[(118,76,127,90)],'bow':[(97,110,133,140)],'power_cell':[(37,139,61,167),(57,169,90,186)]}
for k,boxes in H.items():
    a=np.array(Image.open(f'icons_out/{k}_cut.png').convert('RGBA')) if k in out else L(k)
    for b in boxes: a=hole_at(a,b)
    Image.fromarray(clean(a)).save(f'icons_out/{k}_cut.png')
Image.fromarray(L('sword')).save('icons_out/sword_cut.png')
