# pix.py out_prefix native_h frame1 frame2 ...  -> native sheet + x5 sheet + gif
import os
import sys,numpy as np
from PIL import Image
out=sys.argv[1]; NH=int(sys.argv[2]); fs=sys.argv[3:]
ims=[Image.open(f).convert('RGBA') for f in fs]
bbs=[i.getchannel('A').point(lambda v:255 if v>128 else 0).getbbox() for i in ims]
def headtop(im):
    a=np.array(im.getchannel('A'))>128; w=a.sum(1); ys=np.where(w>max(8,0.12*w.max()))[0]; return ys[0]
H=np.median([b[3]-headtop(im) for im,b in zip(ims,bbs)]); sc=NH/H
NHL=[float(v) for v in os.environ['NHLIST'].split(',')] if os.environ.get('NHLIST') else None
import os
FW,FH=int(os.environ.get('FW',80)),int(os.environ.get('FH',92))
frames=[]
for fi,(im,b) in enumerate(zip(ims,bbs)):
    if NHL: sc=NHL[fi]/(b[3]-headtop(im))
    if os.environ.get('SC'): sc=float(os.environ['SC'])
    w,h=int(im.width*sc),int(im.height*sc)
    from PIL import ImageEnhance, ImageFilter
    from scipy import ndimage
    arr=np.array(im); A=arr[...,3]
    solid=A>200
    E=int(os.environ.get('ERODE',0))
    if E:
        core=ndimage.binary_erosion(solid,np.ones((3,3)),iterations=E)
        thin=solid&~ndimage.binary_dilation(core,np.ones((3,3)),iterations=E+1)
        solid=core|thin
    idx=ndimage.distance_transform_edt(~solid,return_distances=False,return_indices=True)
    rgb=arr[...,:3][idx[0],idx[1]]
    rgbim=Image.fromarray(rgb)
    rgbim=ImageEnhance.Color(rgbim).enhance(float(os.environ.get('SAT',1.3)));rgbim=ImageEnhance.Contrast(rgbim).enhance(1.12);rgbim=ImageEnhance.Brightness(rgbim).enhance(float(os.environ.get('BRI',1.08)))
    srgb=np.array(rgbim.resize((w,h),Image.BOX))
    k=max(1,int(round(1/sc)))
    al=np.array(im.getchannel('A').resize((w,h),Image.BOX)).astype(int)
    amax=np.array(im.getchannel('A').filter(ImageFilter.MaxFilter(2*(k//2)+1)).resize((w,h),Image.BOX)).astype(int)
    alpha=np.where((al>int(os.environ.get("ATH",100)))|((amax>200)&(al>30)),255,0)
    lab,nl=ndimage.label(alpha>0,structure=np.ones((3,3)))
    if nl>1:
        szs=ndimage.sum(alpha>0,lab,range(1,nl+1)); alpha=np.where(np.isin(lab,[i+1 for i,z in enumerate(szs) if z>=int(os.environ.get('MINC',4))]),alpha,0)
    small=Image.fromarray(np.dstack([srgb,alpha]).astype(np.uint8))
    cx=(b[0]+b[2])/2*sc; bot=b[3]*sc
    if os.environ.get('AX'): cx=float(os.environ['AX'])*sc; bot=float(os.environ['AY'])*sc
    if os.environ.get('ANCHOR')=='torso':
        A_=np.array(im.getchannel('A'))>128; ht=headtop(im); Hh=b[3]-ht
        band=A_[int(ht+0.25*Hh):int(ht+0.45*Hh)]
        xs_=np.where(band.any(0))[0]
        # torso: median of per-row run that contains the row's centre of mass
        cols=[]
        for r in band:
            x=np.where(r)[0]
            if len(x): cols.append(np.median(x))
        cx=np.median(cols)*sc
    f=Image.new('RGBA',(FW,FH),(0,0,0,0))
    f.alpha_composite(small,(int(round(FW/2-cx)),int(round(FH-2-bot))))
    frames.append(f)
sheet=Image.new('RGBA',(FW*len(frames),FH))
for k,f in enumerate(frames): sheet.alpha_composite(f,(k*FW,0))
# shared palette for consistency
q=sheet.convert('RGB').quantize(48,method=Image.MEDIANCUT,dither=0).convert('RGB')
sheet=Image.merge('RGBA',(*q.split(),sheet.getchannel('A')))
sheet.save(out+'_native.png'); big=sheet.resize((sheet.width*5,sheet.height*5),Image.NEAREST); big.save(out+'_x5.png')
g=[]
for k in range(len(frames)):
    fr=big.crop((k*FW*5,0,k*FW*5+FW*5,FH*5)); bg=Image.new('RGBA',fr.size,(70,70,80,255)); bg.alpha_composite(fr); g.append(bg.convert('RGB'))
g[0].save(out+'.gif',save_all=True,append_images=g[1:],duration=int(sys.argv[0] and 110),loop=0)
