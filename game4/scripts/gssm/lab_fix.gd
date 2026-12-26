extends Node2D
## The lab-fix scene's moving parts (Martin, 2026-12-26; sac_story.gd _lab_fix runs the scene and the lines):
## the giant computer's screen (the Claude mark, the working screen, a giant green check), the blast shutters
## rolling back up, and the vat that slides out of the wall with Kirtinator (Act I) in it: the liquid drains,
## the glass lifts, he powers up and steps out. Art: tools/build_lab3.py (assets/gssm/lab3/), Kirtinator:
## tools/build_kirtinator.py. Drawn just over the decals (the screen, the shutters); the vat stands with the party.

const S_DATA := preload("res://assets/sfx/lab_data.wav")
const S_POWER := preload("res://assets/sfx/lab_powerup.wav")
const S_SHUTTER := preload("res://assets/sfx/lab_shutter.wav")
const S_SLAM := preload("res://assets/sfx/lab_slam.wav")
const S_GRIND := preload("res://assets/sfx/lab_grind.wav")
const S_HISS := preload("res://assets/sfx/lab_hiss.wav")
const S_BOOT := preload("res://assets/sfx/lab_boot.wav")
const S_LIFT := preload("res://assets/sfx/lab_lift.wav")
const S_SCAN := preload("res://assets/sfx/lab_scan.wav")
const SCREEN := Vector2(20, 26)      # bg px (tools/build_lab3.py SCREEN)
const L := "res://assets/gssm/lab3/"

var level: Node
var screen: Sprite2D
var vat: Node2D
var kirti: AnimatedSprite2D
var _glass: Sprite2D
var _hole: Node2D
var _hole_pit: Polygon2D
var _hole_glow: Polygon2D
var _hole_rim: Line2D
var _hole_lid_l: Polygon2D
var _hole_lid_r: Polygon2D
var _vat_clip: ColorRect
var _hole_at := Vector2.ZERO
const HOLE_HW := 84.0   # the hatch's half width and half depth on the floor (world px)
const HOLE_HD := 16.0


func setup(lv: Node) -> void:
	level = lv
	lv.add_child(self)
	lv.move_child(self, lv._decals.get_index() + 1)
	screen = Sprite2D.new()
	screen.centered = false
	screen.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	screen.scale = Vector2.ONE * lv.SCALE
	screen.position = SCREEN * lv.SCALE
	add_child(screen)
	show_screen("idle")


func _sfx(stream: AudioStream, db := 0.0, pitch := 1.0) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.volume_db = db
	p.pitch_scale = pitch
	add_child(p)
	p.play()
	p.finished.connect(p.queue_free)
	return p


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func show_screen(state: String) -> void:
	screen.texture = load(L + "screen_%s.png" % state)


## The Claude mark comes up: a flicker on, then steady.
func claude() -> void:
	_sfx(S_SCAN, -8.0, 1.4)
	for i in 3:
		show_screen("claude")
		await _wait(0.06)
		show_screen("off")
		await _wait(0.06)
	show_screen("claude")


## Working: the code fills in, the bar crawls along, the mark spins.
func work(secs: float) -> void:
	var p := _sfx(S_DATA, -10.0)
	var t := 0.0
	var f := 0
	while t < secs:
		show_screen("work_%d" % mini(3, int(4.0 * t / secs)))
		screen.modulate = Color(1, 1, 1) if f % 2 else Color(0.92, 0.92, 0.92)
		await _wait(0.25)
		t += 0.25
		f += 1
	screen.modulate = Color.WHITE
	if is_instance_valid(p):
		p.stop()


func check() -> void:
	show_screen("check")
	_sfx(S_POWER, -4.0, 1.2)
	var tw := create_tween()
	for i in 3:
		tw.tween_property(screen, "modulate", Color(1.6, 1.8, 1.6), 0.1)
		tw.tween_property(screen, "modulate", Color.WHITE, 0.2)
	await tw.finished


## The blast shutter over the double doors rolls back up into the ceiling.
func open_shutters() -> void:
	var S: float = level.SCALE
	var rolls: Array = []
	for d: Array in [["shutter_door.png", Vector2(209, 38)]]:
		var s := Sprite2D.new()
		s.texture = load(L + String(d[0]))
		s.centered = false
		s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		s.scale = Vector2.ONE * S
		s.position = (d[1] as Vector2) * S
		s.region_enabled = true
		s.region_rect = Rect2(Vector2.ZERO, s.texture.get_size())
		add_child(s)
		rolls.append(s)
	RPG.set_flag("lounge3/lab_fixed")   # the static shutters go: these take their place and roll up
	level.refresh_decals()
	_sfx(S_SHUTTER, 0.0, 0.8)
	_sfx(S_HISS, -6.0)
	for s: Sprite2D in rolls:
		var h: float = s.texture.get_height()
		var w: float = s.texture.get_width()
		var tw := create_tween()
		tw.tween_method(func(v: float) -> void:
			# what's left of it: its bottom slats, hanging from the top as it coils up
			s.region_rect = Rect2(0, h - v, w, v), h, 0.0, 1.6).set_ease(Tween.EASE_IN_OUT)
	await _wait(1.7)
	for s in rolls:
		(s as Node).queue_free()
	_sfx(S_SLAM, -8.0, 1.5)


