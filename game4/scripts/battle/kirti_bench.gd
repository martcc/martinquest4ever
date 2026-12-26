extends Node2D
## The lab fight's second wave (Martin, 2026-12-26). The three robot people are down in pieces:
## the floor splits open at their feet; drones fly in, lift the pieces up in tractor beams and carry
## them off; the floor opens all the way and up out of it comes a normal park bench with MECHA KIRTI
## slumped on it, wired into the bench, the deck and the towers by a rig of heavy cables, two data towers rising either side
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
	await _announce("ROOM: SUSPENDING PARK BENCH STASIS.")
	await _unplug()
	await _wake()
	await _announce("ROOM: MECHA KIRTI DEPLOYED.")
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
	# the hover bob goes on its body, not on the drone itself: a relative tween on the drone's own
	# position kept snapping it back to where it spawned, off the top of the screen (the drones
	# "disappearing", Martin)
	var hover := Node2D.new()
	for ch in d.get_children():
		d.remove_child(ch)
		hover.add_child(ch)
	d.add_child(hover)
	var bob := hover.create_tween().set_loops()
	bob.tween_property(hover, "position:y", 4.0, 0.4).set_trans(Tween.TRANS_SINE)
	bob.tween_property(hover, "position:y", -4.0, 0.4).set_trans(Tween.TRANS_SINE)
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
		over.y = _on_screen_y(over.y, 90.0)   # low enough to be seen (Martin: they flew in off the top)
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
			up.chain().tween_callback(_carry.bind(sp, d))
	await _wait(1.6)
	# and away: across and off the left edge at their own height, the scrap hanging under them
	# (Martin: they used to shoot up off the top and look like they vanished halfway)
	for i in drones.size():
		var d: Node2D = drones[i]
		var off := create_tween()
		off.tween_interval(0.2 * i)
		off.tween_property(d, "position", Vector2(-260.0, d.position.y), 2.2).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
		off.tween_callback(d.queue_free)
	var fade := create_tween()
	fade.tween_interval(1.4)
	fade.tween_property(buzz, "volume_db", -60.0, 1.0)
	await _wait(2.4 + 0.2 * drones.size())
	for brk in piles:
		(brk as Node2D).queue_free()


## A stage y kept at least `margin` px below the top of the screen (the stage sits under the battle's
## own camera offset, so stage y 0 isn't the screen's top).
func _on_screen_y(y: float, margin: float) -> float:
	var top := _stage.get_global_transform_with_canvas().affine_inverse() * Vector2(0, margin)
	return maxf(y, top.y)


## A piece that's reached its drone hangs under it from here on, carried away with it.
func _carry(sp: Node2D, d: Node2D) -> void:
	if not is_instance_valid(sp) or not is_instance_valid(d):
		return
	var g := sp.global_transform
	sp.get_parent().remove_child(sp)
	d.add_child(sp)
	sp.global_transform = g
	sp.z_index = -1
	var sway := sp.create_tween().set_loops()
	sway.tween_property(sp, "rotation", sp.rotation + 0.25, 0.5).set_trans(Tween.TRANS_SINE)
	sway.tween_property(sp, "rotation", sp.rotation - 0.25, 0.5).set_trans(Tween.TRANS_SINE)


