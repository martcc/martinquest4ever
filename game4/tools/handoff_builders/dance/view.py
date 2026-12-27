# view.py strip.png FW first last out.png [scale] : frames on magenta (top) and green (bottom)
import sys
from PIL import Image
s=Image.open(sys.argv[1]).convert('RGBA'); FW=int(sys.argv[2]); a=int(sys.argv[3]); b=int(sys.argv[4]); k=int(sys.argv[6]) if len(sys.argv)>6 else 4
H=s.height; n=b-a+1
o=Image.new('RGBA',(FW*n*k,H*2*k))
for row,col in enumerate([(255,0,255,255),(0,200,0,255)]):
  for i in range(n):
    f=s.crop(((a+i)*FW,0,(a+i+1)*FW,H)); bg=Image.new('RGBA',f.size,col); bg.alpha_composite(f)
    o.paste(bg.resize((FW*k,H*k),Image.NEAREST),(i*FW*k,row*H*k))
o.save(sys.argv[5])
