extends RefCounted
## Kirtinator in a fight (Martin, 2026-12-26): once he's online (RPG.kirti_on()), he stands behind Joseph and
## the two of them are ONE fighter: one card on the HUD (battle_hud.gd), one bar, POWER (RPG.kirti_power()).
## Joseph commands him through his MAGIC menu; every move of theirs is paid in POWER (battle.gd, c["pw"]).
## Power Cells used on the party put RPG.KIRTI_CELL back. Moves: rpg_stats.json "kirtinator"
## (act["kirti"]: "punch" / "laser", act["charge"]: the POWER cost).
## Art: tools/build_kirtinator.py (assets/enemies/kirtinator_*.png).

const S_SERVO := preload("res://assets/sfx/lab_servo.wav")
const S_BOOT := preload("res://assets/sfx/lab_boot.wav")
const S_SLAM := preload("res://assets/sfx/lab_slam.wav")
const S_LASER := preload("res://assets/sfx/bot_laser.wav")
const S_POWER := preload("res://assets/sfx/lab_powerup.wav")
const S_SCAN := preload("res://assets/sfx/lab_scan.wav")
const ART_SCALE := 3.0      # x the party spot's scale: a head taller than the cast


static func _sfx(bt: Node, stream: AudioStream, db := 0.0, pitch := 1.0) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.volume_db = db
	p.pitch_scale = pitch
	bt.add_child(p)
	p.play()
	p.finished.connect(p.queue_free)


## Behind Joseph, a row back and to his right, clear of Ben (called once the party is placed).
static func spawn(bt: Node) -> AnimatedSprite2D:
	if not RPG.kirti_on():
		return null
	var jo: Variant = bt._member("joseph")
	if jo == null:
		return null
	var art: Dictionary = bt.ENEMY_ART["kirtinator"]
	var k: AnimatedSprite2D = bt._enemy_sprite(art)
	k.flip_h = false            # he's on the party's side: facing the enemies
	# a row further back than Joseph and to his right, so he stands clear of Ben (and behind him)
	var y: float = float(jo["y"]) - 52.0
	var s: float = float(jo["s"]) * (y - bt.DEPTH_Y0) / (float(jo["y"]) - bt.DEPTH_Y0)
	k.position = Vector2(float(jo["x"]) + 50.0, y)
	k.scale = Vector2.ONE * ART_SCALE * s
	k.z_index = int(y) - 301
	k.play(&"idle")
	bt._stage.add_child(k)
	k.set_meta("home", k.position)
	k.set_meta("s", k.scale)
	return k


static func attack(bt: Node, c: Dictionary, act: Dictionary, target: Dictionary) -> void:
	var k: AnimatedSprite2D = bt.get("kirti_node")
	if k == null or not is_instance_valid(k):
		k = spawn(bt)
		bt.set("kirti_node", k)
	if k == null:
		return
	bt._say("%s: %s!" % ["KIRTINATOR", String(act["name"])])
	var dmg: int = bt._attack_numbers(c, act, target)["dmg"]
	match String(act.get("kirti", "punch")):
		"laser":
			await _laser(bt, k, target, dmg, c)
		_:
			await _punch(bt, k, target, dmg, c)
	k.play(&"idle")
	bt._refresh()
	await bt._wait(0.3)


static func _move(bt: Node, k: AnimatedSprite2D, to: Vector2, time: float) -> void:
	var s0: Vector2 = k.get_meta("s")
	var home: Vector2 = k.get_meta("home")
	var tw: Tween = bt.create_tween().set_parallel()
	tw.tween_property(k, "position", to, time).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(k, "scale", s0 * (to.y - bt.DEPTH_Y0) / (home.y - bt.DEPTH_Y0), time)
	await tw.finished


static func _punch(bt: Node, k: AnimatedSprite2D, t: Dictionary, dmg: int, c: Dictionary) -> void:
	var home: Vector2 = k.get_meta("home")
	var z := k.z_index
	# a dash: a streak of after-images behind him
	_sfx(bt, S_SERVO, -2.0, 1.4)
	k.z_index = int(t["y"]) - 299
	var to := Vector2(float(t["x"]) - 150.0, float(t["y"]))
	for i in 3:
		var ghost := k.duplicate() as AnimatedSprite2D
		ghost.modulate = Color(1.0, 0.3, 0.25, 0.45 - i * 0.12)
		bt._stage.add_child(ghost)
		ghost.position = k.position.lerp(to, 0.25 * (i + 1))
		var gf: Tween = ghost.create_tween()
		gf.tween_property(ghost, "modulate:a", 0.0, 0.35)
		gf.tween_callback(ghost.queue_free)
	await _move(bt, k, to, 0.22)
	k.play(&"punch")
	await bt._wait(0.1)
	k.pause()
	k.frame = 1
	_sfx(bt, S_SLAM, 0.0, 1.2)
	var node: Node2D = t["node"]
	_flash(bt, node.position + Vector2(0, -80.0 * node.scale.y / 2.7), Color(1.0, 0.55, 0.25))
	bt._shake_screen(0.25)
	await bt._hurt(t, dmg, c)
	await bt._wait(0.15)
	k.frame = 2
	k.play(&"idle")
	await _move(bt, k, home, 0.3)
	k.z_index = z


