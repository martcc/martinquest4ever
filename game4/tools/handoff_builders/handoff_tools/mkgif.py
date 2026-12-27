import sys;from PIL import Image;import numpy as np
src,FW,order,ms,out,scale=sys.argv[1],int(sys.argv[2]),[int(x) for x in sys.argv[3].split(',')],int(sys.argv[4]),sys.argv[5],int(sys.argv[6])
im=np.array(Image.open(src).convert('RGBA'));fr=[]
for i in order:
  f=im[:,i*FW:(i+1)*FW].astype(float);al=f[...,3:]/255
  c=(f[...,:3]*al+np.array([235,235,235])*(1-al)).astype(np.uint8)
  fr.append(Image.fromarray(np.kron(c,np.ones((scale,scale,1),np.uint8))))
fr[0].save(out,save_all=True,append_images=fr[1:],duration=ms,loop=0)
