extends Control
## After a won fight (NIGHT SHIFT look): no XP (levels come from story moments). The party
## celebrates in a little square, dancing under fireworks, and what dropped is listed beside it.
## E / Enter closes it (await closed).

signal closed

const UI := preload("res://scripts/ui/night_ui.gd")
## [strip, frame w, frame h, frames, fps, loop from]. Plays once from frame 0, then loops
## from "loop from" to the end. Sanjeev hits the whip (0-13), then nae naes (14-41); Joseph's
## goofy hora and Ben's air thrusts loop whole.
const DANCERS := {
	"sanjeev": ["res://assets/party/sanjeev_dance.png", 96, 100, 42, 12.0, 14],
	"joseph": ["res://assets/party/joseph_dance.png", 96, 120, 42, 12.0, 0],
	"ben": ["res://assets/party/ben_dance.png", 96, 100, 55, 12.0, 0],
}
const BOX := Rect2(132, 60, 760, 480)
const ROWS := 7

var T: Dictionary = UI.PAL
var party: Array = []        # ids, left to right
var beaten := ""             # "COACH O'CONNOR, MABEL AND KEVIUS ARE DOWN"
var found: Array = []        # [[icon, name, "x2"], ...]
var _t := 0.0
var _ready_at := 0.6


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(1024, 600)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 1000


func _process(d: float) -> void:
	_t += d
	queue_redraw()
	if _t < _ready_at:
		return
	if Game.autopilot and _t > 2.0:
		_close()
	elif Input.is_action_just_pressed(&"interact") or Input.is_action_just_pressed(&"confirm") or Input.is_action_just_pressed(&"ui_accept"):
		_close()


func _close() -> void:
	set_process(false)
	closed.emit()


