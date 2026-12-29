extends CanvasLayer
## The beat 'em up (Martin, 2026-12-28): Martin as the Masked Minion in a side-scrolling arcade
## brawler, the game's theme break from the turn-based fights. Stages, fighters and moves are in
## data/brawler.json; a battle in rpg_stats.json with a "brawler" block turns into one
## (battle.gd _brawl), and anything else can run one with:
##     var won: bool = await preload("res://scripts/brawler/brawler.gd").new().play(host, "titan")
## It returns once the stage is cleared (a K.O. offers CONTINUE and restarts the wave you were on).
##
## Controls: WASD / arrows walk (W and S move up and down the floor), J or U punch (three in a row is a
## combo, the third knocks down), K or I kick (pushes back), SPACE or L jump (punch or kick in the air for
## a jump kick).
##
## The floor is a band of depth (stage "floor": [top y, bottom y]); a hit only lands on someone on
## about the same line (LANE). The camera follows Martin to the right and locks while a wave is on
## (classic belt-scroller); GO! points on once it's cleared. Foes drop silver coins.

signal ended(won: bool)

const DATA_PATH := "res://data/brawler.json"
const FONT := preload("res://assets/fonts/PressStart2P-Regular.ttf")
const FIGHTER := preload("res://scripts/brawler/brawl_fighter.gd")
const VIEW := Vector2(1024, 600)
const LANE := 30.0            # how far apart in depth a hit still lands
const MAX_SWINGERS := 2       # foes winding up or swinging at once
const HERO_MARGIN := 50.0
const SFX := {
	"punch": "res://assets/sfx/hit.wav", "heavy": "res://assets/sfx/battle_hit.wav",
	"whoosh": "res://assets/sfx/whoosh.wav", "fall": "res://assets/sfx/body_fall.wav",
	"slam": "res://assets/sfx/heavy_impact.wav", "coin": "res://assets/sfx/blip.wav",
	"ko": "res://assets/sfx/sting.wav", "card": "res://assets/sfx/battle_intro.wav",
}
const COIN_COL := Color(0.86, 0.88, 0.95)
const HP_COL := Color(1.0, 0.35, 0.55)
const FOE_COL := Color(1.0, 0.8, 0.2)

var data: Dictionary
var stage: Dictionary
var stage_id := ""
var floor_band := Vector2(420, 580)
var stage_w := 2048.0
var world: Node2D
var hero: FIGHTER
var foes: Array[FIGHTER] = []
var coins: Array[Dictionary] = []
var cam_x := 0.0
var cam_lo := 0.0
var cam_hi := 0.0
var wave_i := 0
var wave_on := false
var freeze := 0.0
var shake := 0.0
var combo := 0
var combo_clock := 0.0
var coins_got := 0
var hits_landed := 0   # for the dev checks (scripts/dev/brawler_shot.gd)
var running := false
var _hud := {}
var _foe_shown: FIGHTER = null
var _foe_bar_clock := 0.0
var _go_clock := 0.0
var _sfx_players: Array[AudioStreamPlayer] = []
var _rng := RandomNumberGenerator.new()


## Runs the stage over host until it's cleared. Returns true (there's no losing for good: a K.O.
## offers CONTINUE). The silver picked up goes in the bag.
func play(host: Node, id: String) -> bool:
	stage_id = id
	layer = 40
	if get_parent() == null:
		host.add_child(self)
	_inputs()
	_load()
	_build()
	_reset_stage()
	hero.invuln = 0.0   # no blinking at the start, only after a CONTINUE
	await _card("STAGE  -  " + String(stage.get("name", id)), "FIGHT!")
	while true:
		running = true
		var won: bool = await ended
		running = false
		if won:
			break
		await _continue()
	hero.set_state(&"idle")
	hero.anim(&"win", true)
	await _card("STAGE CLEAR!", "SILVER  x %d" % coins_got)
	if coins_got > 0:
		RPG.add_item("Silver", coins_got)
	return true


# ------------------------------------------------------------------ setup

