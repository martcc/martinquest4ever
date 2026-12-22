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
## Lit-up third (0 red, 1 green, 2 blue) for the tutorial, pulsing; -1 = none.
var highlight := -1:
	set(v):
		highlight = v
		set_process(v >= 0)
		queue_redraw()
var _stats: Dictionary = {}
var _preview: Dictionary = {}
var _color := Color(0.35, 0.6, 1.0)
var _font: Font = preload("res://assets/fonts/PressStart2P-Regular.ttf")


func _ready() -> void:
	set_process(highlight >= 0)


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


func _draw() -> void:
	if _stats.is_empty():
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
		var ring := PackedVector2Array()
		for i in AXES.size() + 1:
			ring.append(_point(i % AXES.size(), radius * g / 4.0))
		draw_polyline(ring, Color(0.85, 0.82, 0.72, 0.5 if g == 4 else 0.16), 1.0)
	for i in AXES.size():
		draw_line(Vector2.ZERO, _point(i, radius), Color(0.85, 0.82, 0.72, 0.28), 1.0)
	var shape := _shape(_stats)
	draw_colored_polygon(shape, Color(_color, 0.45))
	var outline := shape.duplicate()
	outline.append(shape[0])
	draw_polyline(outline, _color.lightened(0.3), 2.0)
	if not _preview.is_empty():
		var pv := _shape(_preview)
		pv.append(pv[0])
		draw_polyline(pv, Color(1, 0.9, 0.4), 2.0)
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
		draw_string_outline(_font, at, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 3, Color.BLACK)
		draw_string(_font, at, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(1, 0.9, 0.4) if changed else Color(0.9, 0.88, 0.8))
