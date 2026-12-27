class_name StatChart
extends Node2D
## A Stand-style stat shape (like the JoJo charts): six spokes in three shaded pairs (red HP and
## DEFENSE, green ATTACK and STAMINA, blue INTELLECT and MANA), each filled out to the stat's value over leveling.chart_max in data/rpg_stats.json, so
## the shape grows as points go in. Shown in the game menu. show_for(stats, color, preview):
## preview (optional) is the same stats with points not confirmed yet, drawn as a bright outline.

const AXES := [["hp", "HP"], ["def", "DEF"], ["atk", "ATK"], ["stamina", "STA"], ["int", "INT"], ["mana", "MANA"]]
## The background shade behind each pair of spokes (AXES 0-1, 2-3, 4-5): body, physical, magic.
const GROUP_COLORS := [Color(1.0, 0.3, 0.3), Color(0.35, 0.95, 0.4), Color(0.35, 0.55, 1.0)]
const GROUP_ALPHA := 0.13

@export var radius := 36.0
@export var font_size := 7
@export var show_numbers := true
## Optional: what each spoke's edge stands for, instead of leveling.chart_max (the character
## select uses the best starting value in the party, so strengths are easy to compare).
var maxes: Dictionary = {}
## How every stat shape in the game is drawn (this chart and the game menu's): 0 = the old
## straight-edged hexagon, 1 = ROUND (a blob, the radius flows around the circle), 2 = SOFT (the
## hexagon with its corners rounded). Both curves pass through every stat point.
const CURVE := 2
const SEG := 12                                   # curve points between two spokes
## Lit-up third (0 red, 1 green, 2 blue) for the tutorial, pulsing; -1 = none.
var highlight := -1:
	set(v):
		highlight = v
		set_process(v >= 0)
		queue_redraw()
## One stat lit up for the tutorial ("hp", "def", ...): bright spoke and a framed yellow label.
var stat_highlight := "":
	set(v):
		stat_highlight = v
		set_process(highlight >= 0 or v != "")
		queue_redraw()
## The classic blue menu look (Blue): dark hexagon behind, a thick bevel-coloured rim, the shape in
## the member's colour and the labels in the pixel font, coloured by their pair.
var blue := false
var _stats: Dictionary = {}
var _preview: Dictionary = {}
var _color := Color(0.35, 0.6, 1.0)
var _font: Font = preload("res://assets/fonts/PressStart2P-Regular.ttf")


func _ready() -> void:
	set_process(highlight >= 0 or stat_highlight != "")


func _process(_delta: float) -> void:
	queue_redraw()


func show_for(stats: Dictionary, color: Color, preview: Dictionary = {}) -> void:
	_stats = stats
	_preview = preview
	_color = color
	visible = true
	queue_redraw()


func _point(i: int, r: float) -> Vector2:
	var a := -PI / 2.0 + TAU * i / AXES.size()
	return Vector2(cos(a), sin(a)) * r


func _shape(values: Dictionary) -> PackedVector2Array:
	var edge: Dictionary = maxes if not maxes.is_empty() else RPG.stats["leveling"]["chart_max"]
	var pts := PackedVector2Array()
	for i in AXES.size():
		var k: String = AXES[i][0]
		var f := clampf(float(values.get(k, 0)) / float(maxf(1.0, float(edge[k]))), 0.04, 1.0)
		pts.append(_point(i, radius * f))
	return pts


## The six stat points (around centre o) smoothed into a closed curve, as CURVE says.
static func soften(pts: PackedVector2Array, o := Vector2.ZERO) -> PackedVector2Array:
	if CURVE == 0:
		return pts
	var n := pts.size()
	var out := PackedVector2Array()
	for i in n:
		var p0 := pts[(i - 1 + n) % n] - o
		var p1 := pts[i] - o
		var p2 := pts[(i + 1) % n] - o
		var p3 := pts[(i + 2) % n] - o
		var a1 := -PI / 2.0 + TAU * i / n
		for k in SEG:
			var t := float(k) / SEG
			if CURVE == 1:
				# The radius eases from stat to stat while the angle turns evenly.
				var r := _ease(p0.length(), p1.length(), p2.length(), p3.length(), t)
				out.append(o + Vector2.from_angle(a1 + TAU / n * t) * maxf(r, 1.0))
			else:
				out.append(o + _cr2(p0, p1, p2, p3, t))
	return out