## The brawler's buttons, added once to whatever the project's input map has.
func _inputs() -> void:
	var keys := {"brawl_punch": [KEY_J, KEY_U], "brawl_kick": [KEY_K, KEY_I], "brawl_jump": [KEY_SPACE, KEY_L]}
	for a: String in keys:
		if InputMap.has_action(a):
			continue
		InputMap.add_action(a)
		for k: Key in keys[a]:
			var ev := InputEventKey.new()
			ev.physical_keycode = k
			InputMap.action_add_event(a, ev)


func _load() -> void:
	data = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
	stage = data["stages"][stage_id]
	var fl: Array = stage.get("floor", [420, 580])
	floor_band = Vector2(fl[0], fl[1])


func _build() -> void:
	var back := ColorRect.new()
	back.color = Color.BLACK
	back.size = VIEW
	back.z_index = -100
	add_child(back)
	world = Node2D.new()
	add_child(world)
	var tex: Texture2D = load(String(stage["bg"]))
	var bg := TextureRect.new()
	bg.texture = tex
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	var sc := float(stage.get("bg_scale", 1.0))
	bg.size = Vector2(tex.get_width(), tex.get_height()) * sc
	bg.z_index = -1
	world.add_child(bg)
	stage_w = maxf(VIEW.x, bg.size.x)
	_build_hud()
	for i in 6:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_sfx_players.append(p)


func _build_hud() -> void:
	var hud := Control.new()
	hud.size = VIEW
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hud)
	_hud["root"] = hud
	# the hero: name, HP bar, silver
	var panel := Panel.new()
	panel.position = Vector2(16, 14)
	panel.size = Vector2(330, 74)
	panel.add_theme_stylebox_override("panel", _box(Color(0.08, 0.04, 0.12, 0.85), HP_COL))
	hud.add_child(panel)
	_hud["name"] = _text(panel, Vector2(12, 10), 14, data["hero"]["name"], Color(1, 0.85, 0.95))
	_hud["hp"] = _bar(panel, Vector2(12, 32), Vector2(306, 16), HP_COL)
	_hud["silver"] = _text(panel, Vector2(12, 54), 10, "SILVER x 0", COIN_COL)
	# the foe last hit: name and bar, top right
	var fp := Panel.new()
	fp.position = Vector2(VIEW.x - 346, 14)
	fp.size = Vector2(330, 52)
	fp.add_theme_stylebox_override("panel", _box(Color(0.1, 0.06, 0.02, 0.85), FOE_COL))
	fp.visible = false
	hud.add_child(fp)
	_hud["foe"] = fp
	_hud["foe_name"] = _text(fp, Vector2(12, 8), 12, "", Color(1, 0.92, 0.7))
	_hud["foe_hp"] = _bar(fp, Vector2(12, 28), Vector2(306, 12), FOE_COL)
	# combo counter, under the hero's panel
	var combo_l := _text(hud, Vector2(24, 100), 22, "", Color(1, 1, 0.5))
	combo_l.add_theme_constant_override("outline_size", 8)
	_hud["combo"] = combo_l
	# big centre text (FIGHT!, K.O.!, STAGE CLEAR!) and GO!
	var big := _text(hud, Vector2(0, 230), 44, "", Color.WHITE)
	big.size = Vector2(VIEW.x, 60)
	big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	big.add_theme_constant_override("outline_size", 14)
	_hud["big"] = big
	var small := _text(hud, Vector2(0, 300), 18, "", Color(1, 0.85, 0.95))
	small.size = Vector2(VIEW.x, 30)
	small.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	small.add_theme_constant_override("outline_size", 8)
	_hud["small"] = small
	var go := _text(hud, Vector2(VIEW.x - 200, 250), 34, "GO! >", Color(1, 1, 0.4))
	go.add_theme_constant_override("outline_size", 10)
	go.visible = false
	_hud["go"] = go


func _box(fill: Color, edge: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.border_color = edge
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(4)
	return sb


func _text(parent: Node, pos: Vector2, size: int, s: String, col: Color) -> Label:
	var l := Label.new()
	l.position = pos
	l.text = s
	l.add_theme_font_override("font", FONT)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 4)
	parent.add_child(l)
	return l


