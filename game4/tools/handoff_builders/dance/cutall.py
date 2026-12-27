# cutall.py indir outdir : rembg birefnet cut of every f_*.png (cut1.py logic, one session)
import sys,glob,os,numpy as np
from PIL import Image
from rembg import remove,new_session
from scipy import ndimage
import onnxruntime as ort
so=ort.SessionOptions(); so.intra_op_num_threads=int(os.environ.get('THREADS',4)); so.inter_op_num_threads=1
s=new_session(os.environ.get('MODEL','isnet-general-use'),sess_opts=so)
os.makedirs(sys.argv[2],exist_ok=True)
for f in [g for g in sorted(glob.glob(sys.argv[1]+"/f_*.png")) if not os.path.exists(sys.argv[2]+"/"+os.path.basename(g))]:
    im=Image.open(f).convert('RGB')
    UP=int(os.environ.get('UP',1)); big=im.resize((im.width*UP,im.height*UP),Image.LANCZOS)
    m=np.array(remove(big,session=s,only_mask=True))
    b=m>60; lab,n=ndimage.label(b,structure=np.ones((3,3))); sz=ndimage.sum(b,lab,range(1,n+1))
    keep=np.isin(lab,[i+1 for i,z in enumerate(sz) if z>=600//(9//(int(os.environ.get('UP',1))**2) or 1)])
    Image.fromarray(np.dstack([np.array(big),np.where(keep,m,0)]).astype(np.uint8)).save(sys.argv[2]+'/'+os.path.basename(f))
    print(os.path.basename(f),flush=True)