## After the fight, before the victory (Martin): a drone comes in, locks a tractor beam on Mecha Kirti
## where he lies, lifts him up under it and flies off with him.
func outro(battle: Node) -> void:
	bt = battle
	_stage = bt._stage
	bt.add_child(self)
	var k: Node2D = null
	for e: Dictionary in bt.enemies:
		if String(e["id"]) == "mecha_kirti" and is_instance_valid(e.get("node")):
			k = e["node"]
			for n in ["bar", "shadow"]:
				if e.has(n) and is_instance_valid(e[n]):
					var f := create_tween()
					f.tween_property(e[n], "modulate:a", 0.0, 0.3)
	if k == null:
		queue_free()
		return
	await _wait(0.6)
	var buzz := _loop(S_DRONE, -60.0)
	create_tween().tween_property(buzz, "volume_db", -4.0, 0.8)
	var d := _drone()
	d.scale = Vector2.ONE * 1.5
	var top: float = _on_screen_y(k.position.y - 84.0 * absf(k.scale.y) - 120.0, 80.0)
	d.position = Vector2(1180.0, top - 60.0)
	var fly := create_tween()
	fly.tween_property(d, "position", Vector2(k.position.x, top), 1.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	await fly.finished
	# the beam
	_sfx(S_TRACTOR, 0.0)
	var beam := Polygon2D.new()
	beam.polygon = PackedVector2Array([d.position + Vector2(-12, 10), d.position + Vector2(12, 10),
		k.position + Vector2(110, 10), k.position + Vector2(-110, 10)])
	beam.color = Color(0.4, 0.9, 1.0, 0.0)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	beam.material = add
	beam.z_index = 390
	_stage.add_child(beam)
	var bw := create_tween()
	bw.tween_property(beam, "color:a", 0.38, 0.3)
	await _wait(0.5)
	# up he goes, limp, turning a little, to hang under the drone
	var under := d.position + Vector2(0, 30.0 + 84.0 * absf(k.scale.y))
	var up := create_tween().set_parallel()
	up.tween_property(k, "position", under, 1.4).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	up.tween_property(k, "rotation", 0.18, 1.4)
	up.tween_method(func(v: float) -> void:
		beam.polygon = PackedVector2Array([d.position + Vector2(-12, 10), d.position + Vector2(12, 10),
			k.position + Vector2(110.0 * (1.0 - v * 0.5), 10), k.position + Vector2(-110.0 * (1.0 - v * 0.5), 10)]), 0.0, 1.0, 1.4)
	await up.finished
	var bo := create_tween()
	bo.tween_property(beam, "color:a", 0.0, 0.25)
	bo.tween_callback(beam.queue_free)
	# and off: him hanging under it, out the left side
	var g := k.global_transform
	k.get_parent().remove_child(k)
	d.add_child(k)
	k.global_transform = g
	k.z_index = -1
	var off := create_tween()
	off.tween_property(d, "position", Vector2(-420.0, d.position.y), 2.6).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_SINE)
	var fade := create_tween()
	fade.tween_interval(1.4)
	fade.tween_property(buzz, "volume_db", -60.0, 1.0)
	await off.finished
	d.queue_free()
	for l in _loops:
		(l as AudioStreamPlayer).finished.disconnect((l as AudioStreamPlayer).play)
		(l as AudioStreamPlayer).stop()
	await _wait(0.4)
	queue_free()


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
	_make_cables(s)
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


## The rig (Martin: the first cables were "kinda ass"): a dozen heavy cables in three runs. Fat black
## power trunks across the deck to floor ports, sleeved data lines (cyan, orange) into the towers' faces
## with light pulsing down them, and thin leads into the bench. Each one is a moulded plug in a port on
## his back, an outlined rubber body with a highlight along its top, a real droop (resting on the deck
## where it's long enough), and a socket with a status light where it goes in.
const RIG := [
	# [run, along his back 0..1, sleeve colour, width, target]
	["floor", 0.30, Color(0.10, 0.10, 0.12), 9.0, Vector2(-250, 6)],
	["floor", 0.42, Color(0.10, 0.10, 0.12), 10.0, Vector2(-205, 10)],
	["floor", 0.66, Color(0.10, 0.10, 0.12), 9.0, Vector2(235, 8)],
	["tower", 0.18, Color(0.15, 0.78, 0.86), 6.0, Vector2(-1, -205)],
	["tower", 0.26, Color(0.95, 0.52, 0.12), 6.0, Vector2(-1, -150)],
	["tower", 0.36, Color(0.15, 0.78, 0.86), 6.0, Vector2(-1, -95)],
	["tower", 0.58, Color(0.15, 0.78, 0.86), 6.0, Vector2(1, -200)],
	["tower", 0.72, Color(0.95, 0.52, 0.12), 6.0, Vector2(1, -140)],
	["tower", 0.84, Color(0.15, 0.78, 0.86), 6.0, Vector2(1, -85)],
	["bench", 0.48, Color(0.62, 0.12, 0.10), 4.5, Vector2(-62, -46)],
	["bench", 0.54, Color(0.16, 0.16, 0.18), 4.5, Vector2(4, -50)],
	["bench", 0.92, Color(0.62, 0.12, 0.10), 4.5, Vector2(66, -44)],
]
const PTS := 26
var _cable_root: Node2D
var _back: Array = []                 # his back's outline, left to right, in his sprite's pixels


