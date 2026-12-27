extends Node2D
## The robot people break apart when they go down (Martin: extra special, in pieces, unique for each).
## The bot's last frame is cut into jagged pieces along its body (head, chest, arms, hips, legs, broken
## into shards), each with a bright raw edge where it tore; then, by who it is:
##   firbot     EXPLODES: a flash and a blast, the pieces fly, spin, bounce and skid, smoke rolls up
##   irtijbot   SHORTS OUT: arcs crawl over him and he twitches, then he comes apart a piece at a time,
##              arms first, the head, then the rest folds onto the floor
##   kimreybot  his eye laser goes haywire and sweeps the room, his head pops off spinning, and the body
##              crumples down in stacks
## The pieces stay where they land (the bot is down). scatter() lays the same pieces out already landed,
## for the lab after the fight (the drones pick them up there).
## Sounds: tools/sfx_recorded/build_lab_sfx.py (bot_*).

const S_BOOM := preload("res://assets/sfx/bot_explode.wav")
const S_ZAP := preload("res://assets/sfx/bot_short.wav")
const S_LASER := preload("res://assets/sfx/bot_laser.wav")
const S_CLATTER := preload("res://assets/sfx/bot_clatter.wav")
const S_POP := preload("res://assets/sfx/bot_pop.wav")

const STYLES := {"firbot": "explode", "irtijbot": "short", "kimreybot": "laser"}
const EDGE := Color(0.95, 0.62, 0.3)       # torn metal, hot
const EDGE_2 := Color(0.75, 0.78, 0.82)    # torn metal, bare

var pieces: Array = []     # {"sp": Sprite2D, "home": Vector2 (centre, local px), "part": String, "v", "w"}
var style := "explode"
var _floor_y := 0.0         # local px: the feet line


static func make(node: AnimatedSprite2D, id: String) -> Node2D:
	var b: Node2D = load("res://scripts/battle/bot_break.gd").new()
	b.style = STYLES.get(id, "explode")
	b._cut(node)
	return b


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


