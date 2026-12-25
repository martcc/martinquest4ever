extends RefCounted
## DIVERSITY DAY: Dr. Monkey's last move (Martin). When she's knocked to 0 HP after her banana feast,
## she gets back up on 1 HP instead and puts on a show:
##   1. restraint chairs drop from the top of the screen, one behind each of the party, with a thud
##   2. each of them gets thrown into their chair and strapped down (their "tied" struggling loop)
##   3. she leaps up, grabs the cord of a projector screen and yanks it down
##   4. the presentation: the screen flashes DEI while she points at it, lecturing
##   5. everyone drops to 1 HP
##   6. the lines that finish her off (battles.dr_monkey "finale_lines", Martin's), then she goes down
##      and they get out of the chairs; the fight is won.
##   then (Martin): the boys break down (finale_lines), GHOST COC materializes (ghost_lines), the whole
##   place shakes, she freaks out and the ceiling comes down on her: rocks bury her, dead silence for
##   5 seconds while blood seeps out from under the pile (Ghost COC there the whole time), and Ben's
##   crushed_lines; then the victory screen.
## battle.gd starts it (_finale_pending, set in _hurt); this only runs the show on battle's stage.

const CHAIR_TEX := "res://assets/enemies/dr_monkey_chair.png"
const CHAIR_SCALE := 2.75     # same pixel scale as the party
const SCREEN := Rect2(330, 6, 320, 176)    # the projector screen, rolled all the way down: between the
                                            # party and her, above the party's name tags

var b: Node        # the battle
var e: Dictionary  # Dr. Monkey
var _chairs: Array[Node2D] = []
var _tied: Array[Node2D] = []
var _case: Node2D
var _ghost: AnimatedSprite2D
var _pile: Node2D

const ROCKS := ["res://assets/enemies/dr_monkey_rock_big.png", "res://assets/enemies/dr_monkey_rock_mid.png",
	"res://assets/enemies/dr_monkey_rubble.png"]
const HEAP := "res://assets/enemies/dr_monkey_rock_heap.png"
const CRUSHED := "res://assets/enemies/dr_monkey_crushed.png"   # the heap with her legs out from under it
const ROCK_SCALE := 2.75


func play(battle: Node, boss: Dictionary) -> void:
	b = battle
	e = boss
	var spr := e["node"] as AnimatedSprite2D
	b._say("%s refuses to go down!" % e["name"])
	b._float_number(e, "1 HP", Color(1, 0.35, 0.25))
	if spr != null:
		spr.play(&"chest_bang")
		await spr.animation_finished
		spr.play(&"idle")
	await b._wait(0.3)
	b._say("%s uses DIVERSITY DAY!" % e["name"])
	await b._wait(1.0)
	await _drop_chairs()
	await _strap_in()
	await _pull_down_screen()
	await _presentation()
	await _everyone_to_one()
	await b.level.say_lines(b.data.get("finale_lines", []))      # the boys can't take the lecture
	await _ghost_coc()
	await b.level.say_lines(b.data.get("ghost_lines", []))       # Ghost COC: "...That's... Retarded."
	await _collapse()
	await b.level.say_lines(b.data.get("crushed_lines", []))     # Ben: "Oh yeah. This shit is all retarded."
	await _her_end()


# ------------------------------------------------------------------ 1. chairs

func _drop_chairs() -> void:
	var tex: Texture2D = load(CHAIR_TEX)
	var tw := b.create_tween().set_parallel()
	var i := 0
	for c: Dictionary in b.party:
		var node: Node2D = c["node"]
		var chair := Sprite2D.new()
		chair.texture = tex
		chair.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		chair.centered = false
		chair.offset = Vector2(-tex.get_width() / 2.0, -tex.get_height() + 2.0)   # feet on its position
		chair.scale = node.scale * CHAIR_SCALE
		chair.position = Vector2(node.position.x, -40.0)
		chair.z_index = node.z_index - 1
		b._stage.add_child(chair)
		_chairs.append(chair)
		var delay := 0.35 * i
		var land := node.position.y
		var seq := b.create_tween()
		seq.tween_interval(delay)
		seq.tween_property(chair, "position:y", land, 0.4).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		seq.tween_callback(_thud.bind(chair))
		seq.tween_property(chair, "position:y", land - 10.0, 0.08).set_ease(Tween.EASE_OUT)
		seq.tween_property(chair, "position:y", land, 0.08).set_ease(Tween.EASE_IN)
		tw.tween_interval(delay + 0.6)
		i += 1
	await tw.finished
	await b._wait(0.5)


