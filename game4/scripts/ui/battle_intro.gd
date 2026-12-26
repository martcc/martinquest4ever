extends CanvasLayer
## The transition into every fight (Martin, 2026-12-26: "the screen does a cool transition", reused for
## all fights). The level freezes on its last frame; a white flash, the frame punches in, a blade of
## light slashes across it corner to corner with speed lines, and the frame splits along the slash: the
## two halves fly apart and spin away, and the fight is already there underneath.
## level.gd _start_battle runs it: start() before the battle is added, split() once it's in.
## Sound: tools/sfx_recorded/build_battle_intro.py.

const STING := preload("res://assets/sfx/battle_intro.wav")
const W := 1024.0
const H := 600.0

var _shot: ImageTexture
var _frame: Node2D
var _halves: Array = []
var _slash: Polygon2D
var _flash: ColorRect
var _lines: Node2D


func _init() -> void:
	layer = 20


## Grabs the screen as it is, puts it up frozen, and plays the flash, the punch-in and the slash.
## Returns once the slash has crossed; the fight goes in underneath then.
func start(host: Node) -> void:
	await RenderingServer.frame_post_draw
	var img := host.get_viewport().get_texture().get_image()
	_shot = ImageTexture.create_from_image(img)
	host.add_child(self)
	_frame = Node2D.new()
	_frame.position = Vector2(W, H) / 2.0
	add_child(_frame)
	# the frame in two halves along the diagonal (bottom-left corner to top-right), as textured polygons
	var a := Vector2(-80, H + 40)
	var b := Vector2(W + 80, -40)
	var poly_top := PackedVector2Array([Vector2(0, 0), Vector2(W, 0), _edge_point(a, b, W), _edge_point(a, b, 0.0)])
	var poly_bot := PackedVector2Array([_edge_point(a, b, 0.0), _edge_point(a, b, W), Vector2(W, H), Vector2(0, H)])
	for poly in [poly_top, poly_bot]:
		var p := Polygon2D.new()
		p.texture = _shot
		var pts := PackedVector2Array()
		for v in poly:
			pts.append(v - Vector2(W, H) / 2.0)
		p.polygon = pts
		p.uv = poly
		_frame.add_child(p)
		_halves.append(p)
	_flash = ColorRect.new()
	_flash.size = Vector2(W, H)
	_flash.color = Color(1, 1, 1, 0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flash)
	var sfx := AudioStreamPlayer.new()
	sfx.stream = STING
	sfx.volume_db = -3.0
	add_child(sfx)
	sfx.play()
	# the flash and the punch in
	var tw := create_tween().set_parallel()
	tw.tween_property(_flash, "color:a", 0.85, 0.04)
	tw.tween_property(_frame, "scale", Vector2.ONE * 1.07, 0.12).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tw.chain().tween_property(_flash, "color:a", 0.0, 0.14)
	await tw.finished
	# a shiver, while the halves go a touch darker (the world stopping)
	var dim := create_tween().set_parallel()
	for p: Polygon2D in _halves:
		dim.tween_property(p, "modulate", Color(0.75, 0.72, 0.8), 0.15)
	for i in 4:
		_frame.position = Vector2(W, H) / 2.0 + Vector2(randf_range(-6, 6), randf_range(-4, 4))
		await get_tree().process_frame
	_frame.position = Vector2(W, H) / 2.0
	# speed lines streaking along the slash
	_lines = Node2D.new()
	add_child(_lines)
	var dir := (b - a).normalized()
	for i in 14:
		var l := Line2D.new()
		l.width = randf_range(2.0, 6.0)
		l.default_color = Color(1, 1, 1, randf_range(0.4, 0.9))
		var off := Vector2(-dir.y, dir.x) * randf_range(-160, 160)
		var start_p := a + off - dir * randf_range(0, 400)
		l.points = PackedVector2Array([start_p, start_p + dir * randf_range(160, 420)])
		_lines.add_child(l)
		var lt := l.create_tween().set_parallel()
		lt.tween_property(l, "position", dir * 1700.0, 0.32).set_ease(Tween.EASE_IN)
		lt.tween_property(l, "modulate:a", 0.0, 0.32).set_delay(0.12)
	# the slash: a blade of white light drawn across, corner to corner
	_slash = Polygon2D.new()
	_slash.color = Color(1, 1, 1)
	add_child(_slash)
	var n := Vector2(-dir.y, dir.x)
	var draw := create_tween()
	draw.tween_method(func(v: float) -> void:
		var tip := a.lerp(b, v)
		var wdt := 10.0 * (1.0 - absf(v - 0.5))
		_slash.polygon = PackedVector2Array([a, tip + n * wdt, tip, tip - n * wdt]), 0.0, 1.0, 0.16).set_ease(Tween.EASE_IN)
	await draw.finished
	var glow := create_tween().set_parallel()
	glow.tween_method(func(v: float) -> void:
		var wdt := 10.0 + 26.0 * v
		_slash.polygon = PackedVector2Array([a + n * 2.0, b + n * wdt, b, b - n * wdt, a - n * 2.0]), 0.0, 1.0, 0.08)
	glow.tween_property(_flash, "color:a", 0.5, 0.05)
	await glow.finished


## The frame splits along the slash: the halves fly apart and spin off, the light fades, and it's gone.
func split() -> void:
	var dir := (Vector2(W + 80, -40) - Vector2(-80, H + 40)).normalized()
	var n := Vector2(-dir.y, dir.x)
	var tw := create_tween().set_parallel()
	tw.tween_property(_flash, "color:a", 0.0, 0.25)
	tw.tween_property(_slash, "modulate:a", 0.0, 0.2)
	var top: Polygon2D = _halves[0]
	var bot: Polygon2D = _halves[1]
	tw.tween_property(top, "position", -n * 760.0 - dir * 120.0, 0.55).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(top, "rotation", -0.35, 0.55).set_ease(Tween.EASE_IN)
	tw.tween_property(bot, "position", n * 760.0 + dir * 120.0, 0.55).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(bot, "rotation", 0.35, 0.55).set_ease(Tween.EASE_IN)
	await tw.finished
	queue_free()


## Where the slash line (a to b) crosses x.
func _edge_point(a: Vector2, b: Vector2, x: float) -> Vector2:
	var t := (x - a.x) / (b.x - a.x)
	return Vector2(x, a.y + (b.y - a.y) * t)