static func _laser(bt: Node, k: AnimatedSprite2D, t: Dictionary, dmg: int, c: Dictionary) -> void:
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	# 1. charge: fists up, then the pose, the visor glowing hotter; red sparks drawn into the visor
	k.play(&"laser_charge")
	_sfx(bt, S_SCAN, -6.0, 1.6)
	# the visor: 69, 27 in the 128 x 100 frame (feet on row 97, the node's spot), facing right
	var eye := k.position + Vector2(69.0 - 64.0, 27.0 - 97.0) * k.scale
	for i in 10:
		var p := ColorRect.new()
		p.size = Vector2(6, 6)
		p.color = Color(1.0, 0.25 + randf() * 0.3, 0.2)
		p.material = add
		p.z_index = 810
		var from := eye + Vector2.from_angle(randf() * TAU) * randf_range(60, 110)
		p.position = from
		bt._stage.add_child(p)
		var pt: Tween = p.create_tween()
		pt.tween_interval(i * 0.03)
		pt.tween_property(p, "position", eye - Vector2(3, 3), 0.25).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		pt.tween_callback(p.queue_free)
	await bt._wait(0.5)
	# 2. fire: the beam shoots out from the visor to the target, thick, flickering, sparks at the hit
	k.play(&"laser_fire")
	var node: Node2D = t["node"]
	var hit := node.position + Vector2(0, -90.0 * node.scale.y / 2.7)
	var layers := []
	for spec in [[34.0, Color(1.0, 0.1, 0.05, 0.35)], [20.0, Color(1.0, 0.2, 0.12, 0.85)], [7.0, Color(1.0, 0.92, 0.85, 1.0)]]:
		var l := Line2D.new()
		l.points = PackedVector2Array([eye, eye])
		l.width = spec[0]
		l.default_color = spec[1]
		l.material = add
		l.z_index = 799 + layers.size()
		l.begin_cap_mode = Line2D.LINE_CAP_ROUND
		l.end_cap_mode = Line2D.LINE_CAP_ROUND
		bt._stage.add_child(l)
		layers.append(l)
	_sfx(bt, S_LASER, 0.0, 0.8)
	var reach: Tween = bt.create_tween().set_parallel()
	for l: Line2D in layers:
		reach.tween_method(func(v: Vector2) -> void: l.set_point_position(1, v), eye, hit, 0.12)
	await reach.finished
	_flash(bt, hit, Color(1.0, 0.3, 0.2))
	bt._shake_screen(0.45)
	var widths := [34.0, 20.0, 7.0]
	var pulse: Tween = bt.create_tween().set_loops(6)
	for i in layers.size():
		var l: Line2D = layers[i]
		pulse.parallel().tween_property(l, "width", widths[i] * 1.35, 0.05)
	for i in layers.size():
		var l: Line2D = layers[i]
		pulse.parallel().tween_property(l, "width", widths[i] * 0.8, 0.05)
	var sparks := func() -> void: _flash(bt, hit, Color(1.0, 0.55, 0.3))
	var st: Tween = bt.create_tween().set_loops(3)
	st.tween_interval(0.12)
	st.tween_callback(sparks)
	await bt._hurt(t, dmg, c)
	await bt._wait(0.15)
	# 3. cool-down: the beam thins out from the visor end, the visor goes dark and smokes
	pulse.kill()
	k.play(&"laser_cool")
	var off: Tween = bt.create_tween().set_parallel()
	for l: Line2D in layers:
		off.tween_property(l, "width", 0.0, 0.22)
		off.tween_method(func(v: Vector2) -> void: l.set_point_position(0, v), eye, hit, 0.22)
	await off.finished
	for l: Line2D in layers:
		l.queue_free()
	await bt._wait(0.35)


static func _flash(bt: Node, at: Vector2, col: Color) -> void:
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	for i in 14:
		var p := ColorRect.new()
		p.size = Vector2(8, 8)
		p.color = col.lerp(Color.WHITE, randf() * 0.5)
		p.material = add
		p.position = at
		p.z_index = 810
		bt._stage.add_child(p)
		var v := Vector2.from_angle(randf() * TAU) * randf_range(40, 130)
		var tw: Tween = p.create_tween().set_parallel()
		tw.tween_property(p, "position", at + v, 0.35).set_ease(Tween.EASE_OUT)
		tw.tween_property(p, "modulate:a", 0.0, 0.35)
		tw.chain().tween_callback(p.queue_free)


## A Power Cell used on the party: into Joseph + Kirtinator's POWER.
static func recharge(bt: Node, c: Dictionary) -> void:
	var got := RPG.kirti_charge()
	var jo: Variant = bt._member("joseph")
	if jo != null:
		jo["pow_now"] = RPG.kirti_power()
	_sfx(bt, S_BOOT, -2.0, 1.2)
	var k: AnimatedSprite2D = bt.get("kirti_node")
	if k != null and is_instance_valid(k):
		var tw: Tween = bt.create_tween()
		tw.tween_property(k, "modulate", Color(1.6, 1.5, 0.6), 0.15)
		tw.tween_property(k, "modulate", Color.WHITE, 0.4)
	if got > 0:
		bt._say("%s plugs a power cell into KIRTINATOR. +%d POWER" % [c["name"], got])
		if jo != null:
			bt._float_number(jo, "+%d POWER" % got, Color(1.0, 0.85, 0.3))
	else:
		RPG.add_item("Power Cell", 1)   # nothing to fill: it goes back in the bag
		bt._say("JOSEPH and KIRTINATOR are already at full POWER.")
	bt._refresh()
	await bt._wait(0.9)