## Cuts the sprite's current frame into pieces, placed exactly over it. This node takes the sprite's
## place (same position, scale, z) and hides it.
func _cut(node: AnimatedSprite2D) -> void:
	var tex: Texture2D = node.sprite_frames.get_frame_texture(node.animation, node.frame)
	var img := tex.get_image()
	img.convert(Image.FORMAT_RGBA8)
	if node.flip_h:
		img.flip_x()
	var w := img.get_width()
	var h := img.get_height()
	var tl := (node.offset - Vector2(w, h) / 2.0) if node.centered else node.offset
	position = node.position
	scale = node.scale
	z_index = node.z_index
	_floor_y = tl.y + h - 2.0
	# the figure's box
	var x0 := w
	var x1 := 0
	var y0 := h
	var y1 := 0
	for y in h:
		for x in w:
			if img.get_pixel(x, y).a > 0.5:
				x0 = mini(x0, x)
				x1 = maxi(x1, x)
				y0 = mini(y0, y)
				y1 = maxi(y1, y)
	if x1 <= x0:
		return
	_floor_y = tl.y + y1
	var bw := float(x1 - x0)
	var bh := float(y1 - y0)
	var cx := (x0 + x1) / 2.0
	# seeds along the body: a jittered Voronoi on these makes the shards
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(style)
	var seeds: Array = [
		["head", Vector2(cx, y0 + bh * 0.08)],
		["chest", Vector2(cx - bw * 0.05, y0 + bh * 0.26)],
		["chest", Vector2(cx + bw * 0.08, y0 + bh * 0.33)],
		["arm_l", Vector2(cx - bw * 0.32, y0 + bh * 0.32)],
		["arm_r", Vector2(cx + bw * 0.34, y0 + bh * 0.30)],
		["arm_l", Vector2(cx - bw * 0.36, y0 + bh * 0.48)],
		["arm_r", Vector2(cx + bw * 0.40, y0 + bh * 0.46)],
		["hips", Vector2(cx, y0 + bh * 0.50)],
		["leg_l", Vector2(cx - bw * 0.14, y0 + bh * 0.66)],
		["leg_r", Vector2(cx + bw * 0.14, y0 + bh * 0.66)],
		["leg_l", Vector2(cx - bw * 0.16, y0 + bh * 0.88)],
		["leg_r", Vector2(cx + bw * 0.16, y0 + bh * 0.88)],
	]
	for s in seeds:
		s[1] += Vector2(rng.randf_range(-3, 3), rng.randf_range(-3, 3))
	var owner_of := PackedInt32Array()
	owner_of.resize(w * h)
	owner_of.fill(-1)
	for y in h:
		for x in w:
			if img.get_pixel(x, y).a <= 0.5:
				continue
			var best := 0
			var bd := 1e9
			var p := Vector2(x, y)
			for i in seeds.size():
				# a little noise on the distance makes the cuts jagged, not straight
				var d: float = p.distance_squared_to(seeds[i][1]) * (1.0 + 0.06 * sin(x * 0.9 + y * 1.3 + i))
				if d < bd:
					bd = d
					best = i
			owner_of[y * w + x] = best
	for i in seeds.size():
		var px0 := w
		var px1 := -1
		var py0 := h
		var py1 := -1
		for y in h:
			for x in w:
				if owner_of[y * w + x] == i:
					px0 = mini(px0, x)
					px1 = maxi(px1, x)
					py0 = mini(py0, y)
					py1 = maxi(py1, y)
		if px1 < 0:
			continue
		var pw := px1 - px0 + 1
		var ph := py1 - py0 + 1
		var part := Image.create(pw, ph, false, Image.FORMAT_RGBA8)
		for y in ph:
			for x in pw:
				var gx := px0 + x
				var gy := py0 + y
				if owner_of[gy * w + gx] != i:
					continue
				var c := img.get_pixel(gx, gy)
				# a raw edge where it borders another piece
				var torn := false
				for o in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var nx: int = gx + o.x
					var ny: int = gy + o.y
					if nx >= 0 and ny >= 0 and nx < w and ny < h:
						var on := owner_of[ny * w + nx]
						if on >= 0 and on != i:
							torn = true
				if torn:
					c = (EDGE if (gx + gy) % 3 == 0 else EDGE_2)
				part.set_pixel(x, y, c)
		var sp := Sprite2D.new()
		sp.texture = ImageTexture.create_from_image(part)
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var home := tl + Vector2(px0 + pw / 2.0, py0 + ph / 2.0)
		sp.position = home
		add_child(sp)
		pieces.append({"sp": sp, "home": home, "part": seeds[i][0], "half": Vector2(pw, ph) / 2.0,
			"v": Vector2.ZERO, "w": 0.0, "rest": false})


## Plays the break (the node is hidden as it starts). Returns when everything has landed.
func play(node: CanvasItem) -> void:
	node.visible = false
	match style:
		"short":
			await _short()
		"laser":
			await _laser()
		_:
			await _explode()


# ---- moving the pieces: a little gravity, bounces and a skid on the floor
func _fly(dur: float, which: Array = []) -> void:
	var t := 0.0
	var set: Array = which if not which.is_empty() else pieces
	var hit_any := false
	while t < dur:
		var dt := get_process_delta_time()
		t += dt
		for pc in set:
			if pc["rest"]:
				continue
			var sp: Sprite2D = pc["sp"]
			pc["v"] += Vector2(0, 900.0) * dt
			sp.position += pc["v"] * dt
			sp.rotation += pc["w"] * dt
			var bottom: float = sp.position.y + (pc["half"] as Vector2).length() * 0.6
			if bottom > _floor_y and pc["v"].y > 0:
				sp.position.y = _floor_y - (pc["half"] as Vector2).length() * 0.6
				if pc["v"].y > 120.0:
					pc["v"] = Vector2(pc["v"].x * 0.55, -pc["v"].y * 0.32)
					pc["w"] *= 0.5
					if not hit_any or randf() < 0.3:
						_sfx(S_CLATTER, -12.0, randf_range(0.8, 1.3))
						hit_any = true
				else:
					pc["v"] = Vector2.ZERO
					pc["w"] = 0.0
					pc["rest"] = true
		await get_tree().process_frame


