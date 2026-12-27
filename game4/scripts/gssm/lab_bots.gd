extends Node2D
## The three robot people come into the lab, each their own way (Martin: unique entrances, robot sounds):
##   FIRBOT     a hatch opens in the ceiling and he drops in on a cable, lands hard, boots up
##   IRTIJBOT   the deck opens and a hydraulic lift brings him up out of the floor
##   KIMREYBOT  a red laser scan draws him in, top to bottom, out of nothing
## They stay standing (facing the party) until free(). Sounds: tools/sfx_recorded/build_lab_sfx.py.

const S_SERVO := preload("res://assets/sfx/lab_servo.wav")
const S_BOOT := preload("res://assets/sfx/lab_boot.wav")
const S_SCAN := preload("res://assets/sfx/lab_scan.wav")
const S_LIFT := preload("res://assets/sfx/lab_lift.wav")
const S_CABLE := preload("res://assets/sfx/lab_cable.wav")
const S_SLAM := preload("res://assets/sfx/lab_slam.wav")
const S_CLANK := preload("res://assets/sfx/lab_clank.wav")
const S_HISS := preload("res://assets/sfx/lab_hiss.wav")
const LAB := preload("res://assets/gssm/bg_lab3.png")

## Where each one ends up (level x).
const SPOTS := {"firbot": 900.0, "irtijbot": 1050.0, "kimreybot": 1200.0}
const K := 4.0

var level: Node
var bots := {}


func _sfx(stream: AudioStream, db := 0.0, pitch := 1.0) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.volume_db = db
	p.pitch_scale = pitch
	add_child(p)
	p.play()
	p.finished.connect(p.queue_free)


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _bot(id: String) -> AnimatedSprite2D:
	var b: AnimatedSprite2D = level.make_actor(id)
	b.position.x = SPOTS[id]
	b.play(&"idle")
	bots[id] = b
	return b


func _dust(at: Vector2, n := 16) -> void:
	for i in n:
		var p := ColorRect.new()
		var sz := randf_range(5.0, 10.0)
		p.size = Vector2(sz, sz)
		p.color = Color(0.6, 0.62, 0.66).lerp(Color.WHITE, randf() * 0.3)
		p.position = at + Vector2(randf_range(-40, 40), 0)
		add_child(p)
		var v := Vector2(randf_range(-1.0, 1.0), -randf_range(0.1, 0.6)) * randf_range(120, 260)
		var tw := p.create_tween().set_parallel()
		tw.tween_property(p, "position", p.position + v, 0.6).set_ease(Tween.EASE_OUT)
		tw.tween_property(p, "modulate:a", 0.0, 0.6)
		tw.chain().tween_callback(p.queue_free)


## The eyes light up: a quick bright flash over the whole bot, then back.
func _boot(b: AnimatedSprite2D) -> void:
	_sfx(S_BOOT, -2.0, randf_range(0.9, 1.1))
	var tw := b.create_tween()
	for i in 2:
		tw.tween_property(b, "modulate", Color(1.6, 0.7, 0.6), 0.07)
		tw.tween_property(b, "modulate", Color.WHITE, 0.1)


func firbot() -> void:
	var x: float = SPOTS["firbot"]
	# the hatch in the ceiling: two steel leaves slide apart onto black
	var hole := ColorRect.new()
	hole.color = Color(0.02, 0.02, 0.03)
	hole.size = Vector2(120, 60)
	hole.position = Vector2(x - 60, 6)
	add_child(hole)
	var leaves: Array = []
	for side in [-1, 1]:
		var leaf := ColorRect.new()
		leaf.color = Color(0.3, 0.32, 0.36)
		leaf.size = Vector2(60, 60)
		leaf.position = Vector2(x - 60 if side < 0 else x, 6)
		add_child(leaf)
		leaves.append([leaf, side])
	_sfx(S_SERVO, -3.0, 0.8)
	_sfx(S_HISS, -8.0, 1.2)
	var open := create_tween().set_parallel()
	for l in leaves:
		open.tween_property(l[0], "position:x", (l[0] as ColorRect).position.x + 60.0 * float(l[1]), 0.45).set_ease(Tween.EASE_OUT)
		open.tween_property(l[0], "size:x", 0.0, 0.45)
	await open.finished
	# down on the cable
	var b := _bot("firbot")
	b.position.y = level.GROUND_Y - 520.0
	add_child(b)
	var cable := Line2D.new()
	cable.width = 4.0
	cable.default_color = Color(0.08, 0.08, 0.1)
	cable.points = PackedVector2Array([Vector2(x, 30), Vector2(x, b.position.y - 180)])
	add_child(cable)
	move_child(b, -1)
	_sfx(S_CABLE, -2.0)
	var drop := create_tween()
	drop.tween_method(func(y: float) -> void:
		b.position.y = y
		cable.points = PackedVector2Array([Vector2(x, 30), Vector2(x, y - 180)]), b.position.y, level.GROUND_Y, 0.6).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	await drop.finished
	_sfx(S_SLAM, -1.0, 0.75)
	level.shake(0.4, 10.0)
	_dust(Vector2(x, level.GROUND_Y))
	# the knees take it
	var squash := b.create_tween()
	squash.tween_property(b, "scale", b.scale * Vector2(1.08, 0.9), 0.06)
	squash.tween_property(b, "scale", b.scale, 0.18).set_trans(Tween.TRANS_BACK)
	var up := create_tween()
	up.tween_method(func(y: float) -> void:
		cable.points = PackedVector2Array([Vector2(x, 30), Vector2(x, y)]), level.GROUND_Y - 180.0, 30.0, 0.4)
	up.tween_callback(cable.queue_free)
	await _wait(0.35)
	var shut := create_tween().set_parallel()
	for l in leaves:
		var leaf: ColorRect = l[0]
		shut.tween_property(leaf, "position:x", x - 60.0 if int(l[1]) < 0 else x, 0.3)
		shut.tween_property(leaf, "size:x", 60.0, 0.3)
	shut.chain().tween_callback(func() -> void:
		_sfx(S_CLANK, -8.0, 0.9)
		hole.queue_free()
		for l in leaves:
			(l[0] as ColorRect).queue_free())
	_boot(b)
	await _wait(0.8)


