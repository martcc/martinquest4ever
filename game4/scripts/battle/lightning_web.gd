class_name LightningWeb
extends Node2D
## Sanjeev's CRACKLE: a web of pixel lightning from his fingertips to every target. It redraws
## with new kinks and branches every flicker, so it crackles. Drawn on the same 2.75 px grid as
## the character art, in the colours of tools/build_sanjeev_spells.py.

const PX := 2.75
const GLOW := Color8(90, 150, 255)
const CORE := Color8(255, 255, 255)
const BRANCH := Color8(180, 220, 255)

var from := Vector2.ZERO
var targets: Array[Vector2] = []
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()


func flicker() -> void:
	queue_redraw()


func _jag(a: Vector2, b: Vector2, rough: float, step: float) -> PackedVector2Array:
	var n := maxi(2, int(a.distance_to(b) / step))
	var pts := PackedVector2Array([a])
	for i in range(1, n):
		var t := float(i) / n
		var p := a.lerp(b, t)
		pts.append(p + Vector2(_rng.randf_range(-rough, rough) * 0.5, _rng.randf_range(-rough, rough)))
	pts.append(b)
	return pts


func _line(pts: PackedVector2Array, col: Color, thick: int) -> void:
	for i in pts.size() - 1:
		var a := pts[i]
		var b := pts[i + 1]
		var n := int(maxf(absf(b.x - a.x), absf(b.y - a.y))) + 1
		for k in n + 1:
			var p := a.lerp(b, float(k) / n).round()
			draw_rect(Rect2((p - Vector2(thick, thick)) * PX, Vector2(2 * thick + 1, 2 * thick + 1) * PX), col)


func _draw() -> void:
	# work in art pixels, draw scaled up
	var hand := from / PX
	var mains: Array[PackedVector2Array] = []
	var branches: Array[PackedVector2Array] = []
	for t in targets:
		var pts := _jag(hand, t / PX, 7.0, 5.0)
		mains.append(pts)
		for i in range(2, pts.size() - 1):
			if _rng.randf() < 0.45:
				var ang := _rng.randf_range(-1.4, 1.4)
				var end := pts[i] + Vector2(cos(ang), sin(ang)) * _rng.randf_range(5.0, 14.0)
				branches.append(_jag(pts[i], end, 3.0, 3.0))
	# cross-links between neighbouring bolts make it a web
	for m in mains.size() - 1:
		var b1 := mains[m]
		var b2 := mains[m + 1]
		for _k in 3:
			var i := _rng.randi_range(b1.size() / 3, b1.size() - 2)
			var j := clampi(i + _rng.randi_range(-1, 1), 0, b2.size() - 1)
			branches.append(_jag(b1[i], b2[j], 3.0, 3.0))
	for pts in mains:
		_line(pts, GLOW, 1)
	for pts in branches:
		_line(pts, GLOW, 0)
	for pts in mains:
		_line(pts, CORE, 0)
	for pts in branches:
		_line(pts, BRANCH, 0)
