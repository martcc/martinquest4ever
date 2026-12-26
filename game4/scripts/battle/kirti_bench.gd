extends Node2D
## The lab fight's second wave (Martin, 2026-12-26). The three robot people are down in pieces:
## the floor splits open at their feet; drones fly in, lift the pieces up in tractor beams and carry
## them off; the floor opens all the way and up out of it comes a normal park bench with MECHA KIRTI
## slumped on it, wired to the bench and the floor by twenty cables, two data towers rising either side
## of him, screens scrolling. The cables unplug one after another, he powers up and gets up, the bench
## and the towers sink away, the floor closes, and he joins the fight: the boss of the floor.
## Battle data: "phase2": {"script": "res://scripts/battle/kirti_bench.gd"} (rpg_stats.json lab_bots).
## Art: tools/build_lab3.py (bench.png, tower.png). Sounds: tools/sfx_recorded/build_lab_sfx.py.

const BENCH := preload("res://assets/gssm/lab3/bench.png")
const TOWER := preload("res://assets/gssm/lab3/tower.png")
const S_GRIND := preload("res://assets/sfx/lab_grind.wav")
const S_HISS := preload("res://assets/sfx/lab_hiss.wav")
const S_DRONE := preload("res://assets/sfx/lab_drone.wav")
const S_TRACTOR := preload("res://assets/sfx/lab_tractor.wav")
const S_LIFT := preload("res://assets/sfx/lab_lift.wav")
const S_DATA := preload("res://assets/sfx/lab_data.wav")
const S_UNPLUG := preload("res://assets/sfx/lab_unplug.wav")
const S_BOOT := preload("res://assets/sfx/lab_boot.wav")
const S_POWER := preload("res://assets/sfx/lab_powerup.wav")
const S_SLAM := preload("res://assets/sfx/lab_slam.wav")
const S_KLAXON := preload("res://assets/sfx/lab_klaxon.wav")

const SPOT := 1                       # Mecha Kirti stands on the middle enemy spot
const CABLES := 20

var bt: Node                          # the battle
var _stage: Node2D
var _pit: Polygon2D
var _glow: Polygon2D
var _clip: ColorRect                  # what rises is drawn inside this: only above the pit's near edge
var _risers: Node2D
var _kirti: AnimatedSprite2D
var _bench: Sprite2D
var _towers: Array = []
var _cables: Array = []
var _loops: Array = []
var _c := Vector2.ZERO                # the pit's centre (stage px)


func _sfx(stream: AudioStream, db := 0.0, pitch := 1.0) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.volume_db = db
	p.pitch_scale = pitch
	add_child(p)
	p.play()
	p.finished.connect(p.queue_free)
	return p