func irtijbot() -> void:
	var x: float = SPOTS["irtijbot"]
	var g: float = level.GROUND_Y
	# the deck plate at his feet opens: a dark hole, cyan light up out of it
	var hole := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in 16:
		var a := TAU * i / 16.0
		pts.append(Vector2(cos(a) * 80.0, sin(a) * 14.0))
	hole.polygon = pts
	hole.color = Color(0.03, 0.08, 0.1)
	hole.position = Vector2(x, g)
	hole.scale = Vector2(0.0, 1.0)
	add_child(hole)
	var beam := Polygon2D.new()
	beam.polygon = PackedVector2Array([Vector2(-80, 0), Vector2(80, 0), Vector2(110, -460), Vector2(-110, -460)])
	beam.color = Color(0.3, 0.9, 1.0, 0.0)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	beam.material = add
	beam.position = Vector2(x, g)
	_sfx(S_SERVO, -3.0, 0.65)
	var o := create_tween().set_parallel()
	o.tween_property(hole, "scale:x", 1.0, 0.4).set_ease(Tween.EASE_OUT)
	await o.finished
	# him and the lift's platform, under the floor; the floor in front of him hides what's still below
	var b := _bot("irtijbot")
	b.position.y = g + 300.0
	add_child(b)
	var plat := ColorRect.new()
	plat.color = Color(0.42, 0.45, 0.5)
	plat.size = Vector2(150, 10)
	add_child(plat)
	add_child(beam)
	var front := Sprite2D.new()
	front.texture = LAB
	front.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	front.centered = false
	front.region_enabled = true
	front.region_rect = Rect2((x - 120.0) / K, g / K + 1.0, 240.0 / K, 150.0 - g / K - 1.0)
	front.scale = Vector2.ONE * K
	front.position = Vector2(x - 120.0, g + K)
	add_child(front)
	_sfx(S_LIFT, 0.0)
	_sfx(S_HISS, -6.0, 0.8)
	var rise := create_tween().set_parallel()
	rise.tween_method(func(y: float) -> void:
		b.position.y = y
		plat.position = Vector2(x - 75.0, y - 4.0), g + 300.0, g, 2.0).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	rise.tween_property(beam, "color:a", 0.35, 0.6)
	await rise.finished
	level.shake(0.25, 6.0)
	var c := create_tween().set_parallel()
	c.tween_property(beam, "color:a", 0.0, 0.5)
	c.tween_property(hole, "scale:x", 0.0, 0.5).set_delay(0.2)
	c.tween_property(plat, "modulate:a", 0.0, 0.3)
	c.chain().tween_callback(func() -> void:
		for n in [beam, hole, plat, front]:
			(n as Node).queue_free())
	_boot(b)
	await _wait(0.8)


func kimreybot() -> void:
	var x: float = SPOTS["kimreybot"]
	var g: float = level.GROUND_Y
	var b := _bot("kimreybot")
	b.position = Vector2.ZERO
	# drawn inside a box that grows down with the scan line: only what's been scanned shows
	var clip := ColorRect.new()
	clip.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	var top := g - 300.0
	clip.position = Vector2(x - 200.0, top)
	clip.size = Vector2(400, 0)
	add_child(clip)
	b.position = Vector2(200.0, g - top)
	b.modulate = Color(1.4, 0.5, 0.45)
	clip.add_child(b)
	var line := ColorRect.new()
	line.color = Color(1.0, 0.15, 0.1)
	line.size = Vector2(240, 4)
	line.position = Vector2(x - 120, top)
	add_child(line)
	var glow := ColorRect.new()
	glow.color = Color(1.0, 0.3, 0.2, 0.35)
	glow.size = Vector2(240, 14)
	add_child(glow)
	_sfx(S_SCAN, 0.0)
	var scan := create_tween()
	scan.tween_method(func(v: float) -> void:
		var y := top + v * 300.0
		clip.size.y = v * 300.0
		line.position.y = y
		glow.position = Vector2(x - 120, y - 5)
		line.modulate.a = 0.6 + 0.4 * randf(), 0.0, 1.0, 1.3)
	await scan.finished
	line.queue_free()
	glow.queue_free()
	# out of the clip box, solid
	clip.remove_child(b)
	add_child(b)
	b.position = Vector2(x, g)
	clip.queue_free()
	var settle := b.create_tween()
	settle.tween_property(b, "modulate", Color(2.0, 2.0, 2.0), 0.05)
	settle.tween_property(b, "modulate", Color.WHITE, 0.3)
	_boot(b)
	await _wait(0.8)