## Fills a (possibly curved) stat shape as a fan from the centre, so a curve that pinches near
## the middle can't break the fill the way draw_colored_polygon's triangulation can.
static func fill(ci: CanvasItem, pts: PackedVector2Array, o: Vector2, col: Color) -> void:
	if CURVE == 0:
		ci.draw_colored_polygon(pts, col)
		return
	var fan := PackedVector2Array([o])
	fan.append_array(pts)
	var idx := PackedInt32Array()
	for i in pts.size():
		idx.append_array([0, i + 1, (i + 1) % pts.size() + 1])
	var cols := PackedColorArray()
	cols.resize(fan.size())
	cols.fill(col)
	RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), idx, fan, cols)


## The closing outline of a stat shape (smooth joins when curved).
static func outline(ci: CanvasItem, pts: PackedVector2Array, col: Color, w: float) -> void:
	var ol := pts.duplicate()
	ol.append(pts[0])
	ci.draw_polyline(ol, col, w, CURVE != 0)


## A guide ring at radius r around o: a hexagon, or a circle when the shapes are curved.
static func ring(ci: CanvasItem, o: Vector2, r: float, col: Color, w: float) -> void:
	var corners := 6 if CURVE == 0 else 48
	var pts := PackedVector2Array()
	for i in corners + 1:
		pts.append(o + Vector2.from_angle(-PI / 2.0 + TAU * i / corners) * r)
	ci.draw_polyline(pts, col, w, CURVE != 0)


## Monotone cubic from b to c (a and d are the neighbours): never bulges past a stat.
static func _ease(a: float, b: float, c: float, d: float, t: float) -> float:
	var m1 := _slope(b - a, c - b)
	var m2 := _slope(c - b, d - c)
	var t2 := t * t
	var t3 := t2 * t
	return (2 * t3 - 3 * t2 + 1) * b + (t3 - 2 * t2 + t) * m1 + (-2 * t3 + 3 * t2) * c + (t3 - t2) * m2


static func _slope(l: float, r: float) -> float:
	return 0.0 if l * r <= 0.0 else 2.0 * l * r / (l + r)


## Centripetal Catmull-Rom between p1 and p2 (no loops or overshoot on uneven stats).
static func _cr2(p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2, t: float) -> Vector2:
	var t1 := pow(maxf(p0.distance_to(p1), 0.01), 0.5)
	var t2 := t1 + pow(maxf(p1.distance_to(p2), 0.01), 0.5)
	var t3 := t2 + pow(maxf(p2.distance_to(p3), 0.01), 0.5)
	var u := lerpf(t1, t2, t)
	var a1 := p0 * (t1 - u) / t1 + p1 * u / t1
	var a2 := p1 * (t2 - u) / (t2 - t1) + p2 * (u - t1) / (t2 - t1)
	var a3 := p2 * (t3 - u) / (t3 - t2) + p3 * (u - t2) / (t3 - t2)
	var b1 := a1 * (t2 - u) / t2 + a2 * u / t2
	var b2 := a2 * (t3 - u) / (t3 - t1) + a3 * (u - t1) / (t3 - t1)
	return b1 * (t2 - u) / (t2 - t1) + b2 * (u - t1) / (t2 - t1)


func _draw() -> void:
	if _stats.is_empty():
		return
	if blue:
		_draw_blue()
		return
	# Three soft wedges, each a third of the circle centred between its two spokes.
	var step := TAU / AXES.size()
	for g in GROUP_COLORS.size():
		var a0 := -PI / 2.0 + step * (2 * g) - step / 2.0
		var wedge := PackedVector2Array([Vector2.ZERO])
		for j in 17:
			var a := a0 + 2.0 * step * j / 16.0
			wedge.append(Vector2(cos(a), sin(a)) * radius)
		var alpha := GROUP_ALPHA
		if highlight >= 0:
			alpha = 0.05 if g != highlight else 0.3 + 0.2 * sin(Time.get_ticks_msec() / 180.0)
		draw_colored_polygon(wedge, Color(GROUP_COLORS[g], alpha))
	for g in range(1, 5):                         # guide rings at 25 / 50 / 75 / 100%
		ring(self, Vector2.ZERO, radius * g / 4.0, Color(0.85, 0.82, 0.72, 0.5 if g == 4 else 0.16), 1.0)
	var pulse := 0.6 + 0.4 * sin(Time.get_ticks_msec() / 180.0)
	for i in AXES.size():
		if AXES[i][0] == stat_highlight:
			draw_line(Vector2.ZERO, _point(i, radius), Color(GROUP_COLORS[i / 2], pulse), 3.0)
		else:
			draw_line(Vector2.ZERO, _point(i, radius), Color(0.85, 0.82, 0.72, 0.28), 1.0)
	var shape := soften(_shape(_stats))
	fill(self, shape, Vector2.ZERO, Color(_color, 0.45))
	outline(self, shape, _color.lightened(0.3), 2.0)
	if not _preview.is_empty():
		outline(self, soften(_shape(_preview)), Color(1, 0.9, 0.4), 2.0)
	for i in AXES.size():
		var k: String = AXES[i][0]
		var txt: String = AXES[i][1]
		if show_numbers:
			var v: int = int(_preview.get(k, _stats.get(k, 0))) if not _preview.is_empty() else int(_stats.get(k, 0))
			txt += " %d" % v
		var p := _point(i, radius + 6.0 + font_size)
		var w := _font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		var at := p + Vector2(-w / 2.0, font_size / 2.0)
		if absf(p.x) > 4.0:
			at.x = p.x - (w + 2.0 if p.x < 0 else -2.0)
		var changed: bool = not _preview.is_empty() and int(_preview.get(k, 0)) != int(_stats.get(k, 0))
		var lit := k == stat_highlight
		if lit:
			var box := Rect2(at + Vector2(-4, -font_size - 4), Vector2(w + 8, font_size + 8))
			draw_rect(box, Color(GROUP_COLORS[i / 2], 0.35 * pulse))
			draw_rect(box, Color(1, 0.85, 0.3, pulse), false, 2.0)
		draw_string_outline(_font, at, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 3, Color.BLACK)
		draw_string(_font, at, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(1, 0.9, 0.4) if changed or lit else Color(0.9, 0.88, 0.8))