func _draw() -> void:
	var a := clampf(_t / 0.35, 0.0, 1.0)
	draw_rect(Rect2(0, 0, 1024, 600), Color(0.0, 0.0, 0.02, 0.55 * a))
	var r := BOX
	UI.panel(self, T, r)
	var inner: float = T["inner"]
	UI.head(self, T, r.position.x, r.position.y + inner + 10, "VICTORY", T["accent"], HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
	UI.text(self, T, r.position.x, r.position.y + 50, beaten, T["small_fs"], T["dim"], HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
	var sq := Rect2(r.position.x + 18, r.position.y + 80, 380, 380)
	_square(sq)
	var lr := Rect2(sq.end.x + 14, sq.position.y, r.end.x - sq.end.x - 32, sq.size.y)
	UI.inset(self, T, lr)
	UI.text(self, T, lr.position.x + 16, lr.position.y + 14, "FOUND" if not found.is_empty() else "NOTHING DROPPED", T["small_fs"], T["dim"])
	var y := lr.position.y + 44
	for it: Array in found.slice(0, ROWS):
		UI.icon(self, String(it[0]), lr.position.x + 16, y, 16, 2.0)
		var name := String(it[1])
		var fs := 0
		while fs == 0 and UI.width(T, name) > lr.size.x - 120:
			fs = int(T["small_fs"])
		UI.text(self, T, lr.position.x + 58, y + (6 if fs == 0 else 8), name, fs, T["text"])
		UI.text(self, T, lr.position.x, y + 8, String(it[2]), T["small_fs"], T["label"], HORIZONTAL_ALIGNMENT_RIGHT, lr.size.x - 16)
		y += 46
	if _t >= _ready_at and int(_t * 2.0) % 2 == 0:
		UI.tri(self, r.end.x - 26, r.end.y - 18, 7, T["text"])


## Night sky, a dance floor, fireworks going off on a loop, and the party dancing in spotlights.
func _square(sq: Rect2) -> void:
	var steps := 24
	for i in steps:
		var t := float(i) / steps
		draw_rect(Rect2(sq.position.x, sq.position.y + sq.size.y * t, sq.size.x, ceilf(sq.size.y / steps) + 1),
			Color("0b0a1a").lerp(Color("231a35"), t))
	var floor_y := sq.position.y + sq.size.y * 0.88
	draw_rect(Rect2(sq.position.x, floor_y, sq.size.x, sq.end.y - floor_y), Color("17121f"))
	draw_rect(Rect2(sq.position.x, floor_y, sq.size.x, 2), Color("3a2e4c"))
	# fireworks: each one rises, bursts into square sparks that fall and fade, then goes again
	var shows := [[0.22, 0.20, 46.0, Color("f2c15a"), 0.0], [0.70, 0.15, 56.0, Color("e0627a"), 0.7],
		[0.50, 0.34, 34.0, Color("7fb0f4"), 1.3], [0.86, 0.40, 26.0, Color("a7e07a"), 1.9], [0.36, 0.12, 40.0, Color("c08af2"), 2.4]]
	var period := 2.8
	for b: Array in shows:
		var cx: float = sq.position.x + sq.size.x * b[0]
		var cy: float = sq.position.y + sq.size.y * b[1]
		var rad: float = b[2]
		var col: Color = b[3]
		var ph := fmod(_t + period - float(b[4]), period) / period
		if ph < 0.25:
			# the rocket climbing
			var k := ph / 0.25
			var ry := lerpf(floor_y - 10, cy, ease(k, 0.5))
			for tr in 5:
				draw_rect(Rect2(floorf(cx / 2) * 2, ry + tr * 8, 2, 5), Color(1, 0.85, 0.5, 0.9 - tr * 0.18))
			continue
		var k2 := (ph - 0.25) / 0.75
		var spread := ease(minf(1.0, k2 * 2.2), 0.4)
		var fade := 1.0 - k2
		var rng := RandomNumberGenerator.new()
		rng.seed = int(b[4] * 100.0) + 7
		for i in 18:
			var ang := TAU * i / 18.0 + rng.randf_range(-0.08, 0.08)
			var d := rad * rng.randf_range(0.82, 1.0) * spread
			var drop := 30.0 * k2 * k2
			for tr in 4:
				var f := 1.0 - tr * 0.2
				var tx := cx + cos(ang) * d * (1.0 - tr * 0.13)
				var ty := cy + sin(ang) * d * (1.0 - tr * 0.13) + drop * f
				draw_rect(Rect2(floorf(tx / 2) * 2, floorf(ty / 2) * 2, 2, 2), Color(col.r, col.g, col.b, 0.85 * f * f * fade))
			var px := cx + cos(ang) * d
			var py := cy + sin(ang) * d + drop
			draw_rect(Rect2(floorf(px / 2) * 2 - 1, floorf(py / 2) * 2 - 1, 4, 4), Color(col.lightened(0.35), fade))
		if k2 < 0.15:
			draw_rect(Rect2(cx - 3, cy - 3, 6, 6), Color(1, 1, 1, 0.9))
	# spotlights and the dancers
	var n := party.size()
	for i in n:
		var id := String(party[i])
		var fx := sq.position.x + sq.size.x * ((i + 0.5) / n)
		draw_colored_polygon(PackedVector2Array([Vector2(fx - 10, sq.position.y + 150), Vector2(fx + 10, sq.position.y + 150),
			Vector2(fx + 52, floor_y + 6), Vector2(fx - 52, floor_y + 6)]), Color(1, 0.95, 0.8, 0.07))
		draw_rect(Rect2(fx - 46, floor_y + 2, 92, 8), Color(1, 0.95, 0.8, 0.10))
		if not DANCERS.has(id):
			continue
		var d: Array = DANCERS[id]
		var tex := UI.tex(d[0])
		if tex == null:
			continue
		var sc := 1.9 if n <= 3 else 1.5
		var fw: float = d[1]
		var fh: float = d[2]
		var frames: int = d[3]
		var from: int = d[5]
		var frame := int(_t * float(d[4]))
		if frame >= frames:
			frame = from + (frame - from) % (frames - from)
		draw_texture_rect_region(tex, Rect2(fx - fw * sc / 2, floor_y + 8 - fh * sc + 2 * sc, fw * sc, fh * sc), Rect2(fw * frame, 0, fw, fh))
	UI.ring(self, sq, Color("050409"))
	UI.ring(self, sq.grow(-2), Color("2c2539"))
