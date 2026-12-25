"""The boys' dorm glass door in the main office, propped open once the RA Keycard is used (decal
boys_door_open.png over the middle glass panel of the boys' elevator window, shown from the flag
west_hall/boys_open). Built from the background itself: the panel's glass sheen taken out, a touch
darker (no glass), the glass door leaf swung open toward us on the right, and a card reader with a
green light on the left mullion.
Usage: python tools/build_boys_door_open.py assets/gssm/bg_west_hall_lit.png assets/gssm/boys_door_open.png
"""
import sys
from PIL import Image
src=Image.open(sys.argv[1]).convert('RGB')
X0,X1,Y0,Y1=787,819,44,110   # middle glass panel (bg px), exclusive ends
W,H=X1-X0,Y1-Y0
d=Image.new('RGBA',(W+4,H),(0,0,0,0))
def isstreak(p): return p[0]>=190 and p[1]>=188 and abs(p[0]-p[2])<20
for x in range(W):
  for y in range(H):
    p=src.getpixel((X0+x,Y0+y))
    if isstreak(p):
      # nearest non-streak pixel in same column
      for k in range(1,12):
        for yy in (y-k,y+k):
          if 0<=yy<H:
            q=src.getpixel((X0+x,Y0+yy))
            if not isstreak(q): p=q;break
        else: continue
        break
    d.putpixel((x,y),p+(255,))
# the opening is a touch darker/deeper than glass-covered panes
for x in range(W):
  for y in range(H):
    r,g,b,a=d.getpixel((x,y)); d.putpixel((x,y),(int(r*.9),int(g*.9),int(b*.92),255))
# the glass door leaf swung open toward us, hinged on the right mullion: a narrow framed slab
FR=(143,145,143); FRD=(101,104,105); GL=(170,186,190); GLS=(214,222,220)
lx=W-6
for y in range(2,H):
  for x in range(lx,lx+6):
    edge = x in (lx,lx+5) or y<5 or y>H-4
    c = FR if edge else GL
    if not edge and (x-lx+y)%9==0: c=GLS
    d.putpixel((x,y),c+(255,))
  d.putpixel((lx,y),FRD+(255,))
# push bar on the leaf
for y in range(34,37):
  for x in range(lx+1,lx+5): d.putpixel((x,y),(90,92,96,255))
# card reader on the left mullion, light green
for y in range(30,38):
  for x in range(0,3): d.putpixel((x,y),(30,30,34,255))
d.putpixel((1,31),(80,230,90,255))
d.putpixel((1,34),(170,176,170,255)); d.putpixel((1,35),(170,176,170,255))
d.save(sys.argv[2])
