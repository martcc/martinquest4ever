# split_sheet.py sheet.jpg start_frame outdir [cols rows cellw cellh]
import sys
from PIL import Image
im=Image.open(sys.argv[1]).convert('RGB'); st=int(sys.argv[2]); od=sys.argv[3]
cols=int(sys.argv[4]) if len(sys.argv)>4 else 7; rows=int(sys.argv[5]) if len(sys.argv)>5 else 2
cw=float(sys.argv[6]) if len(sys.argv)>6 else 252*1568/1920; ch=float(sys.argv[7]) if len(sys.argv)>7 else 472*1568/1920
for r in range(rows):
  for c in range(cols):
    x0=round(c*cw)+1; y0=round(r*ch)+1; x1=round((c+1)*cw)-1; y1=round((r+1)*ch)-1
    im.crop((x0,y0,x1,y1)).save('%s/f_%03d.png'%(od,st+r*cols+c))
