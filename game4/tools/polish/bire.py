import sys,time,os
from rembg import new_session, remove
from PIL import Image
import onnxruntime as ort
o=ort.SessionOptions(); o.enable_cpu_mem_arena=False; o.enable_mem_pattern=False; o.intra_op_num_threads=4
s=new_session(os.environ.get('MODEL','birefnet-general'),sess_opts=o)
for src,dst in zip(sys.argv[1::2],sys.argv[2::2]):
    if os.path.exists(dst): continue
    t=time.time(); im=Image.open(src).convert('RGB')
    m=remove(im,session=s,only_mask=True); m.save(dst); print(src,round(time.time()-t,1),flush=True)
