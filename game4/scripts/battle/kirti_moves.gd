extends RefCounted
## Kirtinator in a fight (Martin, 2026-12-26): once he's online (RPG.kirti_on()), he stands behind Joseph,
## and Joseph commands him through his MAGIC menu. Each move costs Joseph's MANA and Kirtinator's ENERGY
## (RPG.kirti_energy(); the HUD's KIRTINATOR card, battle_hud.gd). When the ENERGY can't pay, a POWER block
## (the yellow battery, RPG.kirti_power()) is burned and the ENERGY fills back up. A Power Cell used on the
## party puts a block back. Moves: rpg_stats.json "kirtinator" (act["kirti"]: "punch" / "laser").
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


## Behind Joseph, a little back and to his left (called once the party is placed).
static func spawn(bt: Node) -> AnimatedSprite2D:
	if not RPG.kirti_on():
		return null
	var jo: Variant = bt._member("joseph")
	if jo == null:
		return null
	var art: Dictionary = bt.ENEMY_ART["kirtinator"]
	var k: AnimatedSprite2D = bt._enemy_sprite(art)
	k.flip_h = false            # he's on the party's side: facing the enemies
	var y: float = float(jo["y"]) - 30.0
	var s: float = float(jo["s"]) * (y - bt.DEPTH_Y0) / (float(jo["y"]) - bt.DEPTH_Y0)
	k.position = Vector2(maxf(40.0, float(jo["x"]) - 74.0), y)
	k.scale = Vector2.ONE * ART_SCALE * s
	k.z_index = int(y) - 301
	k.play(&"idle")
	bt._stage.add_child(k)
	k.set_meta("home", k.position)
	k.set_meta("s", k.scale)
	return k


## The menu's check: can he do this move at all right now?
static func blocked(act: Dictionary) -> String:
	var cost := int(act.get("energy", 0))
	if cost <= 0:
		return ""
	if RPG.kirti_energy() < cost and RPG.kirti_power() <= 0:
		return "Kirtinator is out of POWER. A Power Cell or a rest will charge him."
	return ""


## Pays the move's ENERGY: burns a POWER block first if it has to.
static func _pay(bt: Node, cost: int) -> void:
	if RPG.kirti_energy() < cost and RPG.kirti_power() > 0:
		RPG.set_kirti(RPG.kirti_energy_max(), RPG.kirti_power() - 1)
		bt._say("KIRTINATOR burns a POWER block. ENERGY full!")
		_sfx(bt, S_POWER, -4.0, 1.3)
		await bt._wait(0.9)
	RPG.set_kirti(RPG.kirti_energy() - cost, RPG.kirti_power())


static func attack(bt: Node, c: Dictionary, act: Dictionary, target: Dictionary) -> void:
	var k: AnimatedSprite2D = bt.get("kirti_node")
	if k == null or not is_instance_valid(k):
		k = spawn(bt)
		bt.set("kirti_node", k)
	if k == null:
		return
	await _pay(bt, int(act.get("energy", 0)))
	bt._refresh()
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
	k.play(&"laser")
	_sfx(bt, S_SCAN, -6.0, 1.6)
	# the visor: about 75 px up the 100 px frame (feet on the node), a little forward
	var eye := k.position + Vector2(10.0, -75.0) * k.scale
	var glow := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in 12:
		var a := TAU * i / 12.0
		pts.append(Vector2(cos(a), sin(a)) * 10.0)
	glow.polygon = pts
	glow.color = Color(1, 0.2, 0.15, 0.0)
	glow.position = eye
	glow.z_index = 800
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow.material = add
	bt._stage.add_child(glow)
	var gt: Tween = bt.create_tween().set_parallel()
	gt.tween_property(glow, "color:a", 0.9, 0.45)
	gt.tween_property(glow, "scale", Vector2.ONE * 2.2, 0.45)
	await gt.finished
	var node: Node2D = t["node"]
	var hit := node.position + Vector2(0, -90.0 * node.scale.y / 2.7)
	var beam := Line2D.new()
	beam.points = PackedVector2Array([eye, hit])
	beam.width = 22.0
	beam.default_color = Color(1.0, 0.15, 0.1, 0.8)
	beam.material = add
	beam.z_index = 799
	beam.begin_cap_mode = Line2D.LINE_CAP_ROUND
	beam.end_cap_mode = Line2D.LINE_CAP_ROUND
	var core := Line2D.new()
	core.points = beam.points
	core.width = 7.0
	core.default_color = Color(1.0, 0.9, 0.85)
	core.z_index = 800
	bt._stage.add_child(beam)
	bt._stage.add_child(core)
	_sfx(bt, S_LASER, 0.0, 0.8)
	_flash(bt, hit, Color(1.0, 0.3, 0.2))
	bt._shake_screen(0.4)
	var pulse: Tween = bt.create_tween().set_loops(4)
	pulse.tween_property(beam, "width", 30.0, 0.05)
	pulse.tween_property(beam, "width", 18.0, 0.05)
	await bt._hurt(t, dmg, c)
	await bt._wait(0.2)
	var off: Tween = bt.create_tween().set_parallel()
	off.tween_property(beam, "width", 0.0, 0.2)
	off.tween_property(core, "width", 0.0, 0.2)
	off.tween_property(glow, "color:a", 0.0, 0.25)
	await off.finished
	for n in [beam, core, glow]:
		(n as Node).queue_free()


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


## A Power Cell used on the party: into Kirtinator's battery.
static func recharge(bt: Node, c: Dictionary) -> void:
	var what := RPG.kirti_charge()
	_sfx(bt, S_BOOT, -2.0, 1.2)
	var k: AnimatedSprite2D = bt.get("kirti_node")
	if k != null and is_instance_valid(k):
		var tw: Tween = bt.create_tween()
		tw.tween_property(k, "modulate", Color(1.6, 1.5, 0.6), 0.15)
		tw.tween_property(k, "modulate", Color.WHITE, 0.4)
	match what:
		"power":
			bt._say("%s plugs a power cell into KIRTINATOR. +1 POWER" % c["name"])
		"energy":
			bt._say("%s plugs a power cell into KIRTINATOR. ENERGY full!" % c["name"])
		_:
			RPG.add_item("Power Cell", 1)   # nothing to fill: it goes back in the bag
			bt._say("KIRTINATOR is already fully charged.")
	bt._refresh()
	await bt._wait(0.9)