## The fifth vat slides out of the vat wall and across the floor to x, Kirtinator floating inside.
func vat_out(to_x: float) -> void:
	var S: float = level.SCALE
	vat = Node2D.new()
	var frame := Sprite2D.new()
	frame.texture = load(L + "vat_frame.png")
	frame.centered = false
	frame.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	frame.offset = Vector2(-15, -82)
	vat.add_child(frame)
	kirti = level.make_actor("kirtinator")
	kirti.play(&"stand")
	# the actor is scaled for the map (x3) and the vat is in bg px (x4): inside the vat node, x 3/4
	kirti.scale = Vector2.ONE * float(level.BATTLE.ENEMY_ART["kirtinator"]["scale"]) / S
	kirti.position = Vector2(0, -12)
	kirti.modulate = Color(0.45, 0.85, 0.8)
	vat.add_child(kirti)
	_glass = Sprite2D.new()
	_glass.texture = load(L + "vat_glass.png")
	_glass.centered = false
	_glass.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_glass.offset = Vector2(-13, -76)
	_glass.region_enabled = true
	_glass.region_rect = Rect2(Vector2.ZERO, _glass.texture.get_size())
	vat.add_child(_glass)
	vat.scale = Vector2.ONE * S
	# a hatch opens in the floor and the vat rises up out of it (Martin): the vat sits in a clip whose
	# bottom is the hole's front lip, so it's hidden until it comes up through the floor
	_hole_at = Vector2(to_x, level.GROUND_Y + 2.0)
	_hole = Node2D.new()
	level._party.add_child(_hole)
	level._party.move_child(_hole, 0)
	_hole_pit = Polygon2D.new()
	_hole_pit.color = Color(0.02, 0.04, 0.06)
	_hole.add_child(_hole_pit)
	_hole_glow = Polygon2D.new()
	_hole_glow.color = Color(0.3, 0.9, 1.0, 0.0)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_hole_glow.material = add
	_hole.add_child(_hole_glow)
	_hole_rim = Line2D.new()
	_hole_rim.width = 4.0
	_hole_rim.default_color = Color(0.55, 0.6, 0.66)
	_hole_rim.closed = true
	_hole.add_child(_hole_rim)
	_hole_lid_l = Polygon2D.new()
	_hole_lid_r = Polygon2D.new()
	for lid: Polygon2D in [_hole_lid_l, _hole_lid_r]:
		lid.color = Color(0.33, 0.36, 0.42)
		_hole.add_child(lid)
	_set_hole(0.0, 0.0)
	_vat_clip = ColorRect.new()
	_vat_clip.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	_vat_clip.position = Vector2(to_x - 200.0, _hole_at.y - 900.0)
	_vat_clip.size = Vector2(400.0, 900.0 + HOLE_HD)          # down to the hole's front lip
	level._party.add_child(_vat_clip)
	level._party.move_child(_vat_clip, 1)
	_vat_clip.add_child(vat)
	var floor_y: float = level.GROUND_Y + 6.0
	vat.position = Vector2(to_x, floor_y + 90.0 * S) - _vat_clip.position   # clip-local, below the floor
	vat.modulate = Color(0.55, 0.6, 0.65)
	# the hatch: a seam, the lids slide apart, the light comes up out of the hole
	_sfx(S_GRIND, -4.0, 1.3)
	level.shake(0.6, 2.0)
	var open := create_tween()
	open.tween_method(func(v: float) -> void: _set_hole(minf(1.0, v * 3.0), v), 0.0, 1.0, 0.9) \
		.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	await open.finished
	_sfx(S_LIFT, -2.0)
	level.shake(1.6, 3.0)
	var tw := create_tween().set_parallel().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(vat, "position:y", floor_y - _vat_clip.position.y, 1.8)
	tw.tween_property(vat, "modulate", Color.WHITE, 1.8)
	await tw.finished
	_sfx(S_SLAM, -6.0, 0.8)
	level.shake(0.3, 5.0)