func _smoke(at: Vector2, n: int, col := Color(0.25, 0.25, 0.27, 0.7)) -> void:
	for i in n:
		var puff := Polygon2D.new()
		var pts := PackedVector2Array()
		var r := randf_range(5.0, 10.0)
		for k in 9:
			var a := TAU * k / 9.0
			pts.append(Vector2(cos(a), sin(a)) * r * randf_range(0.8, 1.15))
		puff.polygon = pts
		puff.color = col
		puff.position = at + Vector2(randf_range(-14, 14), randf_range(-10, 10))
		puff.z_index = 2
		add_child(puff)
		var tw := puff.create_tween().set_parallel()
		tw.tween_property(puff, "position", puff.position + Vector2(randf_range(-20, 20), -randf_range(30, 70)), 1.6).set_ease(Tween.EASE_OUT)
		tw.tween_property(puff, "scale", Vector2.ONE * randf_range(1.8, 2.8), 1.6)
		tw.tween_property(puff, "modulate:a", 0.0, 1.6).set_ease(Tween.EASE_IN)
		tw.chain().tween_callback(puff.queue_free)


func _sparks(at: Vector2, n: int, col := Color(1.0, 0.8, 0.35)) -> void:
	for i in n:
		var p := ColorRect.new()
		p.size = Vector2(2, 2)
		p.color = col.lerp(Color.WHITE, randf() * 0.5)
		p.position = at
		p.z_index = 3
		add_child(p)
		var v := Vector2(randf_range(-1, 1), randf_range(-1.2, 0.2)).normalized() * randf_range(30, 90)
		var tw := p.create_tween().set_parallel()
		tw.tween_property(p, "position", at + v + Vector2(0, 30), 0.5).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(p, "modulate:a", 0.0, 0.5).set_delay(0.15)
		tw.chain().tween_callback(p.queue_free)


func _flash(at: Vector2, r: float, col: Color, dur: float) -> void:
	var f := Polygon2D.new()
	var pts := PackedVector2Array()
	for k in 16:
		var a := TAU * k / 16.0
		pts.append(Vector2(cos(a), sin(a)) * r)
	f.polygon = pts
	f.color = col
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	f.material = add
	f.position = at
	f.z_index = 4
	add_child(f)
	var tw := f.create_tween().set_parallel()
	tw.tween_property(f, "scale", Vector2.ONE * 1.8, dur).set_ease(Tween.EASE_OUT)
	tw.tween_property(f, "modulate:a", 0.0, dur)
	tw.chain().tween_callback(f.queue_free)


func _centre() -> Vector2:
	var c := Vector2.ZERO
	for pc in pieces:
		c += pc["home"]
	return c / maxf(1.0, pieces.size())


# ---- FIRBOT: blows apart
func _explode() -> void:
	var c := _centre()
	# a beat of overload: shaking, glowing hot
	for i in 8:
		for pc in pieces:
			(pc["sp"] as Sprite2D).position = pc["home"] + Vector2(randf_range(-1.5, 1.5), randf_range(-1, 1))
			(pc["sp"] as Sprite2D).modulate = Color(1.0 + i * 0.12, 1.0 + i * 0.05, 1.0)
		await get_tree().create_timer(0.04).timeout
	_sfx(S_BOOM, 0.0)
	_flash(c, 30.0, Color(1.0, 0.75, 0.35, 0.9), 0.45)
	_flash(c, 14.0, Color(1, 1, 1, 1), 0.2)
	_sparks(c, 40)
	_smoke(c, 14)
	for pc in pieces:
		var sp: Sprite2D = pc["sp"]
		sp.modulate = Color.WHITE
		var away: Vector2 = (pc["home"] - c)
		var dir := away.normalized() if away.length() > 0.5 else Vector2.UP
		var speed := randf_range(110.0, 220.0) * (1.4 if pc["part"] == "head" else 1.0)
		pc["v"] = dir * speed + Vector2(0, -randf_range(90, 180))
		pc["w"] = randf_range(-14.0, 14.0)
	await _fly(2.4)
	_smoke(_centre() + Vector2(0, 10), 6, Color(0.2, 0.2, 0.22, 0.5))


