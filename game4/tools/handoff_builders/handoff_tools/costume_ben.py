# costume_ben.py outprefix framefile... : real video frames -> recolor + pixelate + paint Ranger costume at native res
import sys, os, numpy as np, colorsys
from PIL import Image, ImageDraw, ImageEnhance, ImageFilter
from scipy import ndimage
out=sys.argv[1]; fs=sys.argv[2:]
NH=int(os.environ.get('NH',77)); FW,FH=int(os.environ.get('FW',96)),int(os.environ.get('FH',100))
FACE=os.environ.get('FACE','right')
SHIRT=np.array([40,52,92]); PANTS=np.array([50,70,112]); SHOE=np.array([235,232,225])
def largest(m):
    lab,n=ndimage.label(m,structure=np.ones((3,3)))
    if n<=1: return m
    s=ndimage.sum(m,lab,range(1,n+1)); return lab==(1+int(np.argmax(s)))
def recolor(arr,base,lum,ref):
    return np.clip(base[None,:]*(0.55+0.9*(lum[:,None]/ref)),0,255)
def prep(f):
    im=Image.open(f).convert('RGBA'); a=np.array(im).astype(float)
    if FACE=='left': a=a[:,::-1]
    A=largest(a[...,3]>128)
    ys,xs=np.where(A); top,bot=ys.min(),ys.max(); H=bot-top
    rgb=a[...,:3]/255; r,g,b=rgb[...,0],rgb[...,1],rgb[...,2]
    mx=rgb.max(-1); mn=rgb.min(-1); v=mx; s=np.where(mx>0,(mx-mn)/np.maximum(mx,1e-6),0)
    hue=np.zeros_like(v)
    # hue in degrees (approx for warm colors)
    d=np.maximum(mx-mn,1e-6)
    hue=np.where(mx==r,60*((g-b)/d%6),np.where(mx==g,60*((b-r)/d+2),60*((r-g)/d+4)))
    Y=np.arange(a.shape[0])[:,None]*np.ones((1,a.shape[1]))
    lum=(0.3*r+0.59*g+0.11*b)*255
    skin=A&(hue<40)&(s>0.18)&(s<0.7)&(v>0.38)&(Y>top+0.06*H)
    dark=A&(v<0.32)&~skin
    shoe=A&(Y>bot-0.075*H)
    hair=A&(Y<top+0.2*H)&~skin
    shirtc=dark&((r-b)>0.035)&(Y<top+0.62*H)&~hair
    pants=dark&~shirtc&(Y>top+0.42*H)&~shoe&~hair
    shirt=shirtc.copy()
    # shirt row extents: fill "other" pixels inside torso rows between back and front dark contour
    other=A&~(skin|dark|shoe|hair)
    for yy in range(int(top+0.18*H),int(top+0.62*H)):
        xs_=np.where(shirtc[yy])[0]
        if len(xs_)>3:
            lo,hi=np.percentile(xs_,3),np.percentile(xs_,97)
            row=other[yy]&(np.arange(a.shape[1])>=lo)&(np.arange(a.shape[1])<=hi)
            shirt[yy]|=row; other[yy]&=~row
    pants|=dark&~shirt&~hair&~shoe&~pants&(Y>top+0.55*H)
    keep=A&~other
    keep=largest(keep)
    legsmask=(pants|shoe)&keep
    o=a.copy()
    o[shirt,:3]=recolor(o,SHIRT,lum[shirt],70)
    o[pants,:3]=recolor(o,PANTS,lum[pants],35)
    sh=shoe&~skin
    o[sh,:3]=np.clip(SHOE[None,:]*(0.45+0.6*lum[sh][:,None]/150),0,255)
    o[...,3]=np.where(keep,255,0)
    L=o.copy()
    lum2=lum[pants]; L[pants,:3]=np.clip(np.stack([20+0.5*lum2,28+0.6*lum2,50+0.9*lum2],-1),0,255)
    L[...,3]=np.where(legsmask,255,0)
    return Image.fromarray(o.astype(np.uint8)), (top,bot), Image.fromarray(L.astype(np.uint8))