func _sfx(path: String) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = load(path)
	b.add_child(p)
	p.play()
	p.finished.connect(p.queue_free)


func _thud(chair: Node2D) -> void:
	b._heavy_sfx.play()
	_quake(6.0)
	# a puff of dust out from under its legs
	for k in 8:
		var d := ColorRect.new()
		d.color = Color(0.55, 0.5, 0.4, 0.8)
		d.size = Vector2(6, 6)
		d.position = chair.position + Vector2(randf_range(-40.0, 40.0), -4.0)
		d.z_index = chair.z_index + 1
		b._stage.add_child(d)
		var t := b.create_tween().set_parallel()
		t.tween_property(d, "position", d.position + Vector2((d.position.x - chair.position.x) * 0.8, -randf_range(8.0, 22.0)), 0.45)
		t.tween_property(d, "modulate:a", 0.0, 0.45)
		t.chain().tween_callback(d.queue_free)


## A short shake of the stage (no white flash: battle's _rumble is for bigger moments).
func _quake(amp: float) -> void:
	var tw := b.create_tween()
	var base: Vector2 = b._stage.position
	for k in 6:
		tw.tween_property(b._stage, "position", base + Vector2((amp if k % 2 == 0 else -amp) * (1.0 - k / 7.0), 0.0), 0.04)
	tw.tween_property(b._stage, "position", base, 0.04)


# ------------------------------------------------------------------ 2. strapped in

func _strap_in() -> void:
	for i in b.party.size():
		var c: Dictionary = b.party[i]
		var pm := c["node"] as PartyMember
		var chair := _chairs[i]
		if c["down"]:
			await pm.get_up(0.3)   # knocked out: hauled up anyway
		# yanked up off their feet and slammed down into the seat
		var tw := b.create_tween()
		tw.tween_property(pm, "position:y", pm.position.y - 70.0, 0.14).set_ease(Tween.EASE_OUT)
		tw.tween_property(pm, "position:y", pm.position.y, 0.12).set_ease(Tween.EASE_IN)
		await tw.finished
		pm.sprite.visible = false
		var tied := _tied_sprite(String(c["id"]))
		# on the seat: the seat is about 40% up the chair
		tied.position = Vector2(0, -chair.texture.get_height() * CHAIR_SCALE * 0.36)
		pm.add_child(tied)
		_tied.append(tied)
		b._hit_sfx.pitch_scale = 0.7
		b._hit_sfx.play()
		# the straps snap shut across the chest and the shins (placed on the figure, not the frame)
		var img := (tied.sprite_frames.get_frame_texture(&"default", 0) as Texture2D).get_image()
		var used := img.get_used_rect()
		var fh := float(img.get_height())
		for frac in [0.32, 0.72]:
			var w := used.size.x * 0.9
			var strap := ColorRect.new()
			strap.color = Color(0.16, 0.1, 0.07)
			strap.size = Vector2(w, 3)
			strap.position = Vector2(used.position.x + used.size.x * 0.05 - img.get_width() / 2.0,
				used.position.y + used.size.y * frac - fh + 2.0)
			strap.scale = Vector2(0, 1)
			strap.pivot_offset = Vector2(w / 2.0, 1.5)
			tied.add_child(strap)
			var buckle := ColorRect.new()
			buckle.color = Color(0.75, 0.75, 0.7)
			buckle.size = Vector2(3, 3)
			buckle.position = Vector2(w / 2.0 - 1.5, 0)
			strap.add_child(buckle)
			var s := b.create_tween()
			s.tween_property(strap, "scale:x", 1.0, 0.1)
			s.tween_property(strap, "scale:y", 1.8, 0.05)    # pulled tight
			s.tween_property(strap, "scale:y", 1.0, 0.08)
			await s.finished
			b._hit_sfx.pitch_scale = 1.5
			b._hit_sfx.play()
		b._say("%s is strapped in!" % c["name"])
		await b._wait(0.45)


func _tied_sprite(who: String) -> AnimatedSprite2D:
	var tex: Texture2D = load("res://assets/party/%s_tied.png" % who)
	var frames := SpriteFrames.new()
	frames.set_animation_speed(&"default", 3.2)
	for i in tex.get_width() / 96:
		var at := AtlasTexture.new()
		at.atlas = tex
		at.region = Rect2(i * 96, 0, 96, tex.get_height())
		frames.add_frame(&"default", at)
	var spr := AnimatedSprite2D.new()
	spr.sprite_frames = frames
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.scale = Vector2.ONE * PartyMember.pixel_scale(who)
	spr.offset = Vector2(0, -tex.get_height() / 2.0 + 2.0)
	spr.play()
	return spr


