# headblue.py in out FW : bluish/gray specks in the head/hair rows take their neighbours' colour
import sys,numpy as np
from PIL import Image
a=np.array(Image.open(sys.argv[1]).convert('RGBA')).astype(int); FW=int(sys.argv[3]); c=0
for k in range(a.shape[1]//FW):
    f=a[:,k*FW:(k+1)*FW]; m=f[...,3]>0; ys,xs=np.where(m); top=ys.min()
    rows=np.where(m.sum(1)>3)[0]; htop=rows.min()
    for y in range(htop,htop+13):
        for x in np.where(m[y])[0]:
            p=f[y,x,:3]
            if p[2]>p[0]+12 and p[2]>=p[1]:
                nm=m[max(0,y-1):y+2,max(0,x-1):x+2]; nb=f[max(0,y-1):y+2,max(0,x-1):x+2][nm][:,:3]
                nb=nb[~((nb[:,2]>nb[:,0]+12)&(nb[:,2]>=nb[:,1]))]
                if len(nb): f[y,x,:3]=np.median(nb,0).astype(int); c+=1
    a[:,k*FW:(k+1)*FW]=f
print('head specks',c)
Image.fromarray(a.astype(np.uint8)).save(sys.argv[2])