## Where on his back a port at `f` (0 left .. 1 right) sits, in _risers space.
func _port(f: float) -> Vector2:
	if _back.is_empty():
		return _kirti.position + Vector2(lerpf(-40, 40, f), -120) * _kirti.scale.y / 3.0
	var p: Vector2 = _back[clampi(int(f * (_back.size() - 1)), 0, _back.size() - 1)]
	var tex: Texture2D = _kirti.sprite_frames.get_frame_texture(_kirti.animation, _kirti.frame)
	var size := Vector2(tex.get_width(), tex.get_height())
	var x := p.x if not _kirti.flip_h else size.x - 1.0 - p.x
	var top_left := _kirti.offset - (size / 2.0 if _kirti.centered else Vector2.ZERO)
	return _kirti.position + (top_left + Vector2(x, p.y + 3.0)) * _kirti.scale


func _read_back() -> void:
	# the top edge of his slumped body, column by column: where the ports go
	var tex: Texture2D = _kirti.sprite_frames.get_frame_texture(_kirti.animation, _kirti.frame)
	var img: Image = null
	if tex is AtlasTexture:
		# just this frame's cell of the strip
		var at := tex as AtlasTexture
		img = at.atlas.get_image().get_region(Rect2i(at.region))
	else:
		img = tex.get_image()
	if img == null:
		return
	if img.is_compressed():
		img.decompress()
	var cols: Array = []
	for x in img.get_width():
		for y in img.get_height():
			if img.get_pixel(x, y).a > 0.6:
				cols.append(Vector2(x, y))
				break
	_back = cols


func _make_cables(s: float) -> void:
	_cable_root = Node2D.new()
	_risers.add_child(_cable_root)
	_read_back()
	for r: Array in RIG:
		var col: Color = r[2]
		var w: float = float(r[3]) * s
		var c := {"run": r[0], "f": r[1], "col": col, "w": w, "to": (r[4] as Vector2) * s, "on": true, "s": s,
			"data": r[0] == "tower", "t0": randf()}
		var outline := Line2D.new()
		outline.width = w + 3.0 * s
		outline.default_color = Color(0.02, 0.02, 0.03)
		var body := Line2D.new()
		body.width = w
		body.default_color = col
		var hi := Line2D.new()
		hi.width = maxf(1.5, w * 0.28)
		hi.default_color = col.lightened(0.45) if col.v > 0.3 else Color(0.32, 0.33, 0.38)
		for l: Line2D in [outline, body, hi]:
			l.joint_mode = Line2D.LINE_JOINT_ROUND
			l.begin_cap_mode = Line2D.LINE_CAP_ROUND
			l.end_cap_mode = Line2D.LINE_CAP_ROUND
			_cable_root.add_child(l)
		c["lines"] = [outline, body, hi]
		# the moulded plug in his back, and the socket it runs to
		var plug := Polygon2D.new()
		plug.polygon = PackedVector2Array([Vector2(-1, -0.65), Vector2(1.1, -0.5), Vector2(1.1, 0.5), Vector2(-1, 0.65)])
		plug.color = Color(0.46, 0.48, 0.52)
		plug.scale = Vector2.ONE * (w * 0.95 + 3.0 * s)
		var band := Polygon2D.new()
		band.polygon = PackedVector2Array([Vector2(0.35, -0.55), Vector2(0.65, -0.55), Vector2(0.65, 0.55), Vector2(0.35, 0.55)])
		band.color = col if col.v > 0.3 else Color(0.85, 0.7, 0.2)
		plug.add_child(band)
		var cap := Polygon2D.new()
		cap.polygon = PackedVector2Array([Vector2(-1, -0.65), Vector2(-0.7, -0.65), Vector2(-0.7, 0.65), Vector2(-1, 0.65)])
		cap.color = Color(0.2, 0.21, 0.24)
		plug.add_child(cap)
		_cable_root.add_child(plug)
		c["plug"] = plug
		var sock := Node2D.new()
		var plate := ColorRect.new()
		plate.size = Vector2(4.2, 4.2) * (w * 0.5 + 2.0 * s)
		plate.position = -plate.size / 2.0
		plate.color = Color(0.13, 0.14, 0.17)
		sock.add_child(plate)
		var rim := ColorRect.new()
		rim.size = plate.size * 0.6
		rim.position = -rim.size / 2.0
		rim.color = Color(0.36, 0.38, 0.43)
		sock.add_child(rim)
		var led := ColorRect.new()
		led.size = Vector2(3, 3) * s
		led.position = Vector2(plate.size.x / 2.0 - led.size.x - 1.0 * s, -plate.size.y / 2.0 + 1.0 * s)
		led.color = Color(0.3, 1.0, 0.45)
		sock.add_child(led)
		c["led"] = led
		_cable_root.add_child(sock)
		_cable_root.move_child(sock, 0)
		c["sock"] = sock
		# light running down the data lines, from the towers into him
		var pulses: Array = []
		if c["data"]:
			var add := CanvasItemMaterial.new()
			add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
			for k in 2:
				var d := Polygon2D.new()
				var pts := PackedVector2Array()
				for a in 8:
					pts.append(Vector2.from_angle(TAU * a / 8.0) * w * 0.9)
				d.polygon = pts
				d.color = col.lightened(0.5)
				d.material = add
				_cable_root.add_child(d)
				pulses.append(d)
		c["pulses"] = pulses
		_cables.append(c)


