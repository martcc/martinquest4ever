extends Node2D
## Joseph hits the giant red button (Martin, 2026-12-26): the 3rd floor lounge turns into a robotics lab
## around the party. The lights cut, a klaxon starts and the room goes red; alarm beacons drop out of
## the ceiling and sweep; blast shutters roll down over both ways out and slam; the floor splits down
## the middle onto a lit shaft, steam venting; then the walls flip over panel by panel, from the middle
## out, into the lab (bg_lab3.png, tools/build_lab3.py), the deck plates close over the shaft, and the
## power comes up. Sounds: tools/sfx_recorded/build_lab_sfx.py.
## Katherine's audio (assets/audio/lab_alarm_katherine.ogg) loops with the klaxon as the alarm.
## After play() the beacons and the klaxon keep going (the bots come in under them) until alarm_off().
## Sets lounge3/lab: the lab and its shutters are then decals of the lounge (gssm_level.json).

const LOUNGE := preload("res://assets/gssm/bg_lounge3.png")
const LAB := preload("res://assets/gssm/bg_lab3.png")
const SHUTTER_DOOR := preload("res://assets/gssm/lab3/shutter_door.png")
const SHUTTER_EXIT := preload("res://assets/gssm/lab3/shutter_exit.png")
const BEACON := preload("res://assets/gssm/lab3/beacon.png")
const PIT := preload("res://assets/gssm/lab3/pit.png")
const S_BUTTON := preload("res://assets/sfx/lab_button.wav")
const S_KLAXON := preload("res://assets/sfx/lab_klaxon.wav")
## Katherine (Martin, 2026-12-26): the alarm's voice, looping over the klaxon until alarm_off().
## Original: assets/audio/_source/katherine_original.mp3
const S_KATHERINE := preload("res://assets/audio/lab_alarm_katherine.ogg")
const S_SLAM := preload("res://assets/sfx/lab_slam.wav")
const S_SHUTTER := preload("res://assets/sfx/lab_shutter.wav")
const S_GRIND := preload("res://assets/sfx/lab_grind.wav")
const S_HISS := preload("res://assets/sfx/lab_hiss.wav")
const S_CLANK := preload("res://assets/sfx/lab_clank.wav")
const S_POWER := preload("res://assets/sfx/lab_powerup.wav")

const K := 4.0                    # world px per bg px
const CEIL := 16
const FLOOR_Y := 112
const H := 150
const W := 480
const SPLIT := Vector2i(190, 290)  # the floor seam, bg x
const COL := 24                    # wall panel width, bg px (the lab's panels)

var level: Node
## The camera's target (a Node2D the level's camera follows): swung to the middle of the room for the
## shutters, the floor and the walls, then back to where it was.
var focus: Node2D
var _wash: ColorRect
var _dim: CanvasModulate
var _klaxon: AudioStreamPlayer
var _katherine: AudioStreamPlayer
var _beacons: Array = []
var _cones: Array = []
var _t := 0.0


func _process(delta: float) -> void:
	_t += delta
	# the beacons' light sweeps round (a cone squashed side to side, brightest facing out)
	for i in _cones.size():
		var cone: Polygon2D = _cones[i]
		var s := sin(_t * 5.0 + float(i) * 1.7)
		cone.scale.x = s
		cone.modulate.a = 0.10 + 0.22 * absf(s)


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


func _sprite(tex: Texture2D, bgx: float, bgy: float, parent: Node = self) -> Sprite2D:
	var sp := Sprite2D.new()
	sp.texture = tex
	sp.centered = false
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sp.scale = Vector2.ONE * K
	sp.position = Vector2(bgx, bgy) * K
	parent.add_child(sp)
	return sp


## Grit and sparks off a point (world px): little squares flung out, falling.
func _burst(at: Vector2, n: int, col: Color, speed := 260.0, up := 1.0) -> void:
	for i in n:
		var p := ColorRect.new()
		var sz := randf_range(4.0, 9.0)
		p.size = Vector2(sz, sz)
		p.color = col.lerp(Color.WHITE, randf() * 0.4)
		p.position = at
		p.z_index = 20
		add_child(p)
		var v := Vector2(randf_range(-1, 1), -randf_range(0.2, 1.0) * up).normalized() * randf_range(0.4, 1.0) * speed
		var tw := p.create_tween().set_parallel()
		tw.tween_property(p, "position", at + v * 0.6 + Vector2(0, 160), 0.7).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(p, "modulate:a", 0.0, 0.7).set_delay(0.2)
		tw.chain().tween_callback(p.queue_free)


