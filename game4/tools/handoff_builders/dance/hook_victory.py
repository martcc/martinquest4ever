p='game4/scripts/battle/victory_screen.gd'
s=open(p,encoding='utf-8',newline='').read(); crlf='\r\n' in s; s=s.replace('\r\n','\n')
old='''## [strip, frame w, frame h, first frame, frames]. Their idle loop until the dance strips land.
const DANCERS := {
	"sanjeev": ["res://assets/party/sanjeev_anims.png", 96, 100, 8, 4],
	"joseph": ["res://assets/party/joseph_anims.png", 96, 120, 4, 4],
	"ben": ["res://assets/party/ben_anims.png", 96, 100, 6, 4],
}'''
new='''## [strip, frame w, frame h, frames, fps, loop from]. Plays once from frame 0, then loops
## from "loop from" to the end. Sanjeev hits the whip (0-13), then nae naes (14-41); Joseph's
## goofy hora and Ben's air thrusts loop whole.
const DANCERS := {
	"sanjeev": ["res://assets/party/sanjeev_dance.png", 96, 100, 42, 12.0, 14],
	"joseph": ["res://assets/party/joseph_dance.png", 96, 120, 42, 12.0, 0],
	"ben": ["res://assets/party/ben_dance.png", 96, 100, 55, 12.0, 0],
}'''
assert old in s; s=s.replace(old,new)
old2='''		var frame: int = int(d[3]) + int(_t * 5.0 + i) % int(d[4])'''
new2='''		var frames: int = d[3]
		var from: int = d[5]
		var frame := int(_t * float(d[4]))
		if frame >= frames:
			frame = from + (frame - from) % (frames - from)'''
assert old2 in s; s=s.replace(old2,new2)
s=s.replace('\n','\r\n') if crlf else s; open(p,'w',encoding='utf-8',newline='').write(s)