func _loop(stream: AudioStream, db: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.volume_db = db
	add_child(p)
	p.finished.connect(p.play)
	p.play()
	_loops.append(p)
	return p


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _shake(time: float, amp: float) -> void:
	var t := 0.0
	var home := _stage.position
	while t < time:
		var k := amp * (1.0 - t / time)
		_stage.position = home + Vector2(randf_range(-k, k), randf_range(-k, k) * 0.6)
		await get_tree().process_frame
		t += get_process_delta_time()
	_stage.position = home


func play(battle: Node) -> void:
	bt = battle
	_stage = bt._stage
	bt.add_child(self)
	bt._music_hold(true)
	var spot: Array = bt.ENEMY_SPOTS[SPOT]
	_c = Vector2(spot[0], spot[1] - 6.0)
	await _wait(0.8)
	await _open_seam()
	await _drones()
	await _open_wide()
	await _rise()
	await _unplug()
	await _wake()
	await _close()
	for l in _loops:
		(l as AudioStreamPlayer).finished.disconnect((l as AudioStreamPlayer).play)
		(l as AudioStreamPlayer).stop()
	bt._music_hold(false)
	# he's in: a real enemy now
	var kirti := _kirti
	var pos := kirti.global_position
	kirti.get_parent().remove_child(kirti)
	_stage.add_child(kirti)
	kirti.global_position = pos
	kirti.z_index = int(spot[1]) - 300
	bt.join_enemy("mecha_kirti", kirti, spot)
	queue_free()


# ---- the floor
func _pit_poly(open: float) -> PackedVector2Array:
	# a long opening in the floor in perspective, along the enemies' line (wider at the front)
	var hw := 250.0 * open
	var hd := 46.0 * open
	return PackedVector2Array([_c + Vector2(-hw, hd * 0.5), _c + Vector2(-hw * 0.82, -hd), _c + Vector2(hw * 0.82, -hd),
		_c + Vector2(hw, hd * 0.5)])


func _open_seam() -> void:
	_pit = Polygon2D.new()
	_pit.color = Color(0.02, 0.05, 0.07)
	_pit.z_index = 1
	_stage.add_child(_pit)
	_glow = Polygon2D.new()
	_glow.color = Color(0.3, 0.9, 1.0, 0.0)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = add
	_glow.z_index = 2
	_stage.add_child(_glow)
	_sfx(S_GRIND, 0.0)
	_sfx(S_KLAXON, -12.0)
	_shake(1.4, 6.0)
	var tw := create_tween()
	tw.tween_method(func(v: float) -> void:
		_pit.polygon = _pit_poly(v)
		_glow.polygon = PackedVector2Array([_c + Vector2(-250.0 * v * 0.8, -46.0 * v), _c + Vector2(250.0 * v * 0.8, -46.0 * v),
			_c + Vector2(230.0 * v, -330.0), _c + Vector2(-230.0 * v, -330.0)])
		_glow.color.a = 0.07 * v, 0.0, 0.12, 1.2).set_ease(Tween.EASE_OUT)
	await tw.finished


func _open_wide() -> void:
	_sfx(S_GRIND, 1.0, 0.9)
	_sfx(S_HISS, -2.0)
	_shake(1.2, 8.0)
	var tw := create_tween()
	tw.tween_method(func(v: float) -> void:
		_pit.polygon = _pit_poly(v)
		_glow.polygon = PackedVector2Array([_c + Vector2(-250.0 * v * 0.8, -46.0 * v), _c + Vector2(250.0 * v * 0.8, -46.0 * v),
			_c + Vector2(230.0 * v, -330.0), _c + Vector2(-230.0 * v, -330.0)])
		_glow.color.a = 0.07 + 0.04 * v, 0.12, 1.0, 1.1).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	await tw.finished


# ---- the drones
func _drone() -> Node2D:
	var d := Node2D.new()
	d.z_index = 400
	var body := Polygon2D.new()
	body.polygon = PackedVector2Array([Vector2(-26, -6), Vector2(-16, -14), Vector2(16, -14), Vector2(26, -6), Vector2(20, 8), Vector2(-20, 8)])
	body.color = Color(0.16, 0.17, 0.2)
	d.add_child(body)
	var top := Polygon2D.new()
	top.polygon = PackedVector2Array([Vector2(-14, -13), Vector2(14, -13), Vector2(10, -8), Vector2(-10, -8)])
	top.color = Color(0.36, 0.38, 0.44)
	d.add_child(top)
	for sx in [-1, 1]:
		var arm := Line2D.new()
		arm.width = 4.0
		arm.default_color = Color(0.12, 0.12, 0.14)
		arm.points = PackedVector2Array([Vector2(sx * 18, -8), Vector2(sx * 44, -16)])
		d.add_child(arm)
		var rotor := Polygon2D.new()
		var pts := PackedVector2Array()
		for k in 12:
			var a := TAU * k / 12.0
			pts.append(Vector2(cos(a) * 24.0, sin(a) * 4.0))
		rotor.polygon = pts
		rotor.color = Color(0.7, 0.72, 0.78, 0.35)
		rotor.position = Vector2(sx * 44, -18)
		d.add_child(rotor)
		var spin := rotor.create_tween().set_loops()
		spin.tween_property(rotor, "scale:x", 0.3, 0.03)
		spin.tween_property(rotor, "scale:x", 1.0, 0.03)
	var eye := Polygon2D.new()
	eye.polygon = PackedVector2Array([Vector2(-5, 0), Vector2(5, 0), Vector2(3, 5), Vector2(-3, 5)])
	eye.color = Color(1.0, 0.15, 0.1)
	eye.position = Vector2(0, 2)
	d.add_child(eye)
	var blink := eye.create_tween().set_loops()
	blink.tween_property(eye, "modulate:a", 0.3, 0.3)
	blink.tween_property(eye, "modulate:a", 1.0, 0.3)
	_stage.add_child(d)
	var bob := d.create_tween().set_loops()
	bob.tween_property(d, "position:y", 4.0, 0.4).as_relative().set_trans(Tween.TRANS_SINE)
	bob.tween_property(d, "position:y", -4.0, 0.4).as_relative().set_trans(Tween.TRANS_SINE)
	return d


func _drones() -> void:
	var piles: Array = []
	for e: Dictionary in bt.enemies:
		if e.has("break") and is_instance_valid(e["break"]):
			piles.append(e["break"])
	if piles.is_empty():
		return
	var buzz := _loop(S_DRONE, -60.0)
	create_tween().tween_property(buzz, "volume_db", -6.0, 0.8)
	var drones: Array = []
	for i in piles.size():
		var brk: Node2D = piles[i]
		var d := _drone()
		d.position = Vector2(1100.0 + 90.0 * i, -60.0 - 40.0 * i)
		drones.append(d)
		var over: Vector2 = brk.position + (brk.call("_centre") as Vector2) * brk.scale + Vector2(0, -190)
		var fly := create_tween()
		fly.tween_interval(0.25 * i)
		fly.tween_property(d, "position", over, 1.1).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	await _wait(1.1 + 0.25 * piles.size())
	# the tractor beams: each pile lifts up into its drone
	_sfx(S_TRACTOR, 0.0)
	for i in piles.size():
		var brk: Node2D = piles[i]
		var d: Node2D = drones[i]
		var beam := Polygon2D.new()
		var low: Vector2 = brk.position + (brk.call("_centre") as Vector2) * brk.scale + Vector2(0, 30)
		beam.polygon = PackedVector2Array([d.position + Vector2(-8, 8), d.position + Vector2(8, 8), low + Vector2(60, 0), low + Vector2(-60, 0)])
		beam.color = Color(0.4, 0.9, 1.0, 0.0)
		var add := CanvasItemMaterial.new()
		add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		beam.material = add
		beam.z_index = 390
		_stage.add_child(beam)
		var bw := create_tween()
		bw.tween_property(beam, "color:a", 0.35, 0.25)
		bw.tween_interval(1.2)
		bw.tween_property(beam, "color:a", 0.0, 0.25)
		bw.tween_callback(beam.queue_free)
		for pc: Dictionary in brk.get("pieces"):
			var sp: Sprite2D = pc["sp"]
			var to: Vector2 = (d.position + Vector2(0, 10) - brk.position) / brk.scale
			var up := sp.create_tween().set_parallel()
			up.tween_interval(randf_range(0.0, 0.3))
			up.chain().tween_property(sp, "position", to, 1.0).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
			up.tween_property(sp, "rotation", sp.rotation + randf_range(-3, 3), 1.0)
			up.tween_property(sp, "scale", Vector2.ONE * 0.4, 1.0)
			up.chain().tween_callback(sp.hide)
	await _wait(1.6)
	# and away, up and off to the left
	for i in drones.size():
		var d: Node2D = drones[i]
		var off := create_tween()
		off.tween_interval(0.15 * i)
		off.tween_property(d, "position", Vector2(-160.0, -120.0 - 30.0 * i), 1.2).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
		off.tween_callback(d.queue_free)
	var fade := create_tween()
	fade.tween_interval(0.6)
	fade.tween_property(buzz, "volume_db", -60.0, 0.9)
	await _wait(1.5)
	for brk in piles:
		(brk as Node2D).queue_free()


# ---- up out of the floor: the bench, Mecha Kirti on it, the towers, the cables
func _rise() -> void:
	var spot: Array = bt.ENEMY_SPOTS[SPOT]
	var s := float(spot[2]) / 2.7                         # depth at this spot
	var near_y := _c.y + 23.0                               # the pit's near edge
	_clip = ColorRect.new()
	_clip.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	_clip.position = Vector2(0, -400)
	_clip.size = Vector2(1024, near_y + 400.0)
	_clip.z_index = 3
	_stage.add_child(_clip)
	_risers = Node2D.new()
	_risers.position = Vector2(0, 400.0)                  # clip-local -> stage
	_clip.add_child(_risers)
	var drop := 330.0                                       # how far below they start
	# the towers either side
	for sx in [-1, 1]:
		var tw_sp := Sprite2D.new()
		tw_sp.texture = TOWER
		tw_sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tw_sp.centered = false
		tw_sp.scale = Vector2.ONE * 4.0 * s
		tw_sp.offset = Vector2(-9, -64)
		tw_sp.position = Vector2(_c.x + sx * 175.0 * s, _c.y + drop)
		_risers.add_child(tw_sp)
		_towers.append(tw_sp)
		# data scrolling up its screen
		var data := Node2D.new()
		tw_sp.add_child(data)
		for r in 8:
			var bar := ColorRect.new()
			bar.color = Color(0.3, 1.0, 0.5, 0.8) if r % 3 else Color(0.5, 0.9, 1.0, 0.8)
			bar.size = Vector2(randf_range(3, 10), 1)
			bar.position = Vector2(-6, -59 + r * 3)
			data.add_child(bar)
			var scroll := bar.create_tween().set_loops()
			scroll.tween_property(bar, "size:x", randf_range(2, 11), 0.12)
			scroll.tween_property(bar, "size:x", randf_range(2, 11), 0.12)
	# the bench
	_bench = Sprite2D.new()
	_bench.texture = BENCH
	_bench.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_bench.centered = false
	_bench.offset = Vector2(-22, -26)
	_bench.scale = Vector2.ONE * 4.0 * s
	_bench.position = Vector2(_c.x, _c.y + drop)
	_risers.add_child(_bench)
	# him, slumped on it, powered down
	var art: Dictionary = bt.ENEMY_ART["mecha_kirti"]
	_kirti = bt._enemy_sprite(art)
	_kirti.scale = Vector2.ONE * float(art["scale"]) * float(spot[2]) / bt.ENEMY_TO_PARTY
	_kirti.play(&"down")
	_kirti.pause()
	_kirti.frame = 0
	_kirti.modulate = Color(0.55, 0.55, 0.62)
	_kirti.position = Vector2(_c.x + 6.0, _c.y + drop - 30.0 * s)
	_risers.add_child(_kirti)
	# the cables: from him to the bench, the floor and the towers
	for i in CABLES:
		var l := Line2D.new()
		l.width = randf_range(3.0, 5.0)
		l.default_color = Color(0.06, 0.06, 0.08) if i % 4 else Color(0.5, 0.12, 0.1)
		l.joint_mode = Line2D.LINE_JOINT_ROUND
		_risers.add_child(l)
		var on_him := Vector2(randf_range(-40, 40), randf_range(-210, -70)) * s
		var to: Vector2
		match i % 4:
			0, 1:
				to = Vector2(randf_range(-80, 80), randf_range(-60, -10)) * s       # the bench
			2:
				to = Vector2(randf_range(-240, 240), randf_range(-6, 12)) * s       # the floor
			_:
				var sx: float = -1.0 if i % 8 < 4 else 1.0
				to = Vector2(sx * 175.0, randf_range(-220, -40)) * s              # a tower
		_cables.append({"line": l, "a": on_him, "b": to, "sag": randf_range(20, 70) * s, "on": true})
	_draw_cables()
	_sfx(S_LIFT, 2.0)
	var data_loop := _loop(S_DATA, -14.0)
	_shake(2.2, 5.0)
	var rise := create_tween()
	rise.tween_method(func(v: float) -> void:
		var y := _c.y + drop * (1.0 - v)
		_bench.position.y = y
		_kirti.position.y = y - 30.0 * s
		for t: Sprite2D in _towers:
			t.position.y = y
		_draw_cables(), 0.0, 1.0, 2.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	await rise.finished
	_sfx(S_SLAM, -2.0, 0.8)
	_sfx(S_HISS, -4.0)
	await _wait(0.8)


func _draw_cables() -> void:
	var base := _kirti.position
	for c: Dictionary in _cables:
		var l: Line2D = c["line"]
		var a: Vector2 = base + c["a"]
		var b: Vector2 = Vector2(_c.x, _bench.position.y) + c["b"]
		if not c["on"]:
			continue
		var pts := PackedVector2Array()
		for k in 11:
			var t := k / 10.0
			var p := a.lerp(b, t)
			p.y += sin(t * PI) * c["sag"]
			pts.append(p)
		l.points = pts


func _unplug() -> void:
	var order: Array = _cables.duplicate()
	order.shuffle()
	var gap := 0.2
	for i in order.size():
		var c: Dictionary = order[i]
		c["on"] = false
		var l: Line2D = c["line"]
		var start := l.points
		var anchor: Vector2 = start[start.size() - 1]
		var plug: Vector2 = start[0]
		_sfx(S_UNPLUG, -4.0, randf_range(0.85, 1.2))
		_spark(plug)
		var whip := create_tween()
		whip.tween_method(func(v: float) -> void:
			var pts := PackedVector2Array()
			var head := plug.lerp(anchor, v) + Vector2(sin(v * 12.0) * 18.0 * (1.0 - v), -30.0 * sin(v * PI))
			for k in 11:
				var t := k / 10.0
				pts.append(head.lerp(anchor, t) + Vector2(0, sin(t * PI) * 10.0 * (1.0 - v)))
			l.points = pts, 0.0, 1.0, 0.45).set_ease(Tween.EASE_OUT)
		whip.tween_callback(l.queue_free)
		# a twitch with each one
		_kirti.modulate = Color(0.75, 0.75, 0.85) if i % 2 else Color(0.6, 0.6, 0.7)
		await _wait(gap)
		gap = maxf(0.07, gap * 0.88)
	await _wait(0.6)


func _spark(at: Vector2) -> void:
	for k in 10:
		var p := ColorRect.new()
		p.size = Vector2(4, 4)
		p.color = Color(1.0, 0.85, 0.4).lerp(Color.WHITE, randf() * 0.5)
		p.position = at
		_risers.add_child(p)
		var v := Vector2(randf_range(-1, 1), randf_range(-1.2, 0.2)).normalized() * randf_range(30, 90)
		var tw := p.create_tween().set_parallel()
		tw.tween_property(p, "position", at + v + Vector2(0, 40), 0.45).set_ease(Tween.EASE_IN)
		tw.tween_property(p, "modulate:a", 0.0, 0.45)
		tw.chain().tween_callback(p.queue_free)


func _wake() -> void:
	# power up: the hum, his colour back, a red flash, and he's up off the bench
	_sfx(S_POWER, 0.0)
	await _wait(1.2)
	_sfx(S_BOOT, 0.0, 0.8)
	var tw := create_tween()
	tw.tween_property(_kirti, "modulate", Color(1.8, 0.6, 0.5), 0.12)
	tw.tween_property(_kirti, "modulate", Color.WHITE, 0.4)
	_kirti.play(&"idle")
	var spot: Array = bt.ENEMY_SPOTS[SPOT]
	var up := create_tween()
	up.tween_property(_kirti, "position:y", _kirti.position.y - 40.0, 0.18).set_ease(Tween.EASE_OUT)
	up.tween_property(_kirti, "position", Vector2(spot[0], spot[1] + 60.0), 0.3).set_ease(Tween.EASE_IN)
	await up.finished
	# he's in front of the pit now: out of the clip so he isn't cut off as the rest goes down
	var pos := _kirti.global_position
	_risers.remove_child(_kirti)
	_stage.add_child(_kirti)
	_kirti.global_position = pos
	_kirti.z_index = int(spot[1]) - 300
	var land := create_tween()
	land.tween_property(_kirti, "position:y", float(spot[1]), 0.12)
	await land.finished
	_sfx(S_SLAM, 0.0, 0.7)
	_shake(0.5, 10.0)
	await _wait(0.6)


func _close() -> void:
	# the bench and the towers sink, and the floor shuts over them
	_sfx(S_LIFT, 0.0, 0.8)
	var down := create_tween().set_parallel()
	down.tween_property(_bench, "position:y", _bench.position.y + 340.0, 1.4).set_ease(Tween.EASE_IN)
	for t: Sprite2D in _towers:
		down.tween_property(t, "position:y", t.position.y + 340.0, 1.4).set_ease(Tween.EASE_IN)
	await down.finished
	_sfx(S_GRIND, 0.0, 1.2)
	var tw := create_tween()
	tw.tween_method(func(v: float) -> void:
		_pit.polygon = _pit_poly(v)
		_glow.color.a = 0.11 * v, 1.0, 0.0, 1.0).set_ease(Tween.EASE_IN)
	await tw.finished
	_sfx(S_SLAM, -2.0, 0.9)
	_shake(0.3, 6.0)
	for n in [_pit, _glow, _clip]:
		(n as Node).queue_free()