func _bar(parent: Node, pos: Vector2, size: Vector2, col: Color) -> ColorRect:
	var bg := ColorRect.new()
	bg.position = pos
	bg.size = size
	bg.color = Color(0.15, 0.1, 0.12)
	parent.add_child(bg)
	var lag := ColorRect.new()   # the chunk just lost, draining after the hit
	lag.size = size
	lag.color = Color(1, 1, 1, 0.8)
	bg.add_child(lag)
	var fill := ColorRect.new()
	fill.size = size
	fill.color = col
	bg.add_child(fill)
	bg.set_meta("fill", fill)
	bg.set_meta("lag", lag)
	return bg


func _set_bar(bar: ColorRect, v: int, m: int) -> void:
	var fill: ColorRect = bar.get_meta("fill")
	var lag: ColorRect = bar.get_meta("lag")
	var w := bar.size.x * clampf(float(v) / maxf(1.0, m), 0.0, 1.0)
	if w < fill.size.x:
		create_tween().tween_property(lag, "size:x", w, 0.5).set_delay(0.25)
	else:
		lag.size.x = w
	fill.size.x = w


## Start (or restart after a K.O.): the hero at full HP at the wave he was on, its foes cleared out.
func _reset_stage() -> void:
	for f in foes:
		f.queue_free()
	foes.clear()
	if hero == null:
		hero = FIGHTER.new()
		hero.setup("hero", data["hero"])
		world.add_child(hero)
		hero.gpos = Vector2(float(stage.get("start_x", 200)), (floor_band.x + floor_band.y) / 2.0)
		cam_x = 0.0
		cam_lo = 0.0
	hero.hp = hero.max_hp
	hero.h = 0.0
	hero.vh = 0.0
	hero.vel = Vector2.ZERO
	hero.set_state(&"idle")
	hero.anim(&"idle", true)
	hero.invuln = 1.0
	wave_on = false
	_set_cam_hi()
	_set_bar(_hud["hp"], hero.hp, hero.max_hp)
	(_hud["foe"] as Control).visible = false
	_place_all()


func _set_cam_hi() -> void:
	var waves: Array = stage["waves"]
	cam_hi = minf(float(waves[wave_i]["at"]), stage_w - VIEW.x) if wave_i < waves.size() else stage_w - VIEW.x


# ------------------------------------------------------------------ cards