## The hatch in the floor: open 0..1 is how far the seam has spread, lids 0..1 how far the lids have slid
## apart. A pixel-stepped ellipse in perspective, a metal rim, and cyan light from below.
func _hole_poly(hw: float, hd: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 24:
		var a := TAU * i / 24.0
		pts.append((_hole_at + Vector2(cos(a) * hw, sin(a) * hd)).snapped(Vector2(4, 4)))
	return pts


func _set_hole(seam: float, lids: float) -> void:
	var hw := HOLE_HW * maxf(seam, 0.02)
	_hole_pit.polygon = _hole_poly(hw, HOLE_HD)
	_hole_glow.polygon = _hole_poly(hw * 0.8, HOLE_HD * 0.6)
	_hole_glow.color.a = 0.35 * lids
	_hole_rim.points = _hole_poly(hw + 2.0, HOLE_HD + 2.0)
	_hole_rim.visible = seam > 0.05
	# each lid is a slice of the ellipse from its outer edge, getting narrower as it slides out under the floor
	var half := 1.0 - lids
	var l := PackedVector2Array()
	var r := PackedVector2Array()
	var n := 10
	for side in 2:
		var pts := PackedVector2Array()
		for k in n + 1:            # along the top edge, then back along the bottom
			var x := -hw + hw * half * k / float(n)
			pts.append(Vector2(x, -HOLE_HD * sqrt(maxf(0.0, 1.0 - pow(x / hw, 2.0)))))
		for k in range(n, -1, -1):
			var x := -hw + hw * half * k / float(n)
			pts.append(Vector2(x, HOLE_HD * sqrt(maxf(0.0, 1.0 - pow(x / hw, 2.0)))))
		for k in pts.size():
			var q := pts[k]
			if side == 1:
				q.x = -q.x
			pts[k] = (_hole_at + q).snapped(Vector2(4, 4))
		if side == 0:
			l = pts
		else:
			r = pts
	_hole_lid_l.polygon = l
	_hole_lid_r.polygon = r
	_hole_lid_l.visible = half > 0.02
	_hole_lid_r.visible = half > 0.02


## The liquid drains, the glass lifts off, he powers up (the visor flares) and steps out onto the floor.
func release() -> void:
	_sfx(S_HISS, 0.0)
	var h: float = _glass.texture.get_height()
	var w: float = _glass.texture.get_width()
	var drain := create_tween()
	drain.tween_method(func(v: float) -> void:
		_glass.region_rect = Rect2(0, v, w, h - v)
		_glass.offset = Vector2(-13, -76 + v), 0.0, h - 8.0, 1.6)
	await drain.finished
	_sfx(S_LIFT, -2.0, 1.2)
	var up := create_tween().set_parallel()
	up.tween_property(_glass, "position:y", -120.0, 1.0).set_ease(Tween.EASE_IN)
	up.tween_property(_glass, "modulate:a", 0.0, 1.0)
	await up.finished
	_sfx(S_BOOT, 0.0)
	var on := create_tween()
	on.tween_property(kirti, "modulate", Color(1.8, 0.7, 0.6), 0.15)
	on.tween_property(kirti, "modulate", Color.WHITE, 0.5)
	await on.finished
	# out of the vat onto the floor, in the level's own space (with the party)
	var gp := kirti.global_position
	vat.remove_child(kirti)
	level._party.add_child(kirti)
	kirti.global_position = gp
	kirti.scale = Vector2.ONE * float(level.BATTLE.ENEMY_ART["kirtinator"]["scale"])
	var step := create_tween()
	step.tween_property(kirti, "position:y", level.GROUND_Y, 0.25).set_ease(Tween.EASE_IN)
	await step.finished
	_sfx(S_SLAM, -10.0, 1.6)
	await _wait(0.5)
	# the empty vat sinks back down into the floor and the hatch shuts over it
	_sfx(S_GRIND, -8.0, 1.5)
	var back := create_tween().set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
	back.tween_property(vat, "position:y", vat.position.y + 90.0 * level.SCALE, 1.2)
	await back.finished
	var shut := create_tween()
	shut.tween_method(func(v: float) -> void: _set_hole(1.0, v), 1.0, 0.0, 0.6).set_ease(Tween.EASE_IN)
	await shut.finished
	_sfx(S_SLAM, -10.0, 1.2)
	_hole.queue_free()
	_vat_clip.queue_free()
	vat.queue_free()
	vat = null


## RIDE MODE: he folds down into the RC car (the four transform frames), then he's the car.
func to_car() -> Vector2:
	_sfx(S_LIFT, -4.0, 1.6)
	kirti.play(&"transform")
	await kirti.animation_finished
	_sfx(S_BOOT, -4.0, 1.5)
	var at := kirti.position
	kirti.queue_free()
	return at


func finish() -> void:
	if vat != null and is_instance_valid(vat):
		vat.queue_free()
	queue_free()
