class_name StatChart
extends Node2D
## A Stand-style stat chart (like the JoJo ones): six spokes (HP, ATTACK, DEFENSE, SPEED, MANA,
## STAMINA), five rings for the grades E to A, and the fighter's shape filled in. Grades come from
## the "grades" table in data/rpg_stats.json. Call show_for(stats, color).

const AXES := [["hp", "HP"], ["atk", "ATK"], ["def", "DEF"], ["spd", "SPD"], ["mana", "MANA"], ["stamina", "STA"]]
const LETTERS := ["A", "B", "C", "D", "E"]

@export var radius := 36.0
var _stats: Dictionary = {}
var _color := Color(0.35, 0.6, 1.0)
var _font: Font = preload("res://assets/fonts/PressStart2P-Regular.ttf")


## stats: {"hp": .., "atk": .., "def": .., "spd": .., "mana": .., "stamina": ..}
func show_for(stats: Dictionary, color: Color) -> void:
	_stats = stats
	_color = color
	visible = true
	queue_redraw()


## 0 = A ... 4 = E.
static func grade(stat: String, value: int) -> int:
	var mins: Array = RPG.stats["grades"][stat]
	for i in mins.size():
		if value >= int(mins[i]):
			return i
	return 4


func _point(i: int, r: float) -> Vector2:
	var a := -PI / 2.0 + TAU * i / AXES.size()
	return Vector2(cos(a), sin(a)) * r


func _draw() -> void:
	if _stats.is_empty():
		return
	# rings for the grades, outermost = A
	for g in 5:
		var r := radius * (5 - g) / 5.0
		var ring := PackedVector2Array()
		for i in AXES.size() + 1:
			ring.append(_point(i % AXES.size(), r))
		draw_polyline(ring, Color(0.85, 0.82, 0.72, 0.5 if g == 0 else 0.18), 1.0)
	for i in AXES.size():
		draw_line(Vector2.ZERO, _point(i, radius), Color(0.85, 0.82, 0.72, 0.3), 1.0)
	# the fighter's shape
	var shape := PackedVector2Array()
	var grades: Array[int] = []
	for i in AXES.size():
		var g := grade(AXES[i][0], int(_stats.get(AXES[i][0], 0)))
		grades.append(g)
		shape.append(_point(i, radius * (5 - g) / 5.0))
	draw_colored_polygon(shape, Color(_color, 0.45))
	var outline := shape.duplicate()
	outline.append(shape[0])
	draw_polyline(outline, _color.lightened(0.3), 2.0)
	# labels: stat name and its grade letter
	for i in AXES.size():
		var p := _point(i, radius + 13.0)
		var txt := "%s %s" % [AXES[i][1], LETTERS[grades[i]]]
		var w := _font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 7).x
		var at := p + Vector2(-w / 2.0, 3.0)
		if absf(p.x) > 4.0:
			at.x = p.x - (w + 2.0 if p.x < 0 else -2.0)
		draw_string_outline(_font, at, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 7, 3, Color.BLACK)
		draw_string(_font, at, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color(1, 0.9, 0.55) if grades[i] == 0 else Color(0.9, 0.88, 0.8))
