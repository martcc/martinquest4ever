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
	await b.level.say_lines(b.data.get("finale_lines", []))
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


# ------------------------------------------------------------------ 6. the end of her

func _her_end() -> void:
	var spr := e["node"] as AnimatedSprite2D
	b._hit_sfx.pitch_scale = 0.6
	b._hit_sfx.play()
	await b._shake(e["node"])
	e["hp"] = 0
	e["down"] = true
	b._clear_effects(e)
	if spr != null:
		spr.play(&"down")
	b._say("%s is finished." % e["name"])
	b._refresh()
	# the screen rolls back up, the straps come off, the chairs go
	var cloth: ColorRect = _case.get_node("Cloth")
	for ch in cloth.get_children():
		ch.queue_free()
	var up := b.create_tween().set_parallel()
	up.tween_property(cloth, "size:y", 0.0, 0.35)
	up.tween_property(_case.get_node("Rail"), "position:y", 12.0, 0.35)
	(_case.get_node("Cord") as Line2D).visible = false
	await up.finished
	var gone := b.create_tween().set_parallel()
	gone.tween_property(_case, "position:y", -60.0, 0.3)
	for t in _tied:
		t.queue_free()
	for c: Dictionary in b.party:
		(c["node"] as PartyMember).sprite.visible = true
	for ch in _chairs:
		gone.tween_property(ch, "modulate:a", 0.0, 0.5)
	await gone.finished
	_case.queue_free()
	for ch in _chairs:
		ch.queue_free()
	await b._wait(0.6)