## A puff of steam (world px), billowing up and out.
func _steam(at: Vector2, n := 10) -> void:
	for i in n:
		var puff := Polygon2D.new()
		var pts := PackedVector2Array()
		var r := randf_range(18.0, 34.0)
		for k in 10:
			var a := TAU * k / 10.0
			pts.append(Vector2(cos(a), sin(a)) * r * randf_range(0.8, 1.1))
		puff.polygon = pts
		puff.color = Color(0.85, 0.92, 0.95, 0.55)
		puff.position = at + Vector2(randf_range(-30, 30), 0)
		puff.z_index = 25
		add_child(puff)
		var tw := puff.create_tween().set_parallel()
		tw.tween_property(puff, "position", puff.position + Vector2(randf_range(-80, 80), -randf_range(140, 300)), 1.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		tw.tween_property(puff, "scale", Vector2.ONE * randf_range(2.0, 3.2), 1.6)
		tw.tween_property(puff, "modulate:a", 0.0, 1.6).set_ease(Tween.EASE_IN)
		tw.chain().tween_callback(puff.queue_free)


func play() -> void:
	z_index = 0
	# right over the background and its decals, behind the party
	level.add_child(self)
	level.move_child(self, level._decals.get_index() + 1)
	_wash = ColorRect.new()
	_wash.size = Vector2(W * K, 600.0)
	_wash.color = Color(1.0, 0.05, 0.02, 0.0)
	_wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wash.z_index = 30
	level.fx_layer.add_child(_wash)
	_dim = CanvasModulate.new()
	_dim.color = Color.WHITE
	level.add_child(_dim)

	# 1. the button: a heavy clunk, a beat of nothing, then the lights die
	_sfx(S_BUTTON, 2.0)
	level.shake(0.25, 6.0)
	await _wait(0.9)
	var cut := create_tween()
	cut.tween_property(_dim, "color", Color(0.32, 0.3, 0.34), 0.08)
	_sfx(S_POWER, -8.0, 0.55)    # a power-down groan (the power-up, slowed)
	await _wait(0.8)
	# 2. the klaxon, the red wash pulsing with it
	_klaxon = AudioStreamPlayer.new()
	_klaxon.stream = S_KLAXON
	_klaxon.volume_db = -14.0    # under Katherine
	add_child(_klaxon)
	_klaxon.finished.connect(_klaxon.play)
	_klaxon.play()
	_katherine = AudioStreamPlayer.new()
	_katherine.stream = S_KATHERINE
	_katherine.volume_db = -6.0
	add_child(_katherine)
	_katherine.finished.connect(_katherine.play)
	_katherine.play()
	var pulse := _wash.create_tween().set_loops()
	pulse.tween_property(_wash, "color:a", 0.30, 0.3).set_trans(Tween.TRANS_SINE)
	pulse.tween_property(_wash, "color:a", 0.06, 0.3).set_trans(Tween.TRANS_SINE)
	await _wait(0.6)
	# 3. the beacons drop out of the ceiling on their arms and start turning
	for i in 4:
		var bx: float = [58.0, 176.0, 304.0, 418.0][i]
		var b := _sprite(BEACON, bx - 6.0, -52.0)
		b.z_index = 5
		_beacons.append(b)
		var cone := Polygon2D.new()
		cone.polygon = PackedVector2Array([Vector2(0, 0), Vector2(-170, 440), Vector2(170, 440)])
		cone.color = Color(1.0, 0.1, 0.05, 1.0)
		var add := CanvasItemMaterial.new()
		add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		cone.material = add
		cone.modulate.a = 0.0
		var holder := Node2D.new()
		holder.position = Vector2(6, 46)
		b.add_child(holder)
		cone.position = Vector2.ZERO
		holder.add_child(cone)
		holder.scale = Vector2.ONE / K
		var drop := b.create_tween()
		drop.tween_interval(0.18 * i)
		drop.tween_property(b, "position:y", (CEIL - 22) * K, 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		drop.tween_callback(func() -> void:
			_sfx(S_CLANK, -6.0, randf_range(0.7, 0.85))
			_cones.append(cone)
			var flash := b.create_tween().set_loops()
			flash.tween_property(b, "modulate", Color(1.8, 1.2, 1.2), 0.25)
			flash.tween_property(b, "modulate", Color.WHITE, 0.25))
	await _wait(1.0)
	var home_x := focus.position.x if focus != null else 0.0
	if focus != null:
		var pan := create_tween()
		pan.tween_property(focus, "position:x", 900.0, 1.2).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
		await pan.finished
	# 4. the shutter over the double doors (the lounge's only way in and out), rolling down and slamming
	await _shutter(SHUTTER_DOOR, 209.0, 38.0)
	await _wait(0.5)
	# 5. the floor splits down the middle onto the shaft, venting steam
	await _split_floor()
	await _wait(0.4)
	# 6. the walls flip over into the lab, from the middle out
	await _flip_walls()
	# 7. the deck closes over the shaft, and the power comes up
	await _close_floor()
	_sfx(S_POWER, 0.0)
	if focus != null:
		var back := create_tween()
		back.tween_property(focus, "position:x", home_x, 1.3).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	await _wait(1.3)
	var up := create_tween()
	up.tween_property(_dim, "color", Color(0.78, 0.82, 0.9), 0.15)
	up.tween_property(_dim, "color", Color(0.45, 0.45, 0.5), 0.08)
	up.tween_property(_dim, "color", Color(0.85, 0.88, 0.95), 0.12)
	level.shake(0.4, 8.0)
	await up.finished
	RPG.set_flag("lounge3/lab")
	level.refresh_decals()
	for n in _layer_children:
		if is_instance_valid(n):
			n.queue_free()
	_layer_children.clear()
	pulse.kill()
	var calm := _wash.create_tween().set_loops()
	calm.tween_property(_wash, "color:a", 0.16, 0.45).set_trans(Tween.TRANS_SINE)
	calm.tween_property(_wash, "color:a", 0.02, 0.45).set_trans(Tween.TRANS_SINE)
	_klaxon.volume_db = -19.0
	_katherine.volume_db = -11.0


## The alarm stops (the fight's starting): the klaxon fades, the beacons go back up, the red goes.
func alarm_off() -> void:
	if _klaxon != null:
		_klaxon.finished.disconnect(_klaxon.play)
		var f := create_tween()
		f.tween_property(_klaxon, "volume_db", -60.0, 0.6)
		f.tween_callback(_klaxon.stop)
	if _katherine != null:
		_katherine.finished.disconnect(_katherine.play)
		var fk := create_tween()
		fk.tween_property(_katherine, "volume_db", -60.0, 0.6)
		fk.tween_callback(_katherine.stop)
	if _wash != null:
		var w := _wash.create_tween()
		w.tween_property(_wash, "color:a", 0.0, 0.6)
		w.tween_callback(_wash.queue_free)
	if _dim != null:
		var d := create_tween()
		d.tween_property(_dim, "color", Color.WHITE, 0.6)
		d.tween_callback(_dim.queue_free)
	for b: Sprite2D in _beacons:
		var t := b.create_tween()
		t.tween_property(b, "position:y", -52.0 * K, 0.5).set_ease(Tween.EASE_IN)
	_cones.clear()
	await _wait(0.7)


func finish() -> void:
	if _wash != null and is_instance_valid(_wash):
		_wash.queue_free()
	if _dim != null and is_instance_valid(_dim):
		_dim.queue_free()
	queue_free()


var _layer_children: Array = []


## A shutter rolling down out of its slot at the top of the frame (region grows), then slamming.
func _shutter(tex: Texture2D, bgx: float, top: float) -> void:
	var sp := _sprite(tex, bgx, top)
	sp.z_index = 4
	sp.region_enabled = true
	sp.region_rect = Rect2(0, tex.get_height(), tex.get_width(), 0)
	_layer_children.append(sp)
	_sfx(S_SHUTTER, -2.0)
	var hgt := float(tex.get_height())
	var roll := create_tween()
	roll.tween_method(func(v: float) -> void:
		sp.region_rect = Rect2(0, hgt - v, tex.get_width(), v), 0.0, hgt, 0.55).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	await roll.finished
	_sfx(S_SLAM, 1.0, randf_range(0.92, 1.05))
	level.shake(0.45, 12.0)
	var foot := Vector2((bgx + tex.get_width() / 2.0) * K, (FLOOR_Y - 6) * K)
	_burst(foot, 18, Color(0.55, 0.52, 0.48), 320.0)
	_burst(foot + Vector2(0, -8), 10, Color(1.0, 0.75, 0.3), 380.0)
	_steam(foot, 4)


func _split_floor() -> void:
	var x0 := float(SPLIT.x)
	var x1 := float(SPLIT.y)
	var mid := (x0 + x1) / 2.0
	var pit := _sprite(PIT, x0, FLOOR_Y)
	pit.z_index = 1
	_layer_children.append(pit)
	# the shaft's light, up out of the floor
	var glow := Polygon2D.new()
	glow.polygon = PackedVector2Array([Vector2(x0 * K, FLOOR_Y * K), Vector2(x1 * K, FLOOR_Y * K),
		Vector2((x1 + 40) * K, (CEIL + 10) * K), Vector2((x0 - 40) * K, (CEIL + 10) * K)])
	glow.color = Color(0.3, 0.9, 1.0, 0.0)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow.material = add
	glow.z_index = 3
	add_child(glow)
	_layer_children.append(glow)
	# the two halves of carpet over it, from the lounge, drawn back into the floor
	var lw := mid - x0
	var left := _sprite(LOUNGE, x0, FLOOR_Y)
	left.region_enabled = true
	left.region_rect = Rect2(x0, FLOOR_Y, lw, H - FLOOR_Y)
	left.z_index = 2
	var right := _sprite(LOUNGE, mid, FLOOR_Y)
	right.region_enabled = true
	right.region_rect = Rect2(mid, FLOOR_Y, x1 - mid, H - FLOOR_Y)
	right.z_index = 2
	_layer_children.append_array([left, right])
	_sfx(S_GRIND, 2.0)
	_sfx(S_HISS, -2.0)
	level.shake(2.6, 7.0)
	_steam(Vector2(mid * K, FLOOR_Y * K + 20), 14)
	var open := create_tween()
	open.tween_method(func(v: float) -> void:
		var w := lw * (1.0 - v)
		left.region_rect = Rect2(x0, FLOOR_Y, w, H - FLOOR_Y)
		right.region_rect = Rect2(x1 - w, FLOOR_Y, w, H - FLOOR_Y)
		right.position.x = (x1 - w) * K
		glow.color.a = 0.28 * v, 0.0, 1.0, 2.4).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	await _wait(1.1)
	_sfx(S_HISS, 0.0, 0.85)
	_steam(Vector2(x0 * K, FLOOR_Y * K + 10), 8)
	_steam(Vector2(x1 * K, FLOOR_Y * K + 10), 8)
	await open.finished


func _flip_walls() -> void:
	var n := W / COL
	var order: Array = range(n)
	order.sort_custom(func(a, b): return absf(float(a) + 0.5 - n / 2.0) < absf(float(b) + 0.5 - n / 2.0))
	var cols: Array = []
	for i in n:
		var x0 := float(i * COL)
		var centre := x0 + COL / 2.0
		var hgt := float(FLOOR_Y) if (centre > SPLIT.x and centre < SPLIT.y) else float(H)
		var sp := Sprite2D.new()
		sp.texture = LOUNGE
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sp.region_enabled = true
		sp.region_rect = Rect2(x0, 0, COL, hgt)
		sp.centered = true
		sp.scale = Vector2.ONE * K
		sp.position = Vector2(centre, hgt / 2.0) * K
		sp.z_index = 3
		add_child(sp)
		_layer_children.append(sp)
		cols.append(sp)
	# the shutters stay in front of the flipping wall
	for c in _layer_children:
		if c is Sprite2D and (c as Sprite2D).texture in [SHUTTER_DOOR, SHUTTER_EXIT]:
			(c as Sprite2D).z_index = 6
	var gap := 0.11
	for rank in order.size():
		var sp: Sprite2D = cols[order[rank]]
		var tw := sp.create_tween()
		tw.tween_interval(gap * float(rank / 2))
		tw.tween_property(sp, "scale:x", 0.0, 0.1).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_SINE)
		tw.tween_callback(func() -> void:
			sp.texture = LAB
			sp.modulate = Color(2.2, 2.4, 2.6))
		tw.tween_property(sp, "scale:x", K, 0.12).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		tw.parallel().tween_property(sp, "modulate", Color.WHITE, 0.3)
		if rank % 2 == 0:
			tw.tween_callback(func() -> void:
				_sfx(S_CLANK, -4.0, randf_range(0.85, 1.2))
				_burst(sp.position + Vector2(-COL * K / 2.0, randf_range(-120, 60)), 6, Color(1.0, 0.8, 0.35), 220.0))
	await _wait(gap * float(order.size() / 2) + 0.5)


func _close_floor() -> void:
	var x0 := float(SPLIT.x)
	var x1 := float(SPLIT.y)
	var mid := (x0 + x1) / 2.0
	var lw := mid - x0
	var left := _sprite(LAB, x0, FLOOR_Y)
	left.region_enabled = true
	left.region_rect = Rect2(x0, FLOOR_Y, 0, H - FLOOR_Y)
	left.z_index = 4
	var right := _sprite(LAB, x1, FLOOR_Y)
	right.region_enabled = true
	right.region_rect = Rect2(x1, FLOOR_Y, 0, H - FLOOR_Y)
	right.z_index = 4
	_layer_children.append_array([left, right])
	_sfx(S_GRIND, -1.0, 1.25)
	var shut := create_tween()
	shut.tween_method(func(v: float) -> void:
		var w := lw * v
		left.region_rect = Rect2(x0, FLOOR_Y, w, H - FLOOR_Y)
		right.region_rect = Rect2(x1 - w, FLOOR_Y, w, H - FLOOR_Y)
		right.position.x = (x1 - w) * K, 0.0, 1.0, 1.1).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	await shut.finished
	_sfx(S_SLAM, -1.0, 0.8)
	_sfx(S_HISS, -4.0)
	level.shake(0.4, 10.0)
	_steam(Vector2(mid * K, FLOOR_Y * K), 10)