## Scott Pilgrim style banner: the top line slides in, the big word slams, both go.
func _card(top: String, big: String) -> void:
	var b: Label = _hud["big"]
	var s: Label = _hud["small"]
	_sfx("card", -8.0)
	s.text = top
	b.text = ""
	s.position.x = -VIEW.x
	create_tween().tween_property(s, "position:x", 0.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await get_tree().create_timer(0.7).timeout
	b.text = big
	b.pivot_offset = b.size / 2.0
	b.scale = Vector2.ONE * 3.0
	create_tween().tween_property(b, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	shake = 0.25
	_sfx("heavy", -4.0)
	await get_tree().create_timer(1.3).timeout
	var tw := create_tween().set_parallel()
	tw.tween_property(b, "modulate:a", 0.0, 0.3)
	tw.tween_property(s, "modulate:a", 0.0, 0.3)
	await tw.finished
	b.text = ""
	s.text = ""
	b.modulate.a = 1.0
	s.modulate.a = 1.0


func _continue() -> void:
	var b: Label = _hud["big"]
	var s: Label = _hud["small"]
	b.text = "CONTINUE?"
	s.text = "PRESS  E"
	while not Input.is_action_just_pressed(&"confirm"):
		await get_tree().process_frame
	b.text = ""
	s.text = ""
	_reset_stage()


# ------------------------------------------------------------------ the loop

func _process(delta: float) -> void:
	_shake_step(delta)
	_go_blink(delta)
	if not running:
		_place_all()
		return
	if freeze > 0.0:
		freeze -= delta
		_sprites_speed(0.0)
		return
	_sprites_speed(1.0)
	_hero_step(delta)
	for f in foes.duplicate():
		_foe_step(f, delta)
	_coins_step(delta)
	_camera(delta)
	_waves()
	_place_all()
	_hud_step(delta)


func _place_all() -> void:
	var lo := cam_x + HERO_MARGIN
	var hi := cam_x + VIEW.x - HERO_MARGIN
	if hero != null:
		hero.step(0.0 if not running else get_process_delta_time(), floor_band, lo, hi)
	for f in foes:
		f.step(0.0 if not running else get_process_delta_time(), floor_band, cam_x - 200.0, cam_x + VIEW.x + 200.0)


func _sprites_speed(s: float) -> void:
	for f: FIGHTER in [hero] + foes:
		f.sprite.speed_scale = s


func _shake_step(delta: float) -> void:
	shake = maxf(0.0, shake - delta)
	var off := Vector2.ZERO
	if shake > 0.0:
		off = Vector2(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1)) * 14.0 * minf(1.0, shake * 4.0)
	if world != null:
		world.position = Vector2(-cam_x, 0) + off


func _go_blink(delta: float) -> void:
	var go: Label = _hud.get("go")
	if go == null:
		return
	var show := running and not wave_on and wave_i < (stage["waves"] as Array).size() and cam_x >= cam_hi - 1.0 and hero.gpos.x > cam_x + VIEW.x * 0.5
	show = show or (running and not wave_on and wave_i > 0 and wave_i < (stage["waves"] as Array).size() and cam_x < cam_hi - 1.0)
	_go_clock += delta
	go.visible = show and int(_go_clock * 3.0) % 2 == 0


func _camera(delta: float) -> void:
	if wave_on:
		return
	var want := clampf(hero.gpos.x - VIEW.x * 0.4, cam_lo, cam_hi)
	cam_x = move_toward(cam_x, want, maxf(260.0, absf(want - cam_x) * 4.0) * delta)
	cam_lo = maxf(cam_lo, cam_x)   # no walking back the way you came


func _waves() -> void:
	var waves: Array = stage["waves"]
	if not wave_on and wave_i < waves.size() and cam_x >= minf(float(waves[wave_i]["at"]), stage_w - VIEW.x) - 1.0:
		_start_wave(waves[wave_i])
	elif wave_on and foes.is_empty():
		wave_on = false
		wave_i += 1
		if wave_i >= waves.size():
			ended.emit(true)
			return
		_set_cam_hi()


func _start_wave(w: Dictionary) -> void:
	wave_on = true
	cam_lo = cam_x
	var n := 0
	for pair: Array in w["foes"]:
		var f: FIGHTER = FIGHTER.new()
		f.setup(String(pair[0]), data["foes"][String(pair[0])])
		var from := int(pair[1])
		f.gpos = Vector2(cam_x + (VIEW.x + 90.0 + n * 70.0 if from > 0 else -90.0 - n * 70.0),
			lerpf(floor_band.x + 20.0, floor_band.y - 20.0, _rng.randf()))
		f.side = from
		f.face(-from)
		f.cooldown = _rng.randf_range(0.6, 1.4)
		world.add_child(f)
		foes.append(f)
		n += 1
	if w.get("boss", false):
		_boss_banner(foes[0])


func _boss_banner(f: FIGHTER) -> void:
	var s: Label = _hud["small"]
	s.text = "BOSS:  " + f.display_name
	s.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_interval(1.6)
	tw.tween_property(s, "modulate:a", 0.0, 0.4)
	tw.tween_callback(func() -> void: s.text = ""; s.modulate.a = 1.0)


# ------------------------------------------------------------------ the hero

func _hero_step(delta: float) -> void:
	var hs: Dictionary = data["hero"]
	var spd := float(hs.get("speed", 300.0))
	var dir := Vector2(Input.get_axis(&"move_left", &"move_right"), Input.get_axis(&"move_up", &"crouch"))
	match hero.state:
		&"idle", &"walk":
			if dir.x != 0.0:
				hero.face(int(signf(dir.x)))
			hero.gpos += dir * Vector2(spd, spd * 0.55) * delta
			hero.set_state(&"walk" if dir != Vector2.ZERO else &"idle") if (dir != Vector2.ZERO) != (hero.state == &"walk") else null
			hero.anim(&"walk" if dir != Vector2.ZERO else &"idle")
			if Input.is_action_just_pressed(&"brawl_punch"):
				_hero_move(&"punch")
			elif Input.is_action_just_pressed(&"brawl_kick"):
				_hero_move(&"kick")
			elif Input.is_action_just_pressed(&"brawl_jump"):
				hero.set_state(&"air")
				hero.vh = 880.0
				hero.vel.x = dir.x * spd
				hero.move = {}
				hero.anim(&"jump", true)
				_sfx("whoosh", -14.0, 1.3)
		&"attack":
			var mv: Dictionary = hero.move
			if not hero.hit_done and hero.t >= float(mv["hit"]):
				hero.hit_done = true
				_hero_hits(mv)
			if Input.is_action_just_pressed(&"brawl_punch") and mv.has("next"):
				hero.queued = StringName(mv["next"])
			if hero.t >= float(mv["time"]):
				if hero.queued != &"":
					_hero_move(hero.queued)
				else:
					hero.set_state(&"idle")
					hero.anim(&"idle")
		&"air":
			hero.gpos.x += dir.x * spd * 0.2 * delta
			if hero.move.is_empty() and (Input.is_action_just_pressed(&"brawl_punch") or Input.is_action_just_pressed(&"brawl_kick")):
				hero.move = hs["moves"]["jump_kick"]
				hero.hit_done = false
				hero.anim(&"jump_kick", true)
				_sfx("whoosh", -10.0)
			if not hero.move.is_empty() and not hero.hit_done:
				if _hero_hits(hero.move):
					hero.hit_done = true
			if hero.on_floor() and hero.t > 0.1:
				hero.vel = Vector2.ZERO
				hero.set_state(&"idle")
				hero.anim(&"idle")
		&"hurt":
			if hero.t > 0.32:
				hero.set_state(&"idle")
				hero.anim(&"idle")
		&"down":
			if hero.on_floor() and hero.t > 1.0:
				if hero.hp <= 0:
					hero.set_state(&"dead")
					_ko()
				else:
					hero.set_state(&"getup")
					hero.anim(&"getup", true)
		&"getup":
			if hero.t > 0.5:
				hero.set_state(&"idle")
				hero.anim(&"idle")
				hero.invuln = 1.2


func _hero_move(n: StringName) -> void:
	var mv: Dictionary = data["hero"]["moves"][String(n)]
	hero.set_state(&"attack")
	hero.move = mv
	hero.move_name = n
	hero.hit_done = false
	hero.queued = &""
	hero.anim(n, true)
	_sfx("whoosh", -16.0, _rng.randf_range(1.1, 1.4))


## The hero's swing lands on every foe in reach. Returns whether anything was hit.
func _hero_hits(mv: Dictionary) -> bool:
	var any := false
	for f in foes:
		if _connects(hero, f, float(mv.get("reach", 100))):
			_hit_foe(f, mv)
			any = true
	return any


func _connects(a: FIGHTER, b: FIGHTER, reach: float) -> bool:
	if not b.alive() or b.invuln > 0.0 or b.state in [&"down", &"getup"]:
		return false
	var dx := (b.gpos.x - a.gpos.x) * a.facing
	return dx > -25.0 and dx < reach and absf(b.gpos.y - a.gpos.y) < LANE and absf(b.h - a.h) < 120.0


func _hit_foe(f: FIGHTER, mv: Dictionary) -> void:
	var dmg := int(mv.get("dmg", 4))
	hits_landed += 1
	f.hp = maxi(0, f.hp - dmg)
	f.flash()
	f.face(-hero.facing)
	f.tell(false)
	combo += 1
	combo_clock = 1.4
	var heavy := bool(mv.get("knockdown", false)) or mv.has("push")
	freeze = 0.09 if heavy else 0.05
	shake = maxf(shake, 0.15 if heavy else 0.06)
	_sfx("heavy" if heavy else "punch", -6.0, _rng.randf_range(0.9, 1.15))
	_spark(f, heavy)
	_float(f, str(dmg), Color(1, 1, 0.6))
	_show_foe(f)
	var armor := int(f.spec.get("armor", 0))
	if f.hp <= 0 or mv.get("knockdown", false):
		_knock(f, hero.facing, 620.0 if f.hp <= 0 else 520.0)
	elif armor > 0:
		# a boss shrugs off most jabs: only every armor-th hit staggers him
		f.hits_taken += 1
		if f.hits_taken % armor == 0:
			_stagger(f, mv)
	else:
		_stagger(f, mv)


func _stagger(f: FIGHTER, mv: Dictionary) -> void:
	f.set_state(&"hurt")
	f.anim(&"hurt", true)
	f.vel.x = hero.facing * float(mv.get("push", 70.0))


func _knock(f: FIGHTER, dir: int, up: float) -> void:
	f.set_state(&"down")
	f.anim(&"down", true)
	f.vh = up
	f.h = maxf(f.h, 1.0)
	f.vel = Vector2(dir * 300.0, 0)
	f.tell(false)


# ------------------------------------------------------------------ foes

func _swingers() -> int:
	var n := 0
	for f in foes:
		if f.state == &"attack":
			n += 1
	return n


func _foe_step(f: FIGHTER, delta: float) -> void:
	var sp: Dictionary = f.spec
	var reach := float(sp.get("reach", 80))
	match f.state:
		&"idle", &"walk":
			var hero_ok := hero.alive() and hero.state != &"down"
			var dx := hero.gpos.x - f.gpos.x
			var dy := hero.gpos.y - f.gpos.y
			f.face(int(signf(dx)) if absf(dx) > 4.0 else f.facing)
			if absf(dx) > 30.0:
				f.side = -int(signf(dx))
			var spot := hero.gpos + Vector2(f.side * reach * 0.8, 0)
			if not hero_ok:
				spot = hero.gpos + Vector2(f.side * reach * 2.2, 0)   # back off while he's down
			var to := spot - f.gpos
			var lined := absf(dy) < LANE * 0.7 and absf(dx) < reach and absf(dx) > 20.0
			if hero_ok and lined and f.cooldown <= 0.0 and _swingers() < MAX_SWINGERS:
				_foe_swing(f)
			elif to.length() > 10.0:
				var spd := float(sp.get("speed", 140.0))
				f.gpos += to.normalized() * Vector2(spd, spd * 0.6) * delta
				f.state = &"walk"
				f.anim(&"walk")
			else:
				f.state = &"idle"
				f.anim(&"idle")
		&"attack":
			var mv: Dictionary = f.move
			var wind := float(mv["windup"])
			if f.t < wind:
				f.tell(int(f.t * 12.0) % 2 == 0)   # the red tell, blinking
			elif not f.hit_done:
				if f.sprite.animation != StringName(mv["anim"]) or f.t - delta < wind:
					f.tell(false)
					f.anim(StringName(mv["anim"]), true)
					_sfx("whoosh", -12.0, 0.8)
				if f.t >= wind + float(mv["hit_at"]):
					f.hit_done = true
					_foe_lands(f, mv)
			elif f.t >= wind + float(mv["hit_at"]) + 0.35:
				f.set_state(&"idle")
				f.anim(&"idle")
				var cd: Array = sp.get("cooldown", [1.0, 2.0])
				f.cooldown = _rng.randf_range(cd[0], cd[1])
		&"hurt":
			if f.t > 0.35:
				f.set_state(&"idle")
				f.anim(&"idle")
		&"down":
			if f.on_floor() and f.t > 0.85:
				if f.hp <= 0:
					_foe_dies(f)
				else:
					f.set_state(&"getup")
					f.anim(&"getup", true)
		&"getup":
			if f.t > 0.45:
				f.set_state(&"idle")
				f.anim(&"idle")
				f.invuln = 0.4
				f.cooldown = maxf(f.cooldown, 0.5)


## A foe winds up (red tell) and swings. Titan slams every few swings: bigger reach, knocks down.
func _foe_swing(f: FIGHTER) -> void:
	var sp: Dictionary = f.spec
	f.attacks += 1
	var anim := &"punch"
	var dmg := int(sp.get("dmg", 6))
	var reach := float(sp.get("reach", 80))
	var hit_frame := int(sp.get("hit_frame", 2))
	var knock := false
	var slam: Dictionary = sp.get("slam", {})
	if not slam.is_empty() and f.attacks % int(slam.get("every", 3)) == 0:
		anim = &"slam"
		dmg = int(slam.get("dmg", dmg))
		reach = float(slam.get("reach", reach))
		hit_frame = int(slam.get("hit_frame", hit_frame))
		knock = true
	var fps := 10.0
	var frames := f.sprite.sprite_frames
	var shown := anim if frames.has_animation(anim) else &"punch"
	if frames.has_animation(shown):
		fps = frames.get_animation_speed(shown)
	f.move = {"anim": anim, "dmg": dmg, "reach": reach, "knock": knock, "slam": anim == &"slam",
		"windup": float(sp.get("windup", 0.45)) * (1.4 if knock else 1.0), "hit_at": hit_frame / fps}
	f.hit_done = false
	f.set_state(&"attack")
	f.anim(&"idle")


func _foe_lands(f: FIGHTER, mv: Dictionary) -> void:
	if mv.get("slam", false):
		shake = 0.35
		_sfx("slam", -4.0)
		_dust(f)
	if not _connects(f, hero, float(mv["reach"])) and not (mv.get("slam", false) and _slam_reaches(f, float(mv["reach"]))):
		return
	if hero.state in [&"down", &"getup", &"dead"] or hero.invuln > 0.0:
		return
	hero.hp = maxi(0, hero.hp - int(mv["dmg"]))
	hero.flash(Color(3, 0.6, 0.6))
	combo = 0
	_sfx("heavy", -5.0, 0.8)
	_spark(hero, mv["knock"])
	_set_bar(_hud["hp"], hero.hp, hero.max_hp)
	freeze = 0.07
	shake = maxf(shake, 0.12)
	hero.hits_taken += 1
	hero.hits_clock = 1.0
	hero.move = {}
	if hero.hp <= 0 or mv["knock"] or hero.hits_taken >= 3:
		hero.hits_taken = 0
		hero.set_state(&"down")
		hero.anim(&"down", true)
		hero.vh = 480.0
		hero.h = maxf(hero.h, 1.0)
		hero.vel = Vector2(f.facing * 280.0, 0)
	else:
		hero.set_state(&"hurt")
		hero.anim(&"hurt", true)
		hero.vel.x = f.facing * 90.0


## A slam's shockwave: anyone on the floor near him, either side.
func _slam_reaches(f: FIGHTER, reach: float) -> bool:
	return hero.on_floor() and absf(hero.gpos.x - f.gpos.x) < reach and absf(hero.gpos.y - f.gpos.y) < LANE * 2.0


func _foe_dies(f: FIGHTER) -> void:
	f.set_state(&"dead")
	var c: Array = f.spec.get("coins", [1, 1])
	var n := _rng.randi_range(int(c[0]), int(c[1]))
	for i in n:
		_drop_coin(f.gpos)
	if f.spec.get("boss", false):
		_sfx("ko", -4.0)
		var b: Label = _hud["big"]
		b.text = "K.O.!"
		get_tree().create_timer(1.4).timeout.connect(func() -> void: if b.text == "K.O.!": b.text = "")
	foes.erase(f)
	var tw := create_tween()
	for i in 6:
		tw.tween_property(f, "modulate:a", 0.2, 0.06)
		tw.tween_property(f, "modulate:a", 1.0, 0.06)
	tw.tween_callback(f.queue_free)
	if _foe_shown == f:
		_foe_bar_clock = minf(_foe_bar_clock, 0.8)


func _ko() -> void:
	var b: Label = _hud["big"]
	b.text = "K.O."
	_sfx("ko", -4.0)
	await get_tree().create_timer(1.6).timeout
	b.text = ""
	ended.emit(false)


# ------------------------------------------------------------------ coins, effects, HUD

func _drop_coin(at: Vector2) -> void:
	var n := Node2D.new()
	n.draw.connect(func() -> void:
		n.draw_circle(Vector2.ZERO, 9.0, Color(0.25, 0.25, 0.3))
		n.draw_circle(Vector2.ZERO, 7.0, COIN_COL)
		n.draw_rect(Rect2(-2, -4, 3, 8), Color(1, 1, 1)))
	world.add_child(n)
	coins.append({"node": n, "g": at + Vector2(0, _rng.randf_range(-12, 12)), "h": 60.0,
		"vh": _rng.randf_range(350, 560), "vx": _rng.randf_range(-150, 150), "age": 0.0})


func _coins_step(delta: float) -> void:
	for c in coins.duplicate():
		var n: Node2D = c["node"]
		c["age"] += delta
		c["vh"] -= 1800.0 * delta
		c["h"] += c["vh"] * delta
		c["g"].x += c["vx"] * delta
		if c["h"] <= 0.0:
			c["h"] = 0.0
			c["vh"] = -c["vh"] * 0.45 if absf(c["vh"]) > 120.0 else 0.0
			c["vx"] *= 0.6
		n.position = Vector2(c["g"].x, c["g"].y - c["h"] - 8.0)
		n.z_index = int(c["g"].y)
		n.scale.x = absf(cos(c["age"] * 6.0))   # spinning
		var near := absf(hero.gpos.x - c["g"].x) < 50.0 and absf(hero.gpos.y - c["g"].y) < 34.0
		if c["age"] > 0.5 and near:
			coins.erase(c)
			n.queue_free()
			coins_got += 1
			_sfx("coin", -10.0, 1.6)
			(_hud["silver"] as Label).text = "SILVER x %d" % coins_got


func _spark(f: FIGHTER, big: bool) -> void:
	var p := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in 16:
		var r := (34.0 if big else 22.0) * (1.0 if i % 2 == 0 else 0.35)
		var a := TAU * i / 16.0
		pts.append(Vector2(cos(a), sin(a)) * r)
	p.polygon = pts
	p.color = Color(1, 1, 0.75)
	p.position = f.position + Vector2(-f.facing * 10.0, -110.0)
	p.z_index = 4000
	p.rotation = _rng.randf() * TAU
	world.add_child(p)
	var tw := create_tween().set_parallel()
	tw.tween_property(p, "scale", Vector2.ONE * 1.6, 0.14)
	tw.tween_property(p, "modulate:a", 0.0, 0.14)
	tw.chain().tween_callback(p.queue_free)


func _dust(f: FIGHTER) -> void:
	for i in 10:
		var d := Polygon2D.new()
		d.polygon = PackedVector2Array([Vector2(-8, 0), Vector2(0, -8), Vector2(8, 0), Vector2(0, 6)])
		d.color = Color(0.8, 0.75, 0.65, 0.9)
		d.position = Vector2(f.gpos.x + f.facing * 60.0, f.gpos.y)
		d.z_index = int(f.gpos.y) + 1
		world.add_child(d)
		var to := d.position + Vector2(_rng.randf_range(-120, 120), _rng.randf_range(-40, 4))
		var tw := create_tween().set_parallel()
		tw.tween_property(d, "position", to, 0.4)
		tw.tween_property(d, "modulate:a", 0.0, 0.4)
		tw.chain().tween_callback(d.queue_free)


func _float(f: FIGHTER, s: String, col: Color) -> void:
	var l := _text(world, f.position + Vector2(-30, -200), 16, s, col)
	l.z_index = 4001
	var tw := create_tween().set_parallel()
	tw.tween_property(l, "position:y", l.position.y - 46.0, 0.6)
	tw.tween_property(l, "modulate:a", 0.0, 0.6).set_delay(0.25)
	tw.chain().tween_callback(l.queue_free)


func _show_foe(f: FIGHTER) -> void:
	_foe_shown = f
	_foe_bar_clock = 3.0
	(_hud["foe"] as Control).visible = true
	(_hud["foe_name"] as Label).text = f.display_name
	_set_bar(_hud["foe_hp"], f.hp, f.max_hp)


func _hud_step(delta: float) -> void:
	combo_clock = maxf(0.0, combo_clock - delta)
	if combo_clock == 0.0:
		combo = 0
	var cl: Label = _hud["combo"]
	cl.text = "%d HITS!" % combo if combo >= 2 else ""
	_foe_bar_clock = maxf(0.0, _foe_bar_clock - delta)
	var boss_up := false
	for f in foes:
		if f.spec.get("boss", false):
			boss_up = true
			if _foe_shown != f and _foe_bar_clock == 0.0:
				_show_foe(f)
	if _foe_bar_clock == 0.0 and not boss_up:
		(_hud["foe"] as Control).visible = false


func _sfx(key: String, db := -8.0, pitch := 1.0) -> void:
	var path: String = SFX.get(key, "")
	if path == "" or not ResourceLoader.exists(path):
		return
	for p in _sfx_players:
		if not p.playing:
			p.stream = load(path)
			p.volume_db = db
			p.pitch_scale = pitch
			p.play()
			return
