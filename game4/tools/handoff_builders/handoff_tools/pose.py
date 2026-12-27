# pose.py framesdir out.json  -> landmarks (pixel coords) for each f_*.png (RGBA cutout composited on gray)
import sys,glob,json,os,numpy as np
from PIL import Image
import mediapipe as mp
from mediapipe.tasks import python as mpt
from mediapipe.tasks.python import vision
opt=vision.PoseLandmarkerOptions(base_options=mpt.BaseOptions(model_asset_path='/tmp/models/pose.task'),running_mode=vision.RunningMode.IMAGE)
det=vision.PoseLandmarker.create_from_options(opt)
res={}
for f in sorted(glob.glob(sys.argv[1]+'/f_*.png')):
    im=Image.open(f).convert('RGBA'); bg=Image.new('RGBA',im.size,(128,128,128,255)); bg.alpha_composite(im)
    a=np.ascontiguousarray(np.array(bg.convert('RGB')))
    r=det.detect(mp.Image(image_format=mp.ImageFormat.SRGB,data=a))
    if not r.pose_landmarks: continue
    W,H=im.size; res[os.path.basename(f)]=[(l.x*W,l.y*H,l.visibility) for l in r.pose_landmarks[0]]
json.dump(res,open(sys.argv[2],'w')); print(len(res))