def pixelate(im,sc,b):
    arr=np.array(im); solid=arr[...,3]>200
    idx=ndimage.distance_transform_edt(~solid,return_distances=False,return_indices=True)
    rgbim=Image.fromarray(arr[...,:3][idx[0],idx[1]])
    rgbim=ImageEnhance.Color(rgbim).enhance(1.25);rgbim=ImageEnhance.Contrast(rgbim).enhance(1.12);rgbim=ImageEnhance.Brightness(rgbim).enhance(1.06)
    w,h=int(im.width*sc),int(im.height*sc); k=max(1,int(round(1/sc)))
    srgb=np.array(rgbim.resize((w,h),Image.BOX))
    al=np.array(im.getchannel('A').resize((w,h),Image.BOX)).astype(int)
    amax=np.array(im.getchannel('A').filter(ImageFilter.MaxFilter(2*(k//2)+1)).resize((w,h),Image.BOX)).astype(int)
    alpha=np.where((al>110)|((amax>200)&(al>40)),255,0)
    alpha=np.where(largest(alpha>0),255,0)
    return np.dstack([srgb,alpha]).astype(np.uint8)
OL=(38,48,22); CL=(78,98,40); CL2=(104,128,52); CLd=(58,74,30)
BROWN=(98,62,32); BROWNd=(64,40,22); WOOD=(130,86,44)
def paint(body,phase):
    # body: FHxFW RGBA native, facing right
    A=body[...,3]>0; ys,xs=np.where(A); top,bot=ys.min(),ys.max(); H=bot-top
    def back(y):
        x=np.where(A[int(y)])[0]; return x.min() if len(x) else None
    def front(y):
        x=np.where(A[int(y)])[0]; return x.max() if len(x) else None
    neck=top+int(0.17*H); sho=top+int(0.21*H); hip=top+int(0.50*H); knee=top+int(0.70*H)
    # torso back contour from shirt rows (ignore arm swinging behind: use median of dark-ish rows)
    bx={}
    for y in range(neck,hip+1):
        row=np.where(A[y])[0]
        # torso = longest run containing the center of mass region
        runs=np.split(row,np.where(np.diff(row)>1)[0]+1)
        runs=sorted(runs,key=len)[::-1]
        bx[y]=runs[0].min()
    bvals=np.array([bx[y] for y in range(neck,hip+1)])
    bsm=ndimage.median_filter(bvals,5)
    sway=np.sin(phase*2*np.pi)
    cl=Image.new('RGBA',(FW,FH),(0,0,0,0)); d=ImageDraw.Draw(cl)
    hemy=top+int(0.74*H)+int(round(sway*0.8))
    n=len(bsm); pts=[(bsm[0]+4,neck),(bsm[0]+2,neck-5),(bsm[0]-1,neck-7),(bsm[0]-4,neck-5),(bsm[0]-5,neck-1)]
    for i in range(2,n,2):
        t=i/(n-1); pts.append((int(bsm[i]-5-round(t*3)),neck+i))
    # below hip continue straight down flaring
    pts.append((int(bsm[-1]-9-round(1.5*sway)),hemy-1)); pts.append((int(bsm[-1]-7-round(1.5*sway)),hemy+1))
    pts.append((int(bsm[-1]+2),hemy)); pts.append((int(bsm[-1]+7),hip)); pts.append((int(bsm[0]+7),neck))
    # quiver first (sits on cloak), then cloak drawn under? quiver over cloak:
    d.polygon(pts,fill=CL,outline=OL)
    # folds
    m1=n//2
    d.line([(int(bsm[m1])-2,neck+m1),(int(bsm[-1]-4-round(1.5*sway)),hemy-1)],fill=CLd)
    d.line([(int(bsm[0])-1,neck),(int(bsm[3])-1,neck+3)],fill=CL2)
    d.line([(int(bsm[0])-3,neck-4),(int(bsm[0])+1,neck-5)],fill=CL2)
    qx0,qy0=int(bsm[0])+1,sho+int(0.26*H)
    qx1,qy1=int(bsm[0])-3,neck-int(0.07*H)
    d.line([(qx0,qy0),(qx1,qy1)],fill=BROWNd,width=4)
    d.line([(qx0,qy0-1),(qx1,qy1+1)],fill=BROWN,width=2)
    d.line([(qx0-1,qy0-3),(qx1-1,qy1+3)],fill=(150,100,55),width=1)
    for dx,col in [(-2,(200,50,40)),(0,(235,235,225)),(2,(200,50,40))]:
        d.line([(qx1+dx,qy1),(qx1+dx-1,qy1-3)],fill=col)
    c=np.array(cl)
    # hood bunched at nape (drawn over hair, behind face): small blob at back of neck
    over=Image.new('RGBA',(FW,FH),(0,0,0,0)); od=ImageDraw.Draw(over)
    # strap across chest: from neck-back-top to front waist, only on torso pixels
    st=Image.new('RGBA',(FW,FH),(0,0,0,0)); sd=ImageDraw.Draw(st)
    fx=front(hip-2)
    sd.line([(bsm[0]+2,sho-1),(fx,hip-2)],fill=BROWNd,width=2)
    sa=np.array(st)
    # compose: cloak/quiver/bow behind body, strap on torso, hood over
    outa=c.copy()
    m=body[...,3]>0
    outa[m]=body[m]
    # cloak drawn over the body where it lies behind the back contour (covers bag/arm-behind junk)
    for y in range(neck-8,neck):
        xs_=np.arange(0,int(bsm[0])+2); cm=c[y,xs_,3]>0; outa[y,xs_[cm]]=c[y,xs_[cm]]
    for i,y in enumerate(range(neck,hip+1)):
        xs_=np.arange(0,bsm[i]); cm=c[y,xs_,3]>0
        outa[y,xs_[cm]]=c[y,xs_[cm]]
    sm=(sa[...,3]>0)&m
    # strap only on shirt rows
    outa[sm]=sa[sm]
    om=np.array(over)[...,3]>0
    outa[om]=np.array(over)[om]
    return outa
frames=[];raw=[];legs_raw=[];legframes=[]
for f in fs:
    im,(t,b),L=prep(f); raw.append((im,t,b)); legs_raw.append(L)
Hs=np.median([b-t for _,t,b in raw]); sc=NH/Hs
for n,(im,t,b) in enumerate(raw):
    nat=pixelate(im,sc,None)
    bb=Image.fromarray(nat).getbbox()
    small=Image.fromarray(nat).crop(bb)
    fr=np.zeros((FH,FW,4),np.uint8); F=Image.fromarray(fr)
    # anchor: head center x at FW*0.55, feet at FH-2
    a=np.array(small)[...,3]>0; ys,xs=np.where(a); hx=xs[ys<ys.min()+8].mean()
    F.alpha_composite(small,(int(round(FW*0.55-hx)),FH-2-small.height))
    frames.append(paint(np.array(F),n/len(raw)))
    ln=Image.fromarray(pixelate(legs_raw[n],sc,None)) if False else None
    Lp=legs_raw[n]; arr=np.array(Lp); 
    lw,lh=int(Lp.width*sc),int(Lp.height*sc)
    la=np.array(Lp.getchannel('A').resize((lw,lh),Image.BOX))>110
    solid=arr[...,3]>200
    idx=ndimage.distance_transform_edt(~solid,return_distances=False,return_indices=True)
    lrgb=np.array(Image.fromarray(arr[...,:3][idx[0],idx[1]]).resize((lw,lh),Image.BOX))
    LL=np.dstack([lrgb,np.where(la,255,0)]).astype(np.uint8)
    # same placement as body: body bbox bb in nat coords (nat has same size lw,lh)
    LLc=Image.fromarray(LL).crop(bb)
    G=Image.new('RGBA',(FW,FH),(0,0,0,0)); G.alpha_composite(LLc,(int(round(FW*0.55-hx)),FH-2-small.height))
    legframes.append(np.array(G))
sheet=np.concatenate(frames,1); S=Image.fromarray(sheet)
q=S.convert('RGB').quantize(48,method=Image.MEDIANCUT,dither=0).convert('RGB')
S=Image.merge('RGBA',(*q.split(),S.getchannel('A')))
if FACE=='left': pass
S.save(out+'_native.png'); Image.fromarray(np.concatenate(legframes,1)).save(out+'_legs.png'); big=S.resize((S.width*5,S.height*5),Image.NEAREST); big.save(out+'_x5.png')