# ------------------------------------------------------------------ 3. the projector screen

func _pull_down_screen() -> void:
	var node: Node2D = e["node"]
	var spr := node as AnimatedSprite2D
	# the screen's case, rolled up, slides in at the top
	_case = Node2D.new()
	_case.z_index = 450
	_case.position = Vector2(SCREEN.position.x, -30)
	b._stage.add_child(_case)
	var bar := ColorRect.new()
	bar.color = Color(0.2, 0.2, 0.22)
	bar.size = Vector2(SCREEN.size.x + 20, 16)
	bar.position = Vector2(-10, 0)
	_case.add_child(bar)
	var cloth := ColorRect.new()
	cloth.name = "Cloth"
	cloth.color = Color(0.95, 0.95, 0.92)
	cloth.size = Vector2(SCREEN.size.x, 0)
	cloth.position = Vector2(0, 14)
	_case.add_child(cloth)
	var rail := ColorRect.new()
	rail.name = "Rail"
	rail.color = Color(0.25, 0.25, 0.27)
	rail.size = Vector2(SCREEN.size.x + 6, 7)
	rail.position = Vector2(-3, 12)
	_case.add_child(rail)
	var cord := Line2D.new()
	cord.name = "Cord"
	cord.width = 3
	cord.default_color = Color(0.1, 0.1, 0.1)
	cord.points = PackedVector2Array([Vector2(SCREEN.size.x - 16, 19), Vector2(SCREEN.size.x - 16, 52)])
	_case.add_child(cord)
	var drop := b.create_tween()
	drop.tween_property(_case, "position:y", SCREEN.position.y - 14, 0.35).set_ease(Tween.EASE_OUT)
	await drop.finished
	# she leaps up to the cord...
	var home := node.position
	var cord_x := SCREEN.position.x + SCREEN.size.x - 16 + 60.0
	if spr != null and spr.sprite_frames.has_animation(&"present_jump"):
		spr.play(&"present_jump")
	var up := b.create_tween()
	up.tween_property(node, "position", Vector2(cord_x, home.y - 150.0), 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	await up.finished
	# ...and yanks it down with her
	if spr != null and spr.sprite_frames.has_animation(&"present_pull"):
		spr.play(&"present_pull")
	_sfx("res://assets/sfx/whoosh.wav")
	var down := b.create_tween().set_parallel()
	down.tween_property(node, "position:y", home.y, 0.3).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	down.tween_property(cloth, "size:y", SCREEN.size.y, 0.3).set_ease(Tween.EASE_IN)
	down.tween_property(rail, "position:y", 12.0 + SCREEN.size.y, 0.3).set_ease(Tween.EASE_IN)
	down.tween_method(func(y: float) -> void:
		cord.points = PackedVector2Array([Vector2(SCREEN.size.x - 16, y), Vector2(SCREEN.size.x - 16, y + 34)]),
		19.0, 19.0 + SCREEN.size.y, 0.3)
	await down.finished
	b._heavy_sfx.play()
	await b._wait(0.5)
	var back := b.create_tween()
	back.tween_property(node, "position:x", home.x, 0.3)
	await back.finished


# ------------------------------------------------------------------ 4. the presentation

func _presentation() -> void:
	var spr := e["node"] as AnimatedSprite2D
	if spr != null and spr.sprite_frames.has_animation(&"present_point"):
		spr.play(&"present_point")
	b._say("%s starts her presentation." % e["name"])
	var cloth: ColorRect = _case.get_node("Cloth")
	var dei := Label.new()
	dei.text = "DEI"
	dei.size = cloth.size
	dei.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dei.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	dei.add_theme_font_size_override("font_size", 96)
	dei.add_theme_color_override("font_outline_color", Color.BLACK)
	dei.add_theme_constant_override("outline_size", 10)
	cloth.add_child(dei)
	dei.position = Vector2.ZERO          # the whole screen, text centred both ways
	dei.size = SCREEN.size
	var cols := [Color(0.9, 0.15, 0.15), Color(0.2, 0.45, 0.95), Color(0.95, 0.8, 0.15), Color(0.6, 0.25, 0.85), Color(0.2, 0.75, 0.35)]
	for i in 14:
		dei.visible = i % 2 == 0
		dei.add_theme_color_override("font_color", cols[(i / 2) % cols.size()])
		cloth.color = Color(0.95, 0.95, 0.92) if i % 2 == 0 else Color(0.15, 0.15, 0.18)
		if i % 2 == 0:
			b._hit_sfx.pitch_scale = 1.4 + 0.05 * i
			b._hit_sfx.play()
		await b._wait(0.22)
	dei.visible = true
	cloth.color = Color(0.95, 0.95, 0.92)
	dei.add_theme_color_override("font_color", cols[0])
	await b._wait(1.2)


# ------------------------------------------------------------------ 5. everyone to 1 HP

func _everyone_to_one() -> void:
	b._rumble()
	for c: Dictionary in b.party:
		var was_down: bool = c["down"]
		c["hp"] = 1
		c["down"] = false
		if was_down:
			(c["node"] as PartyMember).get_up(0.1)   # knocked out before: up again (still in the chair)
		b._float_number(c, "1 HP", Color(0.85, 0.45, 1.0))
	b._say("Everyone drops to 1 HP!")
	b._refresh()
	await b._wait(1.4)


# ------------------------------------------------------------------ 6. GHOST COC

func _ghost_coc() -> void:
	_ghost = b._enemy_sprite(load("res://scripts/battle/battle.gd").ENEMY_ART["ghost_coc"])
	var spot := Vector2(540, 470)
	_ghost.position = spot
	_ghost.scale = Vector2.ONE * 2.6
	_ghost.flip_h = true          # facing the boys
	_ghost.z_index = int(spot.y) - 300
	_ghost.modulate = Color(1, 1, 1, 0)
	_ghost.play(&"idle")
	b._stage.add_child(_ghost)
	_sfx("res://assets/sfx/reveal.wav")
	# shimmers in: flickers, then settles see-through, bobbing
	var tw := b.create_tween()
	for k in 5:
		tw.tween_property(_ghost, "modulate:a", 0.7, 0.12)
		tw.tween_property(_ghost, "modulate:a", 0.15, 0.1)
	tw.tween_property(_ghost, "modulate:a", 0.85, 0.4)
	await tw.finished
	var bob := b.create_tween().set_loops()
	bob.tween_property(_ghost, "position:y", spot.y - 8.0, 0.9).set_trans(Tween.TRANS_SINE)
	bob.tween_property(_ghost, "position:y", spot.y, 0.9).set_trans(Tween.TRANS_SINE)
	_ghost.set_meta("bob", bob)
	await b._wait(0.3)


# ------------------------------------------------------------------ 7. the collapse

func _collapse() -> void:
	var node: Node2D = e["node"]
	var spr := node as AnimatedSprite2D
	var home := node.position
	# the whole place shakes; she freaks out (flinching, looking every way)
	_sfx("res://assets/sfx/rumble.wav")
	b._shake_screen(3.2)
	if spr != null:
		spr.play(&"hurt")
	for k in 16:
		if spr != null:
			spr.flip_h = k % 4 < 2
		node.position = home + Vector2(randf_range(-10, 10), randf_range(-4, 2))
		await b._wait(0.1)
	node.position = home
	b._say("The ceiling gives way!")
	# the screen comes down first
	var fall := b.create_tween()
	fall.tween_property(_case, "position:y", 700.0, 0.5).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	fall.parallel().tween_property(_case, "rotation", 0.5, 0.5)
	# then the rocks, onto her: small ones, then the big ones, then the heap that buries her
	var order := [2, 1, 2, 0, 1, 0]
	for k in order.size():
		await _drop_rock(load(ROCKS[order[k]]), home + Vector2(randf_range(-70, 70), randf_range(-6, 10)), k)
	await _drop_heap(home)
	if spr != null:
		spr.visible = false
	b._say("")
	# dead silence: the music's gone, nothing moves but the blood seeping out from under the rocks
	b._music_stop()
	await _blood(home)


func _drop_rock(tex: Texture2D, at: Vector2, k: int) -> void:
	var r := Sprite2D.new()
	r.texture = tex
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.offset = Vector2(0, -tex.get_height() / 2.0 + 1.0)
	r.scale = Vector2.ONE * ROCK_SCALE
	r.position = Vector2(at.x, -80.0)
	r.rotation = randf_range(-0.6, 0.6)
	r.z_index = int(at.y) - 300 + 2 + k
	b._stage.add_child(r)
	var tw := b.create_tween().set_parallel()
	tw.tween_property(r, "position:y", at.y, 0.32).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(r, "rotation", randf_range(-0.15, 0.15), 0.32)
	await tw.finished
	b._heavy_sfx.play()
	_quake(9.0)
	_dust(at, 10)
	(e["node"] as Node2D).modulate = Color(1.5, 0.6, 0.6)
	b.create_tween().tween_property(e["node"], "modulate", Color(1.35, 0.75, 0.7), 0.15)
	await b._wait(0.12)


func _drop_heap(at: Vector2) -> void:
	var tex: Texture2D = load(HEAP)
	_pile = Sprite2D.new()
	(_pile as Sprite2D).texture = tex
	(_pile as Sprite2D).texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	(_pile as Sprite2D).offset = Vector2(0, -tex.get_height() / 2.0 + 3.0)
	_pile.scale = Vector2.ONE * ROCK_SCALE
	_pile.position = Vector2(at.x, -200.0)
	_pile.z_index = int(at.y) - 300 + 20
	b._stage.add_child(_pile)
	var tw := b.create_tween()
	tw.tween_property(_pile, "position:y", at.y + 6.0, 0.4).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	await tw.finished
	b._heavy_sfx.play()
	b._rumble()
	b._shake_screen(0.8)
	_dust(at, 30)
	# under the dust: her legs, sticking out from under it. She goes at the same instant, so she's
	# never seen standing over her own legs (Martin: "the standing and the dead laying overlap").
	(e["node"] as CanvasItem).visible = false
	var crushed: Texture2D = load(CRUSHED)
	(_pile as Sprite2D).texture = crushed
	(_pile as Sprite2D).centered = false
	(_pile as Sprite2D).offset = Vector2(-tex.get_width() / 2.0, -crushed.get_height() + 4.0)
	await b._wait(0.9)


func _dust(at: Vector2, n: int) -> void:
	for k in n:
		var d := ColorRect.new()
		d.color = Color(0.6, 0.56, 0.48, 0.85)
		var sz := randf_range(6.0, 14.0)
		d.size = Vector2(sz, sz)
		d.position = at + Vector2(randf_range(-90, 90), randf_range(-30, 0))
		d.z_index = 600
		b._stage.add_child(d)
		var t := b.create_tween().set_parallel()
		t.tween_property(d, "position", d.position + Vector2(randf_range(-60, 60), randf_range(-70, -20)), 0.9)
		t.tween_property(d, "modulate:a", 0.0, 0.9)
		t.chain().tween_callback(d.queue_free)


## Five seconds of nothing: a dark pool slowly spreads out from under the pile.
func _blood(at: Vector2) -> void:
	var pool := Polygon2D.new()
	var pts := PackedVector2Array()
	for k in 28:
		var ang := TAU * k / 28.0
		var rr := 1.0 + randf_range(-0.12, 0.12)
		pts.append(Vector2(cos(ang) * 120.0 * rr, sin(ang) * 26.0 * rr))
	pool.polygon = pts
	pool.color = Color(0.42, 0.02, 0.03, 0.92)
	pool.position = at + Vector2(60, 4)   # under the heap and her legs
	pool.scale = Vector2(0.05, 0.05)
	pool.z_index = _pile.z_index - 1
	b._stage.add_child(pool)
	var shine := Polygon2D.new()
	var sp := PackedVector2Array()
	for k in 12:
		var ang := TAU * k / 12.0
		sp.append(Vector2(cos(ang) * 30.0 - 40.0, sin(ang) * 4.0 + 6.0))
	shine.polygon = sp
	shine.color = Color(0.75, 0.15, 0.15, 0.5)
	pool.add_child(shine)
	var tw := b.create_tween()
	tw.tween_property(pool, "scale", Vector2.ONE, 5.0).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	await tw.finished
	await b._wait(0.6)


# ------------------------------------------------------------------ 8. the end of her

func _her_end() -> void:
	e["hp"] = 0
	e["down"] = true
	b._clear_effects(e)
	b._refresh()
	# the straps come off, the chairs go; the rocks, the blood and Ghost COC stay
	for t in _tied:
		t.queue_free()
	for c: Dictionary in b.party:
		(c["node"] as PartyMember).sprite.visible = true
	var gone := b.create_tween().set_parallel()
	for ch in _chairs:
		gone.tween_property(ch, "modulate:a", 0.0, 0.5)
	await gone.finished
	for ch in _chairs:
		ch.queue_free()
	if is_instance_valid(_case):
		_case.queue_free()
	await b._wait(0.4)