## Where cable c ends: a port on a tower's face, a socket on the bench, a port in the deck.
func _end_of(c: Dictionary) -> Vector2:
	var to: Vector2 = c["to"]
	var floor_y: float = _bench.position.y
	match String(c["run"]):
		"tower":
			var t: Sprite2D = _towers[0] if to.x < 0 else _towers[1]
			return Vector2(t.position.x - signf(to.x) * 9.0 * t.scale.x, t.position.y + to.y)
		"bench":
			return Vector2(_c.x, floor_y) + to
		_:
			return Vector2(_c.x, floor_y) + to


func _path(a: Vector2, b: Vector2, c: Dictionary) -> PackedVector2Array:
	var s: float = c["s"]
	var floor_y: float = _bench.position.y + 8.0 * s
	var run := String(c["run"])
	var dx := b.x - a.x
	var p1 := a + Vector2(dx * 0.18, -26.0 * s)                  # out of his back, up and over
	var p2 := b
	match run:
		"tower":
			p2 = b + Vector2(-signf(dx) * 60.0 * s, 0)              # straight into the tower's face
		"bench":
			p2 = b + Vector2(0, -40.0 * s)
		_:
			p2 = b + Vector2(-signf(dx) * 70.0 * s, 0)              # along the deck into the port
	var sag := (a.distance_to(b)) * (0.42 if run == "floor" else 0.3)
	var pts := PackedVector2Array()
	for k in PTS:
		var t := k / float(PTS - 1)
		var u := 1.0 - t
		var p := u * u * u * a + 3.0 * u * u * t * p1 + 3.0 * u * t * t * p2 + t * t * t * b
		p.y += sin(t * PI) * sag * (0.55 if run == "tower" else 1.0)
		p.y = minf(p.y, floor_y)                                   # it lies on the deck where it's long enough
		pts.append(p.round())
	return pts


func _set_cable(c: Dictionary, pts: PackedVector2Array) -> void:
	var lines: Array = c["lines"]
	(lines[0] as Line2D).points = pts
	(lines[1] as Line2D).points = pts
	var up := PackedVector2Array()
	var lift := Vector2(0, -float(c["w"]) * 0.24)
	for p in pts:
		up.append(p + lift)
	(lines[2] as Line2D).points = up
	var plug: Polygon2D = c["plug"]
	plug.position = pts[0]
	plug.rotation = (pts[0] - pts[2]).angle()
	c["pts"] = pts


func _draw_cables() -> void:
	for c: Dictionary in _cables:
		var b := _end_of(c)
		(c["sock"] as Node2D).position = b
		if not c["on"]:
			continue
		_set_cable(c, _path(_port(float(c["f"])), b, c))


func _process(_delta: float) -> void:
	# the light running down the data lines while they're plugged in
	var now := Time.get_ticks_msec() / 1000.0
	for c: Dictionary in _cables:
		var pts: PackedVector2Array = c.get("pts", PackedVector2Array())
		for k in c["pulses"].size():
			var d: Polygon2D = c["pulses"][k]
			if not is_instance_valid(d):
				continue
			if not c["on"] or pts.is_empty():
				d.visible = false
				continue
			var t := fposmod(now * 0.7 + float(c["t0"]) + k * 0.5, 1.0)
			var at := (1.0 - t) * (pts.size() - 1)                  # from the tower end into him
			var i := int(at)
			d.position = pts[i].lerp(pts[mini(i + 1, pts.size() - 1)], at - i)
			d.modulate.a = sin(t * PI)