func _draw_blue() -> void:
	var r := radius
	var pulse := 0.6 + 0.4 * sin(Time.get_ticks_msec() / 180.0)
	var bgp := PackedVector2Array()
	for i in 6:
		bgp.append(_point(i, r + 5))
	draw_colored_polygon(bgp, Color(0, 0, 0, 0.55))
	for g in 3:
		var a := 0.24
		if highlight >= 0:
			a = 0.08 if g != highlight else 0.3 + 0.25 * sin(Time.get_ticks_msec() / 180.0)
		var p := func(i: float, rr: float) -> Vector2: return Vector2.from_angle(-PI / 2 + TAU * i / 6) * rr
		draw_colored_polygon(PackedVector2Array([Vector2.ZERO, p.call(2 * g - 0.5, r * 0.866), p.call(2 * g, r),
			p.call(2 * g + 1, r), p.call(2 * g + 1.5, r * 0.866)]), Color(GROUP_COLORS[g], a))
	var line := Color("c9cddd")
	for g in range(1, 5):
		var ring := PackedVector2Array()
		for i in 7:
			ring.append(_point(i % 6, r * g / 4.0 + (3 if g == 4 else 0)))
		draw_polyline(ring, Color(line, 1.0 if g == 4 else 0.22), 3 if g == 4 else 1)
	for i in 6:
		if AXES[i][0] == stat_highlight:
			draw_line(Vector2.ZERO, _point(i, r), Color(GROUP_COLORS[i / 2], pulse), 3.0)
		else:
			draw_line(Vector2.ZERO, _point(i, r), Color(line, 0.35), 1)
	var sh := soften(_shape(_stats))
	fill(self, sh, Vector2.ZERO, Color(_color, 0.65))
	outline(self, sh, _color.lightened(0.5), 2)
	if not _preview.is_empty():
		outline(self, soften(_shape(_preview)), Blue.GOLD, 2)
	if not show_numbers and font_size <= 0:
		return
	var fs := 20
	for i in 6:
		var k: String = AXES[i][0]
		var v := int(_preview.get(k, _stats.get(k, 0))) if not _preview.is_empty() else int(_stats.get(k, 0))
		var s: String = AXES[i][1] + (" %d" % v if show_numbers else "")
		var p := _point(i, r + 14)
		var w := Blue.width(s, fs)
		var px := p.x - w / 2 if i % 3 == 0 else (p.x if i < 3 else p.x - w)
		var at := Vector2(roundf(px), roundf(p.y - fs / 2.0))
		var changed: bool = not _preview.is_empty() and int(_preview.get(k, 0)) != int(_stats.get(k, 0))
		var lit := k == stat_highlight
		if lit:
			var box := Rect2(at + Vector2(-4, -1), Vector2(w + 8, 22))
			draw_rect(box, Color(GROUP_COLORS[i / 2], 0.35 * pulse))
			draw_rect(box, Color(Blue.GOLD, pulse), false, 2.0)
		Blue.text(self, at.x, at.y, s, fs, Blue.GOLD if changed or lit else Color(GROUP_COLORS[i / 2]).lightened(0.55))