# ---- IRTIJBOT: shorts out, comes apart a piece at a time
func _short() -> void:
	_sfx(S_ZAP, 0.0)
	var arcs := Node2D.new()
	arcs.z_index = 4
	add_child(arcs)
	var t := 0.0
	while t < 1.4:
		for a in arcs.get_children():
			a.queue_free()
		for k in 3:
			var l := Line2D.new()
			l.width = 1.2
			l.default_color = Color(0.55, 0.9, 1.0)
			var p0: Vector2 = (pieces[randi() % pieces.size()]["home"] as Vector2)
			var pts := PackedVector2Array([p0])
			for s in 5:
				pts.append(pts[pts.size() - 1] + Vector2(randf_range(-7, 7), randf_range(-7, 7)))
			l.points = pts
			arcs.add_child(l)
		for pc in pieces:
			(pc["sp"] as Sprite2D).position = pc["home"] + Vector2(randf_range(-1.2, 1.2), randf_range(-0.8, 0.8))
			(pc["sp"] as Sprite2D).modulate = Color(1.4, 1.6, 2.0) if randf() < 0.15 else Color.WHITE
		if randf() < 0.3:
			_sparks(pieces[randi() % pieces.size()]["home"], 5, Color(0.6, 0.9, 1.0))
		await get_tree().create_timer(0.06).timeout
		t += 0.06
	arcs.queue_free()
	for pc in pieces:
		(pc["sp"] as Sprite2D).modulate = Color.WHITE
		(pc["sp"] as Sprite2D).position = pc["home"]
	# then it comes apart: the arms, the head, the chest, and the legs buckle
	for group in [["arm_l"], ["arm_r"], ["head"], ["chest"], ["hips", "leg_l", "leg_r"]]:
		var set: Array = pieces.filter(func(pc): return group.has(pc["part"]))
		for pc in set:
			var side: float = 1.0 if (pc["home"] as Vector2).x > _centre().x else -1.0
			pc["v"] = Vector2(side * randf_range(20, 60), -randf_range(0, 40))
			pc["w"] = side * randf_range(2, 7)
			_sparks(pc["home"], 6, Color(0.6, 0.9, 1.0))
		_sfx(S_POP, -6.0, randf_range(0.8, 1.1))
		_fly(1.6, set)
		await get_tree().create_timer(0.28).timeout
	await get_tree().create_timer(1.6).timeout
	_smoke(_centre() + Vector2(0, 12), 5, Color(0.3, 0.32, 0.36, 0.5))


# ---- KIMREYBOT: the laser goes haywire, the head pops off, the body crumples
func _laser() -> void:
	var head: Array = pieces.filter(func(pc): return pc["part"] == "head")
	var hp: Vector2 = head[0]["home"] if not head.is_empty() else _centre() + Vector2(0, -30)
	var beam := Line2D.new()
	beam.width = 2.0
	beam.default_color = Color(1.0, 0.2, 0.15)
	beam.z_index = 5
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	beam.material = add
	add_child(beam)
	_sfx(S_LASER, -2.0)
	var t := 0.0
	while t < 1.5:
		var ang := -PI + sin(t * 9.0) * 1.2 + t * 2.4
		var tip := hp + Vector2(cos(ang), sin(ang)) * 400.0
		beam.points = PackedVector2Array([hp, tip])
		beam.width = randf_range(1.2, 3.0)
		for pc in head:
			(pc["sp"] as Sprite2D).position = pc["home"] + Vector2(randf_range(-1, 1), randf_range(-1, 1))
		await get_tree().process_frame
		t += get_process_delta_time()
	beam.queue_free()
	_flash(hp, 10.0, Color(1.0, 0.3, 0.2, 1.0), 0.3)
	_sparks(hp, 18, Color(1.0, 0.4, 0.3))
	_sfx(S_POP, 0.0, 0.7)
	for pc in head:
		pc["v"] = Vector2(randf_range(40, 70), -260.0)
		pc["w"] = 12.0
	_fly(2.4, head)
	await get_tree().create_timer(0.35).timeout
	# the body crumples from the top down, each piece dropping onto the one below
	var body: Array = pieces.filter(func(pc): return pc["part"] != "head")
	body.sort_custom(func(a, b): return (a["home"] as Vector2).y < (b["home"] as Vector2).y)
	for pc in body:
		pc["v"] = Vector2(randf_range(-30, 30), 10.0)
		pc["w"] = randf_range(-3.0, 3.0)
	for i in body.size():
		_fly(1.8, [body[i]])
		if i % 3 == 0:
			_sfx(S_CLATTER, -10.0, randf_range(0.7, 1.0))
		await get_tree().create_timer(0.06).timeout
	await get_tree().create_timer(1.8).timeout
	_smoke(_centre() + Vector2(0, 12), 4, Color(0.3, 0.3, 0.32, 0.5))