func _unplug() -> void:
	var order: Array = _cables.duplicate()
	order.shuffle()
	var gap := 0.28
	for i in order.size():
		var c: Dictionary = order[i]
		c["on"] = false
		var start: PackedVector2Array = c["pts"]
		var anchor: Vector2 = start[start.size() - 1]
		var plug: Vector2 = start[0]
		var s: float = c["s"]
		var floor_y: float = _bench.position.y + 8.0 * s
		var length := 0.0
		for k in start.size() - 1:
			length += start[k].distance_to(start[k + 1])
		_sfx(S_UNPLUG, -4.0, randf_range(0.85, 1.2))
		_spark(plug)
		(c["led"] as ColorRect).color = Color(1.0, 0.25, 0.2)
		# it whips out of his back and swings down, then lies limp from its socket
		var rest := anchor + Vector2(-signf(anchor.x - _c.x) * minf(length * 0.45, 120.0 * s), 0)
		rest.y = floor_y
		var whip := create_tween()
		whip.tween_method(func(v: float) -> void:
			var head := plug.lerp(rest, v) + Vector2(sin(v * 9.0) * 26.0 * s * (1.0 - v), -50.0 * s * sin(v * PI))
			var pts := PackedVector2Array()
			for k in PTS:
				var t := k / float(PTS - 1)
				var p := head.lerp(anchor, t)
				p.y += sin(t * PI) * length * 0.25 * (1.0 - v * 0.6)
				p.y = minf(p.y, floor_y)
				pts.append(p.round())
			_set_cable(c, pts), 0.0, 1.0, 0.55).set_ease(Tween.EASE_OUT)
		_kirti.modulate = Color(0.75, 0.75, 0.85) if i % 2 else Color(0.6, 0.6, 0.7)
		await _wait(gap)
		gap = maxf(0.1, gap * 0.86)
	await _wait(0.7)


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


## The room's PA (Martin): no portrait, just a framed strip across the top of the screen. A klaxon chirp,
## ROOM: in red, the words typed out with blips, a short hold, then it fades.
const S_BLIP := preload("res://assets/sfx/blip.wav")
const NUI := preload("res://scripts/ui/night_ui.gd")


class Announce extends Control:
	var shown := ""
	var full := ""
	func _draw() -> void:
		var T: Dictionary = NUI.PAL
		var r := Rect2(Vector2.ZERO, size)
		NUI.panel(self, T, r)
		NUI.ring(self, r.grow(-10.0), Color(0.85, 0.2, 0.18, 0.55))
		var fs := 30
		var f := NUI.font(String(T["head_font"]))
		var w := f.get_string_size(full, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var x := (size.x - w) / 2.0
		var y := (size.y - f.get_height(fs)) / 2.0
		var tag := "ROOM:"
		var head := shown.substr(0, mini(shown.length(), tag.length()))
		var dx := NUI.text(self, T, x, y, head, fs, Color("ff5a4a"), HORIZONTAL_ALIGNMENT_LEFT, -1.0, "head_font")
		if shown.length() > tag.length():
			NUI.text(self, T, x + dx, y, shown.substr(tag.length()), fs, Color("ffe08a"), HORIZONTAL_ALIGNMENT_LEFT, -1.0, "head_font")


func _announce(line: String) -> void:
	var a := Announce.new()
	a.full = line
	a.size = Vector2(700, 58)
	a.position = Vector2((1024 - a.size.x) / 2.0, 56)
	a.z_index = 1000
	a.modulate.a = 0.0
	bt.add_child(a)   # the battle screen is a CanvasLayer: screen space, over the stage
	_sfx(S_KLAXON, -14.0, 1.4)
	var tw := create_tween()
	tw.tween_property(a, "modulate:a", 1.0, 0.15)
	await tw.finished
	for i in line.length():
		a.shown = line.substr(0, i + 1)
		a.queue_redraw()
		if line[i] != " " and i % 2 == 0:
			_sfx(S_BLIP, -16.0, randf_range(0.9, 1.1))
		await _wait(0.035)
	await _wait(1.6)
	var out := create_tween()
	out.tween_property(a, "modulate:a", 0.0, 0.3)
	await out.finished
	a.queue_free()


func _close() -> void:
	# the bench and the towers sink, and the floor shuts over them
	_sfx(S_LIFT, 0.0, 0.8)
	var down := create_tween().set_parallel()
	down.tween_property(_bench, "position:y", _bench.position.y + 340.0, 1.4).set_ease(Tween.EASE_IN)
	for t: Sprite2D in _towers:
		down.tween_property(t, "position:y", t.position.y + 340.0, 1.4).set_ease(Tween.EASE_IN)
	if _cable_root != null:
		down.tween_property(_cable_root, "position:y", _cable_root.position.y + 340.0, 1.4).set_ease(Tween.EASE_IN)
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
