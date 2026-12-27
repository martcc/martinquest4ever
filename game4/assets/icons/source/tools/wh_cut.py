import numpy as np
from PIL import Image
from scipy import ndimage
import sys
T=int(sys.argv[1])
a=np.array(Image.open('wh_src.png').convert('RGB')).astype(int)
lum=a.mean(2); sat=a.max(2)-a.min(2)
bgish=(lum>=T)&(sat<10)
lab,n=ndimage.label(bgish)
border=set(np.unique(np.concatenate([lab[0],lab[-1],lab[:,0],lab[:,-1]])))-{0}
fg=~np.isin(lab,list(border))
fg=ndimage.binary_closing(fg,np.ones((5,5)))
pass
fg=ndimage.binary_opening(fg,np.ones((3,3)))
lab,n=ndimage.label(fg); sz=ndimage.sum(fg,lab,range(1,n+1)); fg=np.isin(lab,[i+1 for i,z in enumerate(sz) if z>=0.02*sz.max()])
out=np.dstack([a,fg*255]).astype(np.uint8)
Image.fromarray(out).save(f'wh_cut_{T}.png')
bg=Image.new('RGBA',(245*2,246*2),(30,30,60,255)); bg.alpha_composite(Image.fromarray(out).resize((490,492),Image.NEAREST)); bg.save(f'wh_chk_{T}.png')
