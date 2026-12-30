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
const TALK_BOX := preload("res://scripts/ui/talk_box.gd")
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
var _to_exit := false      # every wave's beaten and the stage has an "exit": walk into it
var _elev: Node2D = null   # the stage's elevator (stage "exit")
var _elev_doors: Array[Node] = []
var _drop := 0.0           # the picture sliding up while the elevator goes down
var _hud := {}
var _foe_shown: FIGHTER = null
var _foe_bar_clock := 0.0
var _go_clock := 0.0
var _cast := {}               # the running scene's cast (brawler.json stage "cast")
var _lvl: Node = null          # the level, for its talk box (the comic intro and the outro)
var _intro_spec := {}
var _girl: AnimatedSprite2D = null
var _boss_at := Vector2.ZERO   # where Titan went to confetti
var _shattering := 0           # confetti bursts still falling
var _outro_done := false
var _in_outro := false         # the outro talk: waves and the camera hold
var _scenes_run := {}          # stage ids whose "scene" has played
var _actors := {}              # scene actors by id (AnimatedSprite2D)
var _dark: ColorRect = null    # the scene's fade to black
var _ink: Node2D = null        # pools and splats on the floor
var _sfx_players: Array[AudioStreamPlayer] = []
var _rng := RandomNumberGenerator.new()
var _recent: Array[StringName] = []   # the hero's last moves that landed, newest last (stale moves)
var _jump_id := 0                     # counts jumps, so each foe rolls its anti-air once per jump
const RULES_DEFAULT := {
	"wakeup_guard": 1.0, "wakeup_swing_windup": 0.2, "land_lag": 0.3, "air_hit_height": 200.0,
	"anti_air": 0.55, "anti_air_windup": 0.12,
	"commit": 0.2,
	"health_packs": {"below": 0.75, "chance_min": 0.3, "chance_max": 0.75, "heal": 0.15}, "stale_window": 5, "stale_step": 0.2, "stale_min": 0.4,
	"stale_knock": 2, "boss_poise": 6, "heavy_poise": 3,
}


## The fight rules (brawler.json "rules", falling back to RULES_DEFAULT).
func _rule(k: String) -> Variant:
	return (data.get("rules", {}) as Dictionary).get(k, RULES_DEFAULT[k])


## Runs the stage over host until it's cleared. Returns true (there's no losing for good: a K.O.
## offers CONTINUE). The silver picked up goes in the bag.
func _exit_tree() -> void:
	TALK_BOX.face_swap = {}


func play(host: Node, id: String) -> bool:
	stage_id = id
	_host = host
	layer = 40
	if get_parent() == null:
		host.add_child(self)
	# in the side scroller Martin talks with his Masked Minion face (tools/build_mm_portrait.py)
	TALK_BOX.face_swap = {"martin": "martin_mm"}
	# the level, for its talk box (the comic intro, the outro and the story scenes)
	if host.get("level") != null:
		_lvl = host.get("level")
	elif host.has_method("say_lines"):
		_lvl = host
	_inputs()
	_load()
	_build()
	_reset_stage()
	hero.invuln = 0.0   # no blinking at the start, only after a CONTINUE
	if stage.has("intro"):
		await _comic_intro(host, stage["intro"])
	else:
		await _card("STAGE  -  " + String(stage.get("name", id)), "FIGHT!")
	while true:
		running = true
		var won: bool = await ended
		running = false
		if won and _to_exit:
			# the elevator: down to the next stage, and it keeps going (Martín: the chapter is all
			# side scroller)
			await _ride_elevator()
			continue
		if won:
			break
		await _continue()
	hero.set_state(&"idle")
	hero.anim(&"win", true)
	if not hero.visible:
		_cards_only(true)   # a scene ended out of costume (the bus): just the card
	var endc: Array = stage.get("end_card", ["STAGE CLEAR!", "SILVER  x %d" % coins_got])
	await _card(String(endc[0]), String(endc[1]))
	if coins_got > 0:
		RPG.add_item("Silver", coins_got)
	if stage.get("chapter_end", false):
		# the end of what's written so far: no dropping back into the Goodwill battle's victory
		# screen; the card holds, then it fades out to the main menu
		await get_tree().create_timer(2.5).timeout
		_brawl_music_fade()
		Game.change_scene(Game.MAIN_MENU, 1.6, 0.6)
		await get_tree().create_timer(3600.0).timeout   # the scene change frees all of this first
	return true


var _host: Node = null
func _brawl_music_fade() -> bool:
	var p: Node = _host.get("_brawl_player") if _host != null else null
	if p is AudioStreamPlayer:
		create_tween().tween_property(p, "volume_db", -60.0, 1.5)
		return true
	return false


# ------------------------------------------------------------------ setup

## The brawler's buttons, added once to whatever the project's input map has.
## U (punch) works like E in the talk too, so you never have to change hands (Martín): a punch
## press while the talk box is up is passed on as interact.
func _input(event: InputEvent) -> void:
	if not event.is_action_pressed(&"brawl_punch") or event.is_echo():
		return
	var tb: Node = _lvl.get("_talk_box") if _lvl != null else null
	if tb == null or not bool(tb.get("is_open")):
		return
	for down in [true, false]:
		var e := InputEventAction.new()
		e.action = &"interact"
		e.pressed = down
		Input.parse_input_event(e)
	get_viewport().set_input_as_handled()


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
	_build_elevator()
	_build_hud()
	for i in 6:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_sfx_players.append(p)


func _build_hud() -> void:
	var hud := Control.new()
	hud.size = VIEW
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Martín 2026-12-30: the titles (STAGE - ..., GO!, K.O.!) went behind the elevator: the world's
	# things are drawn by their y (z 400-600) and the car's front at 2000, the HUD sat at 0. Over all of it.
	hud.z_index = 4050
	hud.z_as_relative = false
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
		if f.has_meta("intro_boss"):
			continue   # the intro's Titan stays where he is, back to full HP
		f.queue_free()
	foes = foes.filter(func(f: FIGHTER) -> bool: return f.has_meta("intro_boss"))
	for f in foes:
		f.hp = f.max_hp
		f.set_state(&"idle")
		f.anim(&"idle", true)
	if hero == null:
		hero = FIGHTER.new()
		hero.setup("hero", data["hero"])
		world.add_child(hero)
		if RPG.has_flag(BANDAGED_FLAG):
			_bandage()
		# "cam_start": the stage opens that far in (the Titan fight is deep in the store, where it
		# happened, not back at the front windows); "start_x" is then from the screen's left edge
		var c0 := float(stage.get("cam_start", 0.0))
		hero.gpos = Vector2(c0 + float(stage.get("start_x", 200)), (floor_band.x + floor_band.y) / 2.0)
		cam_x = c0
		cam_lo = c0
	hero.hp = hero.max_hp
	hero.h = 0.0
	hero.vh = 0.0
	hero.vel = Vector2.ZERO
	hero.set_state(&"idle")
	hero.anim(&"idle", true)
	hero.invuln = 1.0
	wave_on = not foes.is_empty()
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
	_party_step(delta)
	_furs_step(delta)
	_scroll_step(delta)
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
	_exit_check()
	_separate()
	_place_all()
	_hud_step(delta)


func _place_all() -> void:
	var lo := cam_x + HERO_MARGIN
	var hi := cam_x + VIEW.x - HERO_MARGIN
	if hero != null:
		hero.step(0.0 if not running else get_process_delta_time(), floor_band, lo, hi)
	# in a fight the screen's edges are walls for everyone (Martín: Titan was knocked out past them);
	# foes walking in from off screen are let in first
	for f in foes:
		var flo := cam_x - 200.0
		var fhi := cam_x + VIEW.x + 200.0
		if wave_on:
			if f.gpos.x >= cam_x + HERO_MARGIN and f.gpos.x <= cam_x + VIEW.x - HERO_MARGIN:
				f.set_meta("inside", true)
			if f.has_meta("inside"):
				# far enough in that the whole of a big one (Titan) stays on screen
				var half := float(f.spec.get("drawn_height", 150.0)) * 0.42
				flo = cam_x + maxf(HERO_MARGIN, half)
				fhi = cam_x + VIEW.x - maxf(HERO_MARGIN, half)
		f.step(0.0 if not running else get_process_delta_time(), floor_band, flo, fhi)


## Nobody stands inside anybody (Martín: clipping): on the same strip of floor, a foe and Martin are
## pushed apart to their bodies' width, and so are two foes. Whoever's against a wall doesn't move.
func _separate() -> void:
	if hero == null or not hero.alive():
		return
	var lo := cam_x + HERO_MARGIN
	var hi := cam_x + VIEW.x - HERO_MARGIN
	for f in foes:
		if f.has_meta("cutout") or f.state in [&"down", &"dead", &"charge"] or not f.on_floor():
			continue
		var w := float(f.spec.get("body", float(f.spec.get("drawn_height", 150.0)) * 0.24))
		if hero.state not in [&"down", &"dead"] and hero.on_floor():
			_push_apart(hero, f, w + 34.0, lo, hi)
		for g in foes:
			if g == f or g.has_meta("cutout") or g.state in [&"down", &"dead"]:
				continue
			if g.get_instance_id() < f.get_instance_id():
				_push_apart(g, f, 48.0, lo, hi)


func _push_apart(a: FIGHTER, b: FIGHTER, sep: float, lo: float, hi: float) -> void:
	var dy := absf(a.gpos.y - b.gpos.y)
	var dx := b.gpos.x - a.gpos.x
	if dy > LANE * 0.8 or absf(dx) >= sep:
		return
	var dir := signf(dx) if absf(dx) > 0.5 else float(b.facing * -1 if b.facing != 0 else 1)
	var over := (sep - absf(dx)) * 0.4   # eased out over a few frames, no snapping
	# b gives way first; what b can't (a wall), a does
	var bx := clampf(b.gpos.x + dir * over, lo, hi)
	var left := over - absf(bx - b.gpos.x)
	b.gpos.x = bx
	if left > 0.0:
		a.gpos.x = clampf(a.gpos.x - dir * left, lo, hi)


func _sprites_speed(s: float) -> void:
	for f: FIGHTER in [hero] + foes:
		f.sprite.speed_scale = s


func _shake_step(delta: float) -> void:
	shake = maxf(0.0, shake - delta)
	var off := Vector2.ZERO
	if shake > 0.0:
		off = Vector2(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1)) * 14.0 * minf(1.0, shake * 4.0)
	if world != null:
		world.position = Vector2(-cam_x, _drop) + off


func _go_blink(delta: float) -> void:
	var go: Label = _hud.get("go")
	if go == null:
		return
	var show := running and not wave_on and wave_i < (stage["waves"] as Array).size() and cam_x >= cam_hi - 1.0 and hero.gpos.x > cam_x + VIEW.x * 0.5
	show = show or (running and not wave_on and wave_i > 0 and wave_i < (stage["waves"] as Array).size() and cam_x < cam_hi - 1.0)
	show = show or (running and _to_exit and hero.gpos.x < _exit_x() - 200.0)
	_go_clock += delta
	go.visible = show and int(_go_clock * 3.0) % 2 == 0


func _camera(delta: float) -> void:
	if wave_on:
		return
	var want := clampf(hero.gpos.x - VIEW.x * 0.4, cam_lo, cam_hi)
	cam_x = move_toward(cam_x, want, maxf(260.0, absf(want - cam_x) * 4.0) * delta)
	cam_lo = maxf(cam_lo, cam_x)   # no walking back the way you came


func _waves() -> void:
	if _in_outro:
		return
	var waves: Array = stage["waves"]
	if not wave_on and wave_i < waves.size() and cam_x >= minf(float(waves[wave_i]["at"]), stage_w - VIEW.x) - 1.0:
		_start_wave(waves[wave_i])
	elif wave_on and foes.is_empty():
		wave_on = false
		wave_i += 1
		if wave_i >= waves.size():
			if stage.has("scene") and not _scenes_run.has(stage_id):
				_scenes_run[stage_id] = true
				_in_outro = true
				wave_on = true
				_run_scene(stage["scene"])
				return
			if _intro_spec.has("outro") and not _outro_done:
				_outro_done = true
				_in_outro = true
				wave_on = true        # the camera holds while they talk
				_outro()
				return
			if stage.has("exit"):
				_to_exit = true      # GO! on to the elevator; _exit_check ends the stage there
				cam_hi = stage_w - VIEW.x
				return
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
				_jump_id += 1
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
				hero.move_name = &"jump_kick"
				hero.hit_done = false
				hero.anim(&"jump_kick", true)
				_sfx("whoosh", -10.0)
			if not hero.move.is_empty() and not hero.hit_done:
				if _hero_hits(hero.move):
					hero.hit_done = true
			if hero.on_floor() and hero.t > 0.1:
				hero.vel = Vector2.ZERO
				if hero.move.is_empty():
					hero.set_state(&"idle")
					hero.anim(&"idle")
				else:
					# a jump kick lands heavy: a beat on the floor before he can move or swing again,
					# open to a hit (no more free jump kicks one after another)
					hero.move = {}
					hero.set_state(&"land")
					hero.anim(&"jump", true)   # the jump's crouch frame, held
					hero.sprite.pause()
					hero.sprite.frame = 0
					_dust(hero)
		&"land":
			if hero.t >= float(_rule("land_lag")):
				hero.sprite.play()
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
	var stale := _stale_count(hero.move_name)
	for f in foes:
		if _connects(hero, f, float(mv.get("reach", 100))):
			_hit_foe(f, mv, stale)
			any = true
	if any:
		_recent.append(hero.move_name)
		while _recent.size() > int(_rule("stale_window")):
			_recent.pop_front()
	return any


## How many of the hero's last few landed moves were this one. A punch combo counts as one move
## (punch, punch2 and punch3 are different names), so mixing it up is what stays strong.
func _stale_count(n: StringName) -> int:
	var c := 0
	for m in _recent:
		if m == n:
			c += 1
	return c


## max_h: how far apart in height still connects. Foes reach higher (_rule "air_hit_height") so a
## jumping hero can be swatted out of the air.
func _connects(a: FIGHTER, b: FIGHTER, reach: float, max_h := 120.0) -> bool:
	if not b.alive() or b.invuln > 0.0 or b.state in [&"down", &"getup"]:
		return false
	var dx := (b.gpos.x - a.gpos.x) * a.facing
	# reach is tuned on goon-sized bodies (half-width 40): a bigger body (Titan, Mickey Lu) is hit
	# wherever it's drawn, so add the extra width, and a little extra depth for the broad ones
	var extra := maxf(0.0, b.half_w - 40.0) if b != hero else 0.0
	# foes swinging at Martin: a bit more depth, so a punch that's drawn over him lands (Martín: the
	# bulb bots' punches went through him)
	var lane := LANE + extra * 0.3 + (8.0 if b == hero else 0.0)
	return dx > -25.0 - extra and dx < reach + extra and absf(b.gpos.y - a.gpos.y) < lane \
			and absf(b.h - a.h) < max_h


func _hit_foe(f: FIGHTER, mv: Dictionary, stale := 0) -> void:
	var dmg := int(mv.get("dmg", 4))
	# the same move over and over wears out: less damage each repeat, and a knockdown move used
	# again and again stops knocking down (Martín: spamming jump kicks kept them on the floor)
	var mult := maxf(float(_rule("stale_min")), 1.0 - float(_rule("stale_step")) * stale)
	dmg = maxi(1, int(round(dmg * mult)))
	var knocks := bool(mv.get("knockdown", false)) and stale < int(_rule("stale_knock"))
	var guarded := float(f.get_meta("guard", 0.0)) > 0.0
	hits_landed += 1
	if f.has_meta("cutout"):
		# the intro: Titan's still a drawing. The hit lands (it WORKS) but nothing else happens.
		var c: Sprite2D = f.get_meta("cutout")
		c.self_modulate = Color(4, 4, 4)
		create_tween().tween_property(c, "self_modulate", Color.WHITE, 0.16)
		freeze = 0.06
		shake = maxf(shake, 0.1)
		_sfx("punch", -6.0, _rng.randf_range(0.9, 1.15))
		_spark(f, false)
		_float(f, str(dmg), Color(1, 1, 0.6))
		f.set_meta("cutout_hits", int(f.get_meta("cutout_hits", 0)) + 1)
		return
	if f.state == &"flex":
		dmg = int(ceil(dmg * 1.5))   # caught showing off: he takes more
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
	_float(f, str(dmg), Color(1, 1, 0.6) if stale == 0 else Color(0.7, 0.7, 0.7))
	_show_foe(f)
	var armor := int(f.spec.get("armor", 0))
	if f.hp <= 0:
		_knock(f, hero.facing, 620.0)
	elif guarded:
		# just got up: braced, the hit hurts but doesn't move him, and he swings back
		f.flash(Color(1.6, 1.6, 3.0))
		if f.state in [&"idle", &"walk"] and f.cooldown <= 0.0 and not f.spec.has("moveset"):
			_foe_swing(f, float(_rule("wakeup_swing_windup")))
	elif armor > 0 and f.state != &"flex":
		# a boss shrugs off most hits: every armor-th staggers him, and only a build-up of heavy
		# hits (poise) puts him on the floor; a jump kick alone doesn't
		f.hits_taken += 1
		var poise := int(f.get_meta("poise", 0)) + (int(_rule("heavy_poise")) if knocks else 1)
		if poise >= int(_rule("boss_poise")):
			f.set_meta("poise", 0)
			_knock(f, hero.facing, 520.0)
		else:
			f.set_meta("poise", poise)
			if f.hits_taken % armor == 0:
				_stagger(f, mv)
	elif knocks:
		_knock(f, hero.facing, 520.0)
	elif f.state == &"attack" and not f.move.is_empty() and f.t >= float(f.move.get("windup", 0.4)) * float(_rule("commit")):
		# once he's into his wind-up (rules "commit") he's committed: a jab hurts but doesn't stop the swing
		# (Martín: the bulb bots never hit him, every punch of his cancelled theirs)
		f.flash(Color(3, 2.2, 2.2))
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
	if f.has_meta("cutout"):
		return   # a drawing doesn't do anything
	if f.state in [&"charge", &"flex", &"move", &"laser"]:
		_boss_move_step(f, delta)
		return
	var sp: Dictionary = f.spec
	var reach := float(sp.get("reach", 80))
	if f.has_meta("guard"):
		f.set_meta("guard", maxf(0.0, float(f.get_meta("guard")) - delta))
	match f.state:
		&"idle", &"walk":
			var hero_ok := hero.alive() and hero.state != &"down"
			# anti-air: a hero jumping in at him gets swatted out of the air (one roll per jump)
			if hero.state == &"air" and hero_ok and not sp.has("moveset") and f.cooldown <= 0.0 \
					and int(f.get_meta("aa_jump", -1)) != _jump_id and _swingers() < MAX_SWINGERS:
				var adx := absf(hero.gpos.x - f.gpos.x)
				if adx < reach + 90.0 and absf(hero.gpos.y - f.gpos.y) < LANE * 1.5 \
						and signf(f.gpos.x - hero.gpos.x) == float(hero.facing):
					f.set_meta("aa_jump", _jump_id)
					if _rng.randf() < float(_rule("anti_air")):
						f.face(int(signf(hero.gpos.x - f.gpos.x)))
						_foe_swing(f, float(_rule("anti_air_windup")))
						return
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
			if hero_ok and f.spec.has("moveset") and f.cooldown <= 0.0 and (lined or absf(dx) > 330.0 or _rng.randf() < 0.004):
				_boss_pick(f)
			elif hero_ok and lined and f.cooldown <= 0.0 and _swingers() < MAX_SWINGERS:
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
				# back on his feet braced (_rule "wakeup_guard" s): hits hurt but don't stagger or
				# floor him, and if Martin's right there he swings straight back
				f.invuln = 0.12
				f.set_meta("guard", float(_rule("wakeup_guard")))
				f.cooldown = 0.0
				var close := absf(hero.gpos.x - f.gpos.x) < reach + 40.0 and absf(hero.gpos.y - f.gpos.y) < LANE * 1.5
				if close and hero.alive() and hero.state != &"down" and _swingers() < MAX_SWINGERS:
					f.face(int(signf(hero.gpos.x - f.gpos.x)))
					_foe_swing(f, float(_rule("wakeup_swing_windup")))


## A foe winds up (red tell) and swings. Titan slams every few swings: bigger reach, knocks down.
func _foe_swing(f: FIGHTER, windup := -1.0) -> void:
	var sp: Dictionary = f.spec
	if sp.has("moveset"):
		_boss_pick(f)
		return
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
		"windup": windup if windup >= 0.0 else float(sp.get("windup", 0.45)) * (1.4 if knock else 1.0), "hit_at": hit_frame / fps}
	f.hit_done = false
	f.set_state(&"attack")
	f.anim(&"idle")


func _foe_lands(f: FIGHTER, mv: Dictionary) -> void:
	if mv.get("slam", false):
		shake = 0.35
		_sfx("slam", -4.0)
		_dust(f)
	if not _connects(f, hero, float(mv["reach"]), float(_rule("air_hit_height"))) and not (mv.get("slam", false) and _slam_reaches(f, float(mv["reach"]))):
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
	if hero.hp <= 0 or mv["knock"] or hero.hits_taken >= 3 or not hero.on_floor():   # swatted out of the air: down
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
		_drop_coin(f.gpos, _rng.randf() < _pack_chance())
	if f.spec.get("boss", false):
		if not f.has_meta("drawing"):
			_sfx("ko", -4.0)   # a drawing just pops, no sting (Martín)
		var b: Label = _hud["big"]
		b.text = "K.O.!"
		get_tree().create_timer(1.4).timeout.connect(func() -> void: if b.text == "K.O.!": b.text = "")
	foes.erase(f)
	if f.has_meta("drawing"):
		_confetti_death(f)
		if _foe_shown == f:
			_foe_bar_clock = minf(_foe_bar_clock, 0.8)
		return
	var tw := create_tween()
	for i in 6:
		tw.tween_property(f, "modulate:a", 0.2, 0.06)
		tw.tween_property(f, "modulate:a", 1.0, 0.06)
	tw.tween_callback(f.queue_free)
	if _foe_shown == f:
		_foe_bar_clock = minf(_foe_bar_clock, 0.8)


## Titan beaten (Martín, 2026-12-28): he pops back into the flat drawing he started as, holds a
## beat, then tears into paper confetti that flutters down and fades, with a few coloured bits.
func _confetti_death(f: FIGHTER) -> void:
	var tex: Texture2D = load(String(f.get_meta("drawing")))
	var sc: float = float(f.get_meta("drawing_scale", 1.0))
	_shattering += 1
	_boss_at = f.position
	await get_tree().create_timer(0.35).timeout
	if not is_instance_valid(f):
		_shattering -= 1
		return
	f.sprite.visible = false
	f.set_meta("hide_sprite", true)
	var cut := Sprite2D.new()
	cut.texture = tex
	cut.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	cut.offset = Vector2(0, -tex.get_height() / 2.0)
	cut.scale = Vector2.ONE * sc
	cut.flip_h = f.facing < 0
	f.add_child(cut)
	_pop_burst(f.position + Vector2(0, -tex.get_height() * sc * 0.5), 1.0)
	_sfx("heavy", -6.0, 1.4)   # the same pop as the girl
	cut.self_modulate = Color(3, 3, 3)
	create_tween().tween_property(cut, "self_modulate", Color.WHITE, 0.2)
	await get_tree().create_timer(0.9).timeout
	if not is_instance_valid(f):
		_shattering -= 1
		return
	var at := f.position
	var z := f.z_index
	var flip := cut.flip_h
	f.queue_free()
	await _shatter(at, tex, sc, flip, z, true)   # his confetti stays on the floor (Martín): she walks over it
	_shattering -= 1


## A flat drawing (feet's middle at `at`) torn into a grid of paper scraps plus coloured bits that
## burst up, flutter down swaying, land and fade (Titan's and the hot girl's ends).
## keep: the scraps stay where they land instead of fading (Titan's, for the girl's walk over them).
func _shatter(at: Vector2, tex: Texture2D, sc: float, flip: bool, z: int, keep := false) -> void:
	var cols := 9
	var rows := 12
	var pw := tex.get_width() / float(cols)
	var ph := tex.get_height() / float(rows)
	var img := tex.get_image()
	var origin := at + Vector2(-tex.get_width() * sc / 2.0, -tex.get_height() * sc)
	var pieces: Array = []
	for r in rows:
		for c in cols:
			var rect := Rect2(c * pw, r * ph, pw, ph)
			if img != null and img.get_region(Rect2i(rect)).is_invisible():
				continue
			var at2 := AtlasTexture.new()
			at2.atlas = tex
			at2.region = rect
			var cx := c if not flip else cols - 1 - c
			var sp := Sprite2D.new()
			sp.texture = at2
			sp.flip_h = flip
			sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			sp.scale = Vector2.ONE * sc
			sp.position = origin + Vector2((cx + 0.5) * pw, (r + 0.5) * ph) * sc
			sp.z_index = z
			world.add_child(sp)
			pieces.append({"n": sp, "v": Vector2(_rng.randf_range(-260, 260), _rng.randf_range(-420, -120)),
				"spin": _rng.randf_range(-7, 7), "ph": _rng.randf() * TAU, "floor": at.y + _rng.randf_range(-20, 40)})
	var bits := ["#ff4f8b", "#ffd84f", "#4fd8ff", "#7dff6a", "#ffffff", "#c07dff"]
	for i in 70:
		var cr := ColorRect.new()
		cr.size = Vector2(_rng.randf_range(5, 9), _rng.randf_range(8, 14))
		cr.pivot_offset = cr.size / 2.0
		cr.color = Color(bits[i % bits.size()])
		var holder := Node2D.new()
		holder.position = at + Vector2(_rng.randf_range(-60, 60), -tex.get_height() * sc * _rng.randf_range(0.2, 0.9))
		holder.z_index = z + 1
		holder.add_child(cr)
		world.add_child(holder)
		pieces.append({"n": holder, "v": Vector2(_rng.randf_range(-320, 320), _rng.randf_range(-520, -160)),
			"spin": _rng.randf_range(-10, 10), "ph": _rng.randf() * TAU, "floor": at.y + _rng.randf_range(-30, 40)})
	_pop_burst(at + Vector2(0, -tex.get_height() * sc * 0.5), 1.3)
	_sfx("whoosh", -4.0, 0.8)
	var t := 0.0
	var end := 3.2
	while t < end:
		var dt := get_process_delta_time()
		t += dt
		for p: Dictionary in pieces:
			var n: Node2D = p["n"]
			var v: Vector2 = p["v"]
			if n.position.y >= float(p["floor"]) and v.y > 0.0:
				continue   # landed
			# paper: drags to a slow drift and sways side to side as it falls
			v.y = minf(v.y + 900.0 * dt, 110.0)
			v.x = lerpf(v.x, 0.0, 2.2 * dt)
			n.position += Vector2(v.x + sin(t * 5.0 + float(p["ph"])) * 70.0, v.y) * dt
			n.rotation += float(p["spin"]) * dt
			n.scale.x = (n.scale.y if n is Sprite2D else 1.0) * cos(t * 6.0 + float(p["ph"]))
			p["v"] = v
		if t > 2.2 and not keep:
			for p: Dictionary in pieces:
				(p["n"] as Node2D).modulate.a = clampf((3.2 - t), 0.0, 1.0)
		await get_tree().process_frame
	if keep:
		for p: Dictionary in pieces:   # lie flat-ish where they landed, behind the fighters
			var n: Node2D = p["n"]
			n.scale.x = n.scale.y if n is Sprite2D else 1.0
			n.z_index = 1
		return
	for p: Dictionary in pieces:
		(p["n"] as Node).queue_free()


## After Titan's confetti (Martín's script, the intro's "outro"): the hot girl struts up to where he
## was, "lines_a"; she pops into her flat drawing ("drawing"), "lines_b"; she goes to confetti too,
## "lines_c"; then GO! on to the elevator.
func _outro() -> void:
	var o: Dictionary = _intro_spec["outro"]
	while _shattering > 0:
		await get_tree().process_frame
	running = false
	hero.vel = Vector2.ZERO
	hero.set_state(&"idle")
	hero.anim(&"idle", true)
	# Martin steps in from the edge of the screen so the two of them are framed in the middle
	var mid_lo := cam_x + 300.0
	var mid_hi := cam_x + VIEW.x - 260.0
	if hero.gpos.x < mid_lo or hero.gpos.x > mid_hi:
		await _hero_walk(clampf(hero.gpos.x, mid_lo, mid_hi))
		hero.set_state(&"idle")
		hero.anim(&"idle", true)
	if _girl != null:
		var g := _girl
		# to where he went to confetti, kept well on screen and short of Martin
		var spot := clampf(_boss_at.x, cam_x + 200.0, cam_x + VIEW.x - 200.0)
		var dir := signf(spot - g.position.x)
		if dir == 0.0:
			dir = 1.0
		var to := spot
		if absf(to - hero.gpos.x) < 150.0:
			to = hero.gpos.x - dir * 150.0
			if to < cam_x + 160.0 or to > cam_x + VIEW.x - 160.0:
				to = hero.gpos.x + dir * 150.0
		dir = signf(to - g.position.x)
		g.sprite_frames.set_animation_speed(&"walk", float(o.get("walk_fps", 8)))
		g.play(&"walk")
		g.flip_h = dir < 0     # the walk is drawn facing right
		# she comes forward from the back row, so she grows as she walks (Martín): from her back-row
		# size up to her full "front_scale" when she gets there
		var wt := maxf(0.8, absf(to - g.position.x) / float(o.get("walk_speed", 230.0)))
		var tw := create_tween()
		tw.tween_property(g, "position:x", to, wt)
		tw.parallel().tween_property(g, "position:y", minf(_boss_at.y, hero.gpos.y) - 4.0, wt).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(g, "scale", Vector2.ONE * float(o.get("front_scale", 0.95)), wt).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		while tw.is_running():
			g.z_index = int(g.position.y) - 1
			await get_tree().process_frame
		g.play(&"default")
		g.flip_h = false
		hero.face(1 if g.position.x > hero.gpos.x else -1)
	var talk: CanvasLayer = _lvl.get("_talk_box") if _lvl != null else null
	var talk_layer := talk.layer if talk != null else 0
	if talk != null:
		talk.layer = layer + 5   # the talk box over the brawler
	if _lvl != null:
		await _lvl.say_lines(o.get("lines_a", []))
	if _girl != null:
		# she pops into her flat drawing
		var tex: Texture2D = load(String(o["drawing"]))
		var sc := _girl.scale.x
		var d := Sprite2D.new()
		d.texture = tex
		d.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		d.offset = Vector2(0, -tex.get_height() / 2.0)
		d.scale = Vector2.ONE * sc
		d.position = _girl.position
		d.z_index = _girl.z_index
		world.add_child(d)
		_pop_burst(d.position + Vector2(0, -tex.get_height() * sc * 0.5), 0.7)
		_sfx("heavy", -6.0, 1.4)
		_girl.queue_free()
		_girl = null
		await get_tree().create_timer(0.6).timeout
		if _lvl != null:
			await _lvl.say_lines(o.get("lines_b", []))
		var at := d.position
		var z := d.z_index
		d.queue_free()
		await _shatter(at, tex, sc, false, z)
	elif _lvl != null:
		await _lvl.say_lines(o.get("lines_b", []))
	if _lvl != null:
		await _lvl.say_lines(o.get("lines_c", []))
	if talk != null:
		talk.layer = talk_layer
	wave_on = false
	_in_outro = false
	running = true
	if stage.has("exit"):
		_to_exit = true
		cam_hi = stage_w - VIEW.x
	else:
		ended.emit(true)


func _pop_burst(at: Vector2, size: float) -> void:
	var pop := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in 24:
		var r := 150.0 * size * (1.0 if i % 2 == 0 else 0.45)
		pts.append(Vector2(cos(TAU * i / 24.0), sin(TAU * i / 24.0)) * r)
	pop.polygon = pts
	pop.color = Color(1, 1, 1)
	pop.position = at
	pop.z_index = 3999
	world.add_child(pop)
	var tw := create_tween().set_parallel()
	tw.tween_property(pop, "scale", Vector2.ONE * 1.8, 0.3)
	tw.tween_property(pop, "modulate:a", 0.0, 0.3)
	tw.chain().tween_callback(pop.queue_free)


# ------------------------------------------------------------------ story scenes (the tunnel and on)
## A stage's "scene" (Martín's script, 2026-12-29) plays when its waves are cleared: a list of steps,
## each [kind, ...]:
##   ["watchers"]                         the party at the back on the left, watching
##   ["say", [[who, line], ...]]          the talk box (U or E moves it on)
##   ["enter", id, "right"|"left", x]     an actor (stage "cast") walks in to screen x and stops
##   ["cutout_in", id, "right"|"left", x] a flat cutout (cast "cutout") slides in, bobbing like a walk
##   ["beatdown", id]                     Martin walks up and beats her: punch, she drops, the kicking,
##                                        black ink everywhere, no music, just the hits
##   ["hero_back", px]                    Martin backs off
##   ["walk_behind", id, gap]             an actor walks in behind Martin and stops gap px from his back
##   ["stab", id]                         the cutout runs a katana through him from behind
##   ["fade", alpha, seconds]             the screen going dark (not waiting); ["wait", s]
##   ["hero_anim", anim]                  Martin's animation, held
##   ["music", "off"|"on"]
##   ["stage", id]                        a new stage under the black (no elevator)
##   ["prop", id]                         a still picture from cast (the bandaged Martin on his mat)
##   ["hero_show", true|false]
##   ["fight", [[foe, side], ...]]        the scene ends in a fight; clearing it ends the stage
func _run_scene(steps: Array) -> void:
	_cast = stage.get("cast", {})   # kept: the scene carries on onto the next stage (the temple)
	(_hud["root"] as Control).visible = false
	running = false
	hero.vel = Vector2.ZERO
	hero.set_state(&"idle")
	hero.anim(&"idle", true)
	var talk: CanvasLayer = _lvl.get("_talk_box") if _lvl != null else null
	var talk_layer := talk.layer if talk != null else 0
	if talk != null:
		talk.layer = layer + 5
	var fight: Array = []
	# Martín: the scene's actors stand on one line ("scene_y"); Martin steps onto it as the scene starts
	if stage.has("scene_y") and absf(hero.gpos.y - float(stage.scene_y)) > 2.0:
		var ty := clampf(float(stage.scene_y), floor_band.x, floor_band.y)
		hero.anim(&"walk", true)
		var tw0 := create_tween()
		tw0.tween_property(hero, "gpos:y", ty, absf(ty - hero.gpos.y) / 150.0)
		await tw0.finished
		hero.anim(&"idle", true)
	for st: Array in steps:
		match String(st[0]):
			"watchers":
				# they walk on from the left unless the screen's black ("here": already standing there)
				if st.size() > 1 and String(st[1]) == "here":
					_spawn_watchers()
				else:
					_spawn_watchers(Vector2(cam_x - 90.0, float(stage.get("party_y", floor_band.x + 40.0))))
				await get_tree().create_timer(0.3).timeout
			"say":
				if _lvl != null:
					await _lvl.say_lines(st[1])
			"enter":
				await _actor_enter(String(st[1]), String(st[2]), float(st[3]))
			"cutout_in":
				await _cutout_in(String(st[1]), String(st[2]), float(st[3]))
			"appear":
				_appear(String(st[1]), String(st[2]), float(st[3]))
				await get_tree().create_timer(0.35).timeout
			"hero_face":
				hero.face(int(st[1]))
			"beatdown":
				await _beatdown(String(st[1]))
			"hero_back":
				await _hero_walk(hero.gpos.x - float(st[1]) * hero.facing, true)
			"walk_behind":
				await _walk_behind(String(st[1]), float(st[2]))
			"stab":
				await _stab(String(st[1]))
			"fade":
				_fade_dark(float(st[1]), float(st[2]))
			"wait":
				await get_tree().create_timer(float(st[1])).timeout
			"hero_anim":
				hero.anim(StringName(String(st[1])), true)
			"hero_show":
				hero.visible = bool(st[1])
			"bandaged":
				_bandage()
			"music":
				_music(String(st[1]) == "on")
			"stage":
				_to_stage(String(st[1]))
			"prop":
				_prop(String(st[1]))
			"unprop":
				if _actors.has(String(st[1])):
					(_actors[String(st[1])] as Node).queue_free()
					_actors.erase(String(st[1]))
			"fight":
				fight = st[1]
			# the fursona scene after Mickey Liu (Martín 2026-12-30) and on
			"victory":
				await _victory(float(st[1]) if st.size() > 1 else 2.0)
			"music_cut":
				_music_cut()
			"detransform":
				await _detransform()
			"walk":
				await _m_walk(String(st[1]), float(st[2]), float(st[3]) if st.size() > 3 else NAN)
			"walk_all":
				await _m_walk_all(st[1])
			"walk_to":
				await _m_walk_to(String(st[1]), String(st[2]), float(st[3]))
			"hero_to":
				if st.size() > 2:   # and onto that line of the floor
					var ty := float(st[2])
					var tw1 := create_tween()
					tw1.tween_property(hero, "gpos:y", ty, maxf(0.3, absf(ty - hero.gpos.y) / 190.0))
				await _hero_walk(cam_x + float(st[1]))
				hero.set_state(&"idle")
				hero.anim(&"idle", true)
			"face":
				_m_face(String(st[1]), st[2])
			"emote":
				await _emote(String(st[1]), String(st[2]) if st.size() > 2 else "!")
			"strain":
				await _strain(String(st[1]), float(st[2]))
			"summon":
				await _summon(String(st[1]), String(st[2]))
			"unsummon":
				await _unsummon(String(st[1]))
			"fade_members":
				await _fade_members(st[1], float(st[2]), float(st[3]))
			"exit":
				await _m_exit(st[1], String(st[2]) if st.size() > 2 else "right")
			"ride":
				await _ride(String(st[1]))
	if talk != null:
		talk.layer = talk_layer
	_in_outro = false
	running = true
	if not fight.is_empty():
		hero.visible = true
		var hud: Control = _hud["root"]
		hud.visible = true
		_start_wave({"foes": fight, "boss": true})
		# whoever's standing there in the scene (Mickey Liu) is the one who fights: the foe takes the
		# actor's place, facing Martin, and the actor goes
		for f in foes:
			var aid := String(f.kind)
			for id: String in _actors.keys():
				if id == aid and is_instance_valid(_actors[id]):
					var a: Node2D = _actors[id]
					f.gpos = Vector2(a.position.x, clampf(a.position.y, floor_band.x, floor_band.y))
					f.face(1 if hero.gpos.x > f.gpos.x else -1)
					f.set_meta("inside", true)
					a.queue_free()
					_actors.erase(id)
		_place_all()
	else:
		wave_on = false
		ended.emit(true)


# ------------------------------------------------------------------ the fursonas (after Mickey Liu)
## Martín's script, 2026-12-30: Mickey Liu goes down, the victory pose, the music cuts, Martin turns
## back into himself (shirt, pants: his party sprite), Butterscotch phases out of him like a JoJo stand,
## Sanjeev's monkey, Ben and Joseph fade out of the story, the two of them walk off, and then they're on
## the back seat of the bus to York, SC. After the detransform the scene's people are PartyMembers:
## "martin" (_plain) and the watchers by id, scaled by how far forward they stand (_depth_scale).
const DETRANSFORM_SIL := """shader_type canvas_item;
uniform float white : hint_range(0.0, 1.0) = 0.0;
uniform vec4 tint : source_color = vec4(1.0, 0.75, 0.9, 1.0);
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	COLOR = vec4(mix(c.rgb, tint.rgb, white), c.a * COLOR.a);
}"""
var _plain: PartyMember = null     # Martin out of the costume
var _furs := {}                    # owner id -> the fursona beside them (Node2D)
var _fur_t := 0.0
var _scroll: Array = []            # the bus's scenery strips: [TextureRect, speed px/s, tile width]


func _victory(secs: float) -> void:
	# the boss's blink-out and the K.O.! first, then the pose and the stage clear card
	await get_tree().create_timer(1.2).timeout
	hero.set_state(&"idle")
	hero.anim(&"win", true)
	_cards_only(true)
	await _card("THE TEMPLE", "STAGE CLEAR!")
	await get_tree().create_timer(maxf(0.0, secs - 2.0)).timeout
	_cards_only(false)
	(_hud["root"] as Control).visible = false


## The HUD showing only the big card labels (no health bars), for cards in the middle of a scene.
func _cards_only(on: bool) -> void:
	var b: Label = _hud["big"]
	var s: Label = _hud["small"]
	(_hud["root"] as Control).visible = true
	for n in (_hud["root"] as Control).get_children():
		if n != b and n != s:
			(n as CanvasItem).visible = not on


## Martín: the music just cuts. Stops the fight track dead (and anything the Audio manager plays) and
## leaves the Music bus unmuted for whatever comes next.
func _music_cut() -> void:
	var p: Node = _host.get("_brawl_player") if _host != null else null
	if p is AudioStreamPlayer:
		(p as AudioStreamPlayer).stop()
	var au := get_node_or_null("/root/Audio")
	if au != null:
		au.call("stop_music", 0.0)
	_music(true)


func _depth_scale(y: float) -> float:
	var back := float(stage.get("party_y", floor_band.x + 40.0))
	var front := float(stage.get("front_y", stage.get("scene_y", floor_band.y - 40.0)))
	if front <= back:
		return 1.0
	return lerpf(0.68, 1.0, clampf((y - back) / (front - back), 0.0, 1.0))


func _member(id: String) -> PartyMember:
	if id == "martin":
		return _plain
	for m: Variant in _party:
		if is_instance_valid(m) and (m as PartyMember).id == id:
			return m
	return null


## Out of the Masked Minion: a pink glow and the body going white, a burst of sparkles, and he's
## standing there in his shirt and pants (his party sprite, the same size).
func _detransform() -> void:
	var sh := Shader.new()
	sh.code = DETRANSFORM_SIL
	var mat := ShaderMaterial.new()
	mat.shader = sh
	hero.sprite.material = mat
	_sound("res://assets/sfx/spirit_chosen.wav", -4.0, 0.9)
	var glow := _glow(Color(1.0, 0.5, 0.8, 0.0), hero.position + Vector2(0, -95), 130.0)
	glow.z_index = hero.z_index - 1
	var tw := create_tween().set_parallel()
	tw.tween_method(func(v: float) -> void: mat.set_shader_parameter("white", v), 0.0, 1.0, 0.9)
	tw.tween_property(glow, "modulate:a", 0.8, 0.9)
	await tw.finished
	# a little shiver while it's all light
	var x0 := hero.gpos.x
	for i in 8:
		hero.gpos.x = x0 + (3.0 if i % 2 == 0 else -3.0)
		await get_tree().create_timer(0.05).timeout
	hero.gpos.x = x0
	_pop_burst(hero.position + Vector2(0, -95), 0.6)
	_sparkles(hero.position + Vector2(0, -95), 26, Color(1.0, 0.75, 0.9))
	_sfx("heavy", -10.0, 1.6)
	TALK_BOX.face_swap = {}   # he talks with his own face again
	_plain = PartyMember.new()
	_plain.id = "martin"
	_plain.position = Vector2(hero.gpos.x, hero.gpos.y)
	_plain.scale = Vector2.ONE * _depth_scale(hero.gpos.y)
	_plain.z_index = int(hero.gpos.y)
	world.add_child(_plain)
	_plain.set_physics_process(false)
	_plain.scripted = true
	_plain.use_side_idle()
	_plain.face(hero.facing)
	var mat2 := ShaderMaterial.new()
	mat2.shader = sh
	mat2.set_shader_parameter("white", 1.0)
	_plain.sprite.material = mat2
	hero.visible = false
	var tw2 := create_tween().set_parallel()
	tw2.tween_method(func(v: float) -> void: mat2.set_shader_parameter("white", v), 1.0, 0.0, 0.7)
	tw2.tween_property(glow, "modulate:a", 0.0, 0.9)
	await tw2.finished
	_plain.sprite.material = null
	glow.queue_free()
	hero.sprite.material = null


func _glow(col: Color, at: Vector2, r: float) -> Sprite2D:
	# a soft radial glow (added light), taller than wide like a body's aura
	var gr := Gradient.new()
	gr.set_color(0, Color(1, 1, 1, 1))
	gr.set_color(1, Color(1, 1, 1, 0))
	gr.add_point(0.45, Color(1, 1, 1, 0.55))
	var gt := GradientTexture2D.new()
	gt.gradient = gr
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	gt.width = 128
	gt.height = 128
	var g := Sprite2D.new()
	g.texture = gt
	g.scale = Vector2(r * 1.5 / 128.0, r * 2.2 / 128.0)
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	g.material = mat
	g.modulate = col
	g.position = at
	world.add_child(g)
	return g


func _sparkles(at: Vector2, n: int, col: Color) -> void:
	for i in n:
		var sp := Polygon2D.new()
		sp.polygon = PackedVector2Array([Vector2(0, -7), Vector2(2, -2), Vector2(7, 0), Vector2(2, 2),
			Vector2(0, 7), Vector2(-2, 2), Vector2(-7, 0), Vector2(-2, -2)])
		sp.color = col.lerp(Color.WHITE, _rng.randf() * 0.6)
		sp.position = at
		sp.z_index = 3990
		world.add_child(sp)
		var to := at + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(60.0, 170.0)
		var t := _rng.randf_range(0.5, 1.0)
		var tw := create_tween().set_parallel()
		tw.tween_property(sp, "position", to, t).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		tw.tween_property(sp, "rotation", _rng.randf_range(-3.0, 3.0), t)
		tw.tween_property(sp, "modulate:a", 0.0, t).set_delay(t * 0.4)
		tw.chain().tween_callback(sp.queue_free)


## A party member walks to screen x (and depth y, growing or shrinking with it); NAN keeps their y.
func _m_walk(id: String, x: float, y := NAN) -> void:
	var m := _member(id)
	if m == null:
		return
	m.scripted = true
	var to := Vector2(cam_x + x, m.position.y if is_nan(y) else y)
	var dist := m.position.distance_to(to)
	if dist < 2.0:
		return
	m.face(1 if to.x > m.position.x else -1)
	if m.sprite.sprite_frames.has_animation(&"walk"):
		m.sprite.play(&"walk")
	var tw := create_tween()
	tw.tween_property(m, "position", to, dist / 170.0)
	while tw.is_running():
		m.scale = Vector2.ONE * _depth_scale(m.position.y)
		m.z_index = int(m.position.y)
		await get_tree().process_frame
	m.scale = Vector2.ONE * _depth_scale(m.position.y)
	m.sprite.play(&"idle")


## Walks up to another member, stopping gap px short of them on the side they come from, on their line.
func _m_walk_to(id: String, other: String, gap: float) -> void:
	var m := _member(id)
	var o := _member(other)
	if m == null or o == null:
		return
	var side := 1.0 if m.position.x >= o.position.x else -1.0
	await _m_walk(id, o.position.x + side * gap - cam_x, o.position.y + 2.0)
	_m_face(id, other)


## Several at once: [[id, x, y?], ...]; waits for the last.
func _m_walk_all(moves: Array) -> void:
	var left := [moves.size()]
	for mv: Array in moves:
		var go := func() -> void:
			await _m_walk(String(mv[0]), float(mv[1]), float(mv[2]) if mv.size() > 2 else NAN)
			left[0] -= 1
		go.call()
	while left[0] > 0:
		await get_tree().process_frame


## dir: 1 / -1, or another member's id to face them.
func _m_face(id: String, dir: Variant) -> void:
	var m := _member(id)
	if m == null:
		return
	if dir is String:
		var o := _member(String(dir))
		if o != null:
			m.face(1 if o.position.x > m.position.x else -1)
	else:
		m.face(int(dir))


func _head(m: PartyMember) -> Vector2:
	return m.position + Vector2(0, -PartyMember.screen_height(m.id) * m.scale.y * 0.78)


## A "!" pops over their head.
func _emote(id: String, mark: String) -> void:
	var m := _member(id)
	if m == null:
		return
	var l := Label.new()
	l.text = mark
	l.add_theme_font_override("font", FONT)
	l.add_theme_font_size_override("font_size", 44)
	l.add_theme_color_override("font_color", Color(1.0, 0.9, 0.2))
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 12)
	l.z_index = 4000
	world.add_child(l)
	l.position = _head(m) + Vector2(-18, -70)
	l.pivot_offset = Vector2(18, 40)
	l.scale = Vector2.ZERO
	_sound("res://assets/sfx/reveal_sting.wav", -6.0, 1.3)
	await create_tween().tween_property(l, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).finished
	await get_tree().create_timer(0.9).timeout
	await create_tween().tween_property(l, "modulate:a", 0.0, 0.25).finished
	l.queue_free()


## Shaking and straining: the body trembles harder and harder with a glow building round him.
func _strain(id: String, secs: float) -> void:
	var m := _member(id)
	if m == null:
		return
	var col: Color = Color(1.0, 0.8, 0.35) if id == "martin" else Color(0.55, 1.0, 0.5)
	var glow := _glow(Color(col, 0.0), m.position + Vector2(0, -PartyMember.screen_height(m.id) * m.scale.y * 0.45),
		PartyMember.screen_height(m.id) * m.scale.y * 0.6)
	glow.z_index = m.z_index - 1
	_sound("res://assets/sfx/rumble.wav", -6.0)
	_sound("res://assets/sfx/lab_powerup.wav", -10.0, 0.8)
	var x0 := m.position.x
	var t := 0.0
	var step := 0.0
	while t < secs:
		var k := t / secs
		step += get_process_delta_time()
		if step > 0.04:
			step = 0.0
			m.position.x = x0 + _rng.randf_range(-1.0, 1.0) * lerpf(1.5, 6.0, k)
			glow.modulate.a = lerpf(0.1, 0.85, k) * _rng.randf_range(0.7, 1.0)
			shake = maxf(shake, 0.05 * k)
		await get_tree().process_frame
		t += get_process_delta_time()
	m.position.x = x0
	var tw := create_tween()
	tw.tween_property(glow, "modulate:a", 0.0, 0.6)
	tw.tween_callback(glow.queue_free)


## The stand comes out: the fursona slides out of their body, see-through and glowing, and floats
## at their shoulder from then on (it follows them).
func _summon(id: String, fur: String) -> void:
	var m := _member(id)
	if m == null:
		return
	var f := _actor(fur)
	f.position = m.position
	f.modulate = Color(1.6, 1.5, 1.3, 0.0)
	f.z_index = m.z_index + 1
	_face_node(f, m.facing)
	var full := f.scale
	f.scale = full * 0.85
	_sound("res://assets/sfx/reveal.wav", -4.0, 1.1)
	_sound("res://assets/sfx/whoosh.wav", -6.0, 0.7)
	var spot := _fur_spot(m, f)
	# afterimages trailing out of him
	for i in 5:
		get_tree().create_timer(0.08 * i).timeout.connect(func() -> void: _afterimage(f))
	var tw := create_tween().set_parallel()
	tw.tween_property(f, "position", spot, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(f, "modulate", Color(1.25, 1.2, 1.1, 0.85), 0.9)
	tw.tween_property(f, "scale", full, 0.9)
	await tw.finished
	_sparkles(f.position + Vector2(0, -90), 14, Color(1.0, 0.95, 0.6) if id == "martin" else Color(0.7, 1.0, 0.6))
	f.set_meta("owner", id)
	_furs[id] = f
	await get_tree().create_timer(0.3).timeout


## Back inside them.
func _unsummon(id: String) -> void:
	if not _furs.has(id):
		return
	var f: Node2D = _furs[id]
	_furs.erase(id)
	var m := _member(id)
	if not is_instance_valid(f):
		return
	_sound("res://assets/sfx/whoosh.wav", -8.0, 1.3)
	var tw := create_tween().set_parallel()
	if m != null:
		tw.tween_property(f, "position", m.position, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_property(f, "modulate:a", 0.0, 0.5)
	await tw.finished
	f.queue_free()


func _fur_spot(m: PartyMember, f: Node2D) -> Vector2:
	# behind their shoulder, a little up off the floor, like a stand
	return m.position + Vector2(-m.facing * 62.0 * m.scale.x, -26.0 * m.scale.y)


func _afterimage(f: Node2D) -> void:
	if not is_instance_valid(f) or not f is AnimatedSprite2D:
		return
	var a := f as AnimatedSprite2D
	var g := Sprite2D.new()
	g.texture = a.sprite_frames.get_frame_texture(a.animation, a.frame)
	g.texture_filter = a.texture_filter
	g.offset = a.offset
	g.flip_h = a.flip_h
	g.scale = a.scale
	g.position = a.position
	g.z_index = a.z_index - 1
	g.modulate = Color(1.4, 1.3, 1.0, 0.45)
	world.add_child(g)
	var tw := create_tween()
	tw.tween_property(g, "modulate:a", 0.0, 0.45)
	tw.tween_callback(g.queue_free)


## Every frame: the fursonas float at their owner's shoulder, and the fading members flicker.
func _furs_step(delta: float) -> void:
	_fur_t += delta
	for id: String in _furs.keys():
		var f: Node2D = _furs[id]
		var m := _member(id)
		if not is_instance_valid(f) or m == null:
			continue
		var spot := _fur_spot(m, f) + Vector2(0, sin(_fur_t * 2.4) * 5.0)
		f.position = f.position.lerp(spot, minf(1.0, delta * 6.0))
		_face_node(f, m.facing)
		f.z_index = m.z_index - 1
	for m: Variant in _party + ([_plain] if _plain != null else []):
		if is_instance_valid(m) and (m as Node).has_meta("fade_a"):
			var a := float((m as Node).get_meta("fade_a"))
			if _rng.randf() < 0.3:
				a *= _rng.randf_range(0.55, 1.0)   # the flicker
			(m as CanvasItem).modulate.a = a


## Fading out of the story: they flicker like a bad signal while they go see-through, down to alpha
## (0 = gone; they're freed).
func _fade_members(ids: Array, alpha: float, secs: float) -> void:
	_sound("res://assets/sfx/time_freeze.wav", -10.0, 0.7)
	var tw := create_tween().set_parallel()
	for id: Variant in ids:
		var m := _member(String(id))
		if m == null:
			continue
		if not m.has_meta("fade_a"):
			m.set_meta("fade_a", 1.0)
		tw.tween_method(func(v: float) -> void: if is_instance_valid(m): m.set_meta("fade_a", v),
			float(m.get_meta("fade_a")), alpha, secs)
	await tw.finished
	if alpha <= 0.0:
		for id: Variant in ids:
			var m := _member(String(id))
			if m != null:
				_party.erase(m)
				m.queue_free()


## They walk off the edge of the screen together, fursonas along; then they're gone.
func _m_exit(ids: Array, side: String) -> void:
	var x := VIEW.x + 140.0 if side == "right" else -140.0
	var moves: Array = []
	for i in ids.size():
		moves.append([ids[i], x + (i * 70.0 if side == "right" else -i * 70.0)])
	await _m_walk_all(moves)
	for id: Variant in ids:
		var m := _member(String(id))
		if m != null:
			m.visible = false


## Under the black: the next stage (the bus), the two of them already sitting on the back seat
## (stage "seats": {id: [screen x, feet y, facing (0 = facing us), scale]}), the scenery strip scrolling past the windows and the
## seat backs in front of them drawn over them.
func _ride(id: String) -> void:
	for f: Variant in _furs.values():
		if is_instance_valid(f):
			(f as Node).queue_free()
	_furs.clear()
	_to_stage(id)
	_party.clear()
	_plain = null
	hero.visible = false
	var sc := float(stage.get("bg_scale", 4.0))
	for o: Dictionary in stage.get("scroll", []):
		var tex: Texture2D = load(String(o["tex"]))
		var tr := TextureRect.new()
		tr.texture = tex
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tr.stretch_mode = TextureRect.STRETCH_TILE
		tr.size = Vector2(stage_w / sc + tex.get_width() * 2, tex.get_height())
		tr.scale = Vector2.ONE * sc
		tr.position = Vector2(0, float(o.get("y", 0)) * sc)
		tr.z_index = -2
		world.add_child(tr)
		_scroll.append([tr, float(o.get("speed", 300.0)), tex.get_width() * sc])
	for o: Dictionary in stage.get("front", []):
		var tex: Texture2D = load(String(o["tex"]))
		var spr := Sprite2D.new()
		spr.texture = tex
		spr.centered = false
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		spr.scale = Vector2.ONE * sc
		spr.z_index = 3000
		world.add_child(spr)
	var seats: Dictionary = stage.get("seats", {})
	for who: String in seats:
		var st: Array = seats[who]
		var m := PartyMember.new()
		m.id = who
		m.position = Vector2(cam_x + float(st[0]), float(st[1]))
		m.scale = Vector2.ONE * float(st[3] if st.size() > 3 else 0.9)
		m.z_index = 2000
		world.add_child(m)
		m.set_physics_process(false)
		m.scripted = true
		if int(st[2]) != 0:   # 0: facing us (the back bench)
			m.use_side_idle()
			m.face(int(st[2]))
		if who == "martin":
			_plain = m
		else:
			_party.append(m)
	if stage.has("ambience"):
		_sound(String(stage["ambience"]), float(stage.get("ambience_db", -12.0)))
	_place_all()


func _scroll_step(delta: float) -> void:
	for s: Array in _scroll:
		var tr: TextureRect = s[0]
		if not is_instance_valid(tr):
			continue
		tr.position.x -= float(s[1]) * delta
		if tr.position.x <= -float(s[2]):
			tr.position.x += float(s[2])


## The party (everyone but Martin) at the back, walking along with the camera so they're always on
## screen behind him (Martín: they walk along, they don't pop in). at: where they appear (the elevator
## sill after the ride); left out, they appear in their spots (under a black screen).
var _party: Array = []
func _spawn_watchers(at := Vector2.INF) -> void:
	_party = _party.filter(func(m: Variant) -> bool: return is_instance_valid(m) and not (m as Node).is_queued_for_deletion())
	if not _party.is_empty():
		return
	var ids: Array = RPG.active_party().filter(func(i: Variant) -> bool: return String(i) != "martin")
	for i in ids.size():
		var m := PartyMember.new()
		m.id = String(ids[i])
		m.position = _party_spot(i) if at == Vector2.INF else at + Vector2(-i * 26.0, 0.0)
		m.scale = Vector2.ONE * 0.68
		m.z_index = int(m.position.y) - 1
		world.add_child(m)
		m.set_physics_process(false)
		m.use_side_idle()
		m.face(1)
		_party.append(m)


func _party_spot(i: int) -> Vector2:
	return Vector2(cam_x + 70.0 + i * 85.0, float(stage.get("party_y", floor_band.x + 40.0)) + i * 4.0)


func _party_step(delta: float) -> void:
	_party = _party.filter(func(o: Variant) -> bool: return is_instance_valid(o) and not (o as Node).is_queued_for_deletion())
	for i in _party.size():
		var m: PartyMember = _party[i] as PartyMember
		if m.scripted:
			continue
		var to := _party_spot(i)
		var p := m.position
		if p.distance_to(to) > 4.0:
			m.position = p.move_toward(to, 210.0 * delta)
			m.face(1 if to.x >= p.x else -1)
			if m.sprite.sprite_frames.has_animation(&"walk") and m.sprite.animation != &"walk":
				m.sprite.play(&"walk")
		else:
			if m.sprite.animation != &"idle":
				m.sprite.play(&"idle")
			m.face(1)
		m.z_index = int(m.position.y) - 1


## A cast member: {"dir": folder with <anim>/0.png ..., "fps": {anim: fps}, "height": px} drawn
## facing right, or {"cutout": png, "height": px}.
func _actor(id: String) -> Node2D:
	if _actors.has(id) and is_instance_valid(_actors[id]):
		return _actors[id]
	var c: Dictionary = _cast.get(id, stage.get("cast", {}).get(id, data.get("cast", {}).get(id, {})))
	var node: Node2D
	var h0 := 1.0
	if c.has("cutout"):
		var sp := Sprite2D.new()
		sp.texture = load(String(c["cutout"]))
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if c.get("pixel", false) else CanvasItem.TEXTURE_FILTER_LINEAR
		h0 = sp.texture.get_height()
		sp.offset = Vector2(0, -h0 / 2.0)
		node = sp
	else:
		var sf := SpriteFrames.new()
		sf.remove_animation(&"default")
		var fps: Dictionary = c.get("fps", {})
		for a: String in fps:
			sf.add_animation(a)
			sf.set_animation_speed(a, float(fps[a]))
			sf.set_animation_loop(a, a in ["idle", "walk"])
			var i := 0
			while ResourceLoader.exists("%s/%s/%d.png" % [c["dir"], a, i]):
				sf.add_frame(a, load("%s/%s/%d.png" % [c["dir"], a, i]))
				i += 1
		var an := AnimatedSprite2D.new()
		an.sprite_frames = sf
		an.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		h0 = sf.get_frame_texture(&"idle", 0).get_height()
		an.offset = Vector2(0, -h0 / 2.0)
		an.play(&"idle")
		node = an
	node.scale = Vector2.ONE * float(c.get("height", h0)) / h0
	if c.has("tint"):
		var tn: Array = c["tint"]
		node.modulate = Color(float(tn[0]), float(tn[1]), float(tn[2]))
	world.add_child(node)
	_actors[id] = node
	return node


func _set_anim(n: Node2D, a: String) -> void:
	if n is AnimatedSprite2D and (n as AnimatedSprite2D).sprite_frames.has_animation(a):
		(n as AnimatedSprite2D).play(a)


func _face_node(n: Node2D, dir: int) -> void:
	if n is AnimatedSprite2D:
		(n as AnimatedSprite2D).flip_h = dir < 0
	elif n is Sprite2D:
		(n as Sprite2D).flip_h = dir < 0


func _actor_enter(id: String, side: String, x: float) -> void:
	var a := _actor(id)
	var from := cam_x + (VIEW.x + 80.0 if side == "right" else -80.0)
	var to := cam_x + x
	a.position = Vector2(from, float(stage.get("scene_y", floor_band.x + 30.0)))
	a.z_index = int(a.position.y)
	_face_node(a, 1 if to > from else -1)
	_set_anim(a, "walk")
	var tw := create_tween()
	tw.tween_property(a, "position:x", to, absf(to - from) / 110.0)
	await tw.finished
	_set_anim(a, "idle")


## Martín: nobody walks in a cutscene, they're just there. ["appear", id, "x", screen x] stands an
## actor on the scene line; ["appear", id, "behind", px] puts them px behind Martin's back. Not flipped.
func _appear(id: String, how: String, v: float) -> void:
	var a := _actor(id)
	var y := float(stage.get("scene_y", floor_band.x + 30.0))
	if how == "behind":
		# v = the gap between his back and her near edge (a wide cutout must not cover him)
		var half := 0.0
		if a is Sprite2D:
			half = (a as Sprite2D).texture.get_width() * a.scale.x / 2.0
		a.position = Vector2(hero.gpos.x - hero.facing * (v + half), hero.gpos.y - 2.0)
		a.set_meta("placed", true)
	else:
		a.position = Vector2(cam_x + v, y)
	a.z_index = int(a.position.y) + 1
	if a is AnimatedSprite2D:
		_set_anim(a, "idle")


func _cutout_in(id: String, side: String, x: float) -> void:
	var a := _actor(id)
	var from := cam_x + (VIEW.x + 120.0 if side == "right" else -120.0)
	var to := cam_x + x
	a.position = Vector2(from, hero.gpos.y + 2.0)
	a.z_index = int(a.position.y) + 1
	_face_node(a, 1 if to > from else -1)
	var dur := absf(to - from) / 150.0
	var tw := create_tween()
	tw.tween_property(a, "position:x", to, dur)
	var t := 0.0
	var y0 := a.position.y
	while tw.is_running():
		t += get_process_delta_time()
		a.position.y = y0 - absf(sin(t * 9.0)) * 7.0   # bobbing along like she's walking
		await get_tree().process_frame
	a.position.y = y0


## Martin walks to x (backing up keeps him facing the way he was).
func _hero_walk(x: float, backwards := false) -> void:
	var dir := 1 if x > hero.gpos.x else -1
	if not backwards:
		hero.face(dir)
	hero.anim(&"walk", true)
	var tw := create_tween()
	tw.tween_property(hero, "gpos:x", x, absf(x - hero.gpos.x) / (110.0 if backwards else 190.0))
	await tw.finished
	hero.anim(&"idle", true)


const BANDAGED_FLAG := "masked_minion/bandaged"


## From the temple on he's bandaged for good (Martín): his art swaps to the bandaged strips, and
## the flag keeps it that way in later fights.
func _bandage() -> void:
	RPG.set_flag(BANDAGED_FLAG)
	if hero != null and not hero.has_meta("bandaged"):
		hero.set_meta("bandaged", true)
		hero.reskin("/masked_minion/", "/masked_minion_bandaged/")


func _music(on: bool) -> void:
	var i := AudioServer.get_bus_index("Music")
	if i >= 0:
		AudioServer.set_bus_mute(i, not on)


func _fade_dark(alpha: float, t: float) -> void:
	if _dark == null:
		_dark = ColorRect.new()
		_dark.color = Color(0, 0, 0, 0)
		_dark.size = VIEW
		_dark.z_index = 4090
		_dark.z_as_relative = false
		_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_dark)
	create_tween().tween_property(_dark, "color:a", alpha, t)


func _sound(path: String, db := 0.0, pitch := 1.0) -> void:
	if not ResourceLoader.exists(path):
		return
	var p := AudioStreamPlayer.new()
	p.stream = load(path)
	p.volume_db = db
	p.pitch_scale = pitch
	p.bus = &"SFX"
	add_child(p)
	p.play()
	p.finished.connect(p.queue_free)


## Black ink (her blood) or red blood: drops thrown from `at` that land and stay as splats.
func _splatter(at: Vector2, n: int, col: Color, floor_y: float, force := 1.0) -> void:
	if _ink == null or not is_instance_valid(_ink):
		_ink = Node2D.new()
		world.add_child(_ink)
	for i in n:
		var d := Polygon2D.new()
		var r := _rng.randf_range(2.5, 6.5)
		var pts := PackedVector2Array()
		for k in 7:
			pts.append(Vector2(cos(TAU * k / 7.0), sin(TAU * k / 7.0)) * r * _rng.randf_range(0.7, 1.2))
		d.polygon = pts
		d.color = col
		d.position = at
		d.z_index = 3000
		world.add_child(d)
		var v := Vector2(_rng.randf_range(-260, 260), _rng.randf_range(-420, -120)) * force
		var land := floor_y + _rng.randf_range(-14, 14)
		_fly_drop(d, v, land)


func _fly_drop(d: Polygon2D, v: Vector2, land: float) -> void:
	while is_instance_valid(d):
		var dt := get_process_delta_time()
		v.y += 1300.0 * dt
		d.position += v * dt
		if d.position.y >= land and v.y > 0.0:
			d.position.y = land
			d.scale = Vector2(_rng.randf_range(1.6, 2.6), _rng.randf_range(0.5, 0.8))   # splat
			d.z_index = int(land) - 4
			d.reparent(_ink)
			return
		await get_tree().process_frame


func _pool(at: Vector2, col: Color, grow_to: float, t: float) -> Polygon2D:
	var p := Polygon2D.new()
	var pts := PackedVector2Array()
	for k in 16:
		var r := _rng.randf_range(0.8, 1.15)
		pts.append(Vector2(cos(TAU * k / 16.0) * r, sin(TAU * k / 16.0) * 0.32 * r))
	p.polygon = pts
	p.color = col
	p.position = at
	p.z_index = int(at.y) - 6
	p.scale = Vector2.ONE * 4.0
	world.add_child(p)
	create_tween().tween_property(p, "scale", Vector2.ONE * grow_to, t)
	return p


## Martín: walk over, punch her very realistically, she flops down, and he keeps kicking the shit out
## of her, black ink everywhere (her blood is black). Martín 2026-12-30: developed and brutal. Jab and
## cross to the face, a punch to the gut that folds her, a kick that drops her to her knees, one last
## punch that knocks her flat on her back (the mirror cracks), then he stands over her and stomps:
## she curls up with her arms over her head, rolls onto her face, and ends out cold on her back with
## the mirror shattered, in a spreading pool of black. The music keeps playing; plain hit sounds.
const INK := Color(0.02, 0.02, 0.03)


## Holds one frame of an actor's animation (the beating poses are stills).
func _pose(a: Node2D, anim_name: String, frame := 0) -> void:
	if a is AnimatedSprite2D and (a as AnimatedSprite2D).sprite_frames.has_animation(anim_name):
		var s := a as AnimatedSprite2D
		s.play(anim_name)
		s.pause()
		s.frame = mini(frame, s.sprite_frames.get_frame_count(anim_name) - 1)


## Where her face is on screen for the pose she's in (her sprite faces Martin, so "toward" = -side).
func _mary_face(a: Node2D, side: int, pose: String) -> Vector2:
	var k := a.scale.y
	match pose:
		"gut":
			return a.position + Vector2(-side * 30.0, -150.0) * k
		"knees":
			return a.position + Vector2(-side * 26.0, -112.0) * k
		"down", "curl", "facedown", "beaten":
			return a.position + Vector2(side * 78.0, -12.0) * k   # knocked onto her back: head away
	return a.position + Vector2(-side * 14.0, -172.0) * k


## One blow on her: his move, the hit lands after `wind`, her pose, black blood from her face, a shove.
func _blow(a: Node2D, side: int, move: StringName, wind: float, snd: String, pose: String, frame: int,
		drops: int, shove: float, shk: float) -> void:
	hero.anim(move, true)
	await get_tree().create_timer(wind).timeout
	_sfx(snd, -4.0 if snd == "heavy" else -6.0, _rng.randf_range(0.8, 0.92))
	shake = shk
	_pose(a, pose, frame)
	_splatter(_mary_face(a, side, pose), drops, INK, a.position.y + 4.0, 0.75)
	if shove != 0.0:
		var tw := create_tween()
		tw.tween_property(a, "position:x", a.position.x + side * shove, 0.16).set_ease(Tween.EASE_OUT)


func _beatdown(id: String) -> void:
	var a := _actor(id)
	var side := 1 if a.position.x > hero.gpos.x else -1
	create_tween().tween_property(hero, "gpos:y", a.position.y, absf(a.position.x - side * 92.0 - hero.gpos.x) / 190.0)
	await _hero_walk(a.position.x - side * 92.0)
	hero.face(side)
	await get_tree().create_timer(0.4).timeout
	# jab to the face: her head snaps back, black sprays out of her mouth
	await _blow(a, side, &"punch", 0.12, "punch", "hurt", 0, 12, 10.0, 0.2)
	await get_tree().create_timer(0.38).timeout
	# the cross: she reels
	await _blow(a, side, &"punch2", 0.12, "heavy", "hurt", 1, 14, 18.0, 0.3)
	await get_tree().create_timer(0.45).timeout
	# he closes in again and buries one in her gut: she folds over, spitting black
	await _hero_walk(a.position.x - side * 86.0)
	hero.face(side)
	await _blow(a, side, &"punch3", 0.16, "heavy", "gut", 0, 16, 6.0, 0.35)
	_pool(a.position + Vector2(-side * 20.0, 4.0), INK, 5.0, 2.0)
	await get_tree().create_timer(0.7).timeout
	# a kick and she drops to her knees, black running off her chin
	await _blow(a, side, &"kick", 0.18, "heavy", "knees", 0, 10, 4.0, 0.3)
	_sfx("fall", -6.0, 1.1)
	for i in 4:
		_splatter(_mary_face(a, side, "knees"), 2, INK, a.position.y + 4.0, 0.25)
		await get_tree().create_timer(0.22).timeout
	# one last punch, all his weight, and she goes over backwards
	await _hero_walk(a.position.x - side * 70.0)
	hero.face(side)
	await get_tree().create_timer(0.3).timeout
	hero.anim(&"punch3", true)
	await get_tree().create_timer(0.2).timeout
	_sfx("heavy", -2.0, 0.75)
	shake = 0.5
	freeze = 0.08
	_splatter(_mary_face(a, side, "knees"), 26, INK, a.position.y + 6.0, 1.1)
	_pose(a, "down", 0)
	var fly := create_tween()
	fly.tween_property(a, "position:x", a.position.x + side * 55.0, 0.32).set_ease(Tween.EASE_OUT)
	await get_tree().create_timer(0.34).timeout
	_pose(a, "down", 1)   # flat on her back, the mirror cracked
	_sfx("fall", 0.0, 0.8)
	shake = 0.3
	_splatter(_mary_face(a, side, "down"), 14, INK, a.position.y + 6.0, 0.6)
	var pool := _pool(_mary_face(a, side, "down") + Vector2(0, 12.0), INK, 16.0, 10.0)
	await get_tree().create_timer(0.9).timeout
	# he steps in over her (a step nearer the camera, so he's drawn in front of her) and stomps
	create_tween().tween_property(hero, "gpos:y", a.position.y + 10.0, 0.3)
	await _hero_walk(a.position.x - side * 40.0)
	hero.face(side)
	# each frame of his stomp strip is one blow: frames 1 3 5 6 land. Three times through: she curls
	# up with her arms over her head, then rolls onto her face, then she's out cold, the mirror shattered
	var lands := [1, 3, 5, 6]
	var blow := 0
	for rep in 3:
		for f in 8:
			hero.anim(&"stomp", f == 0)
			hero.sprite.pause()
			hero.sprite.frame = f
			if f in lands:
				_sfx("punch" if blow % 3 != 2 else "heavy", -5.0, _rng.randf_range(0.78, 0.95))
				shake = 0.18 + blow * 0.012
				match blow:
					2:
						_pose(a, "curl")
					6:
						_pose(a, "facedown")
					10:
						_pose(a, "beaten")
						_sfx("slam", -8.0, 1.3)   # the glass goes
				var at := a.position + Vector2(side * _rng.randf_range(-30, 60), -14.0)
				if blow % 2 == 1:
					at = _mary_face(a, side, "down")
				_splatter(at, 6 + blow, INK, a.position.y + 6.0, 0.7 + blow * 0.04)
				var jig := create_tween()
				jig.tween_property(a, "position:x", a.position.x + side * 5.0, 0.05)
				jig.tween_property(a, "position:x", a.position.x, 0.08)
				blow += 1
				await get_tree().create_timer(0.28 if rep < 2 else 0.34).timeout
			else:
				await get_tree().create_timer(0.15 if rep < 2 else 0.19).timeout
	# a last kick to her head
	await get_tree().create_timer(0.35).timeout
	hero.anim(&"kick", true)
	await get_tree().create_timer(0.18).timeout
	_sfx("heavy", -2.0, 0.7)
	shake = 0.45
	_splatter(_mary_face(a, side, "beaten"), 24, INK, a.position.y + 6.0, 1.0)
	await get_tree().create_timer(0.5).timeout
	hero.anim(&"idle", true)
	# she doesn't move; the black keeps coming out of her and the pool spreads
	pool.z_index = int(a.position.y) - 6
	create_tween().tween_property(pool, "scale", pool.scale * 1.5, 4.0)
	for i in 6:
		_splatter(_mary_face(a, side, "beaten"), 2, INK, a.position.y + 6.0, 0.2)
		await get_tree().create_timer(0.25).timeout


## Martín 2026-12-30: once they're real they're normal enemies and walk. Jorja walks in behind Martin
## (from off screen on his back side) and stops `gap` px from his back, facing him.
func _walk_behind(id: String, gap: float) -> void:
	var a := _actor(id)
	var back := -hero.facing
	var from := cam_x + (VIEW.x + 80.0 if back > 0 else -80.0)
	var to := hero.gpos.x + back * (gap + 34.0)
	a.position = Vector2(from, hero.gpos.y - 2.0)
	a.z_index = int(a.position.y) - 1
	_face_node(a, -back)
	_set_anim(a, "walk")
	var tw := create_tween()
	tw.tween_property(a, "position:x", to, absf(to - from) / 120.0)
	await tw.finished
	_set_anim(a, "idle")
	a.set_meta("placed", true)


## Jorja: walks over and runs a katana through him, from behind. Martín 2026-12-30: the blade has to
## really go through him (it's drawn behind him, so his body hides the part inside him: it goes in
## his back and comes out his front), and he goes down like real motion capture, not hanging there:
## the jolt, she pulls the blade out, he doubles over, his knees go, he slumps and falls on his face
## (mm_stabbed.png, tools/build_mm_stabbed.py). The lines after this play with him on the floor.
func _stab(id: String) -> void:
	var j := _actor(id)
	var back := -hero.facing
	if not j.has_meta("placed"):
		var to := hero.gpos.x + back * 105.0
		var tw := create_tween()
		tw.tween_property(j, "position:x", to, absf(to - j.position.x) / 260.0)
		await tw.finished
	await get_tree().create_timer(0.4).timeout
	var hz := int(hero.gpos.y)
	hero.z_index = hz
	j.z_index = hz - 2
	# the katana: behind him (z under his), so his body covers the middle of it
	var gut_y := hero.gpos.y - 98.0
	var kat := Node2D.new()
	kat.z_index = hz - 1
	kat.scale = Vector2(-back, 1)    # the blade points from her, through him, out his front
	world.add_child(kat)
	var blade := Polygon2D.new()
	blade.polygon = PackedVector2Array([Vector2(0, -2.5), Vector2(128, -1.5), Vector2(142, 1), Vector2(128, 3), Vector2(0, 2.5)])
	blade.color = Color(0.8, 0.83, 0.88)
	kat.add_child(blade)
	var edge := Line2D.new()
	edge.points = PackedVector2Array([Vector2(0, -2), Vector2(138, 0)])
	edge.width = 1.0
	edge.default_color = Color(0.97, 0.98, 1.0)
	kat.add_child(edge)
	var tsuba := Polygon2D.new()
	tsuba.polygon = PackedVector2Array([Vector2(-3, -6), Vector2(0, -6), Vector2(0, 6), Vector2(-3, 6)])
	tsuba.color = Color(0.55, 0.45, 0.2)
	kat.add_child(tsuba)
	var tsuka := Polygon2D.new()
	tsuka.polygon = PackedVector2Array([Vector2(-30, -3), Vector2(-3, -3), Vector2(-3, 3), Vector2(-30, 3)])
	tsuka.color = Color(0.08, 0.06, 0.06)
	kat.add_child(tsuka)
	var wet := Polygon2D.new()   # blood on the steel from where it came out of him
	wet.polygon = PackedVector2Array([Vector2(52, -2.5), Vector2(128, -1.5), Vector2(142, 1), Vector2(128, 3), Vector2(52, 2.5)])
	wet.color = Color(0.55, 0.02, 0.04, 0.0)
	kat.add_child(wet)
	# her hands: the grip starts just in front of her, the thrust drives it forward
	var hilt_x := hero.gpos.x + back * 56.0
	kat.position = Vector2(hilt_x + back * 40.0, gut_y)
	var thrust := create_tween()
	thrust.tween_property(kat, "position:x", hilt_x, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await thrust.finished
	_sound("res://assets/sfx/gore/stab.ogg", 1.0)
	shake = 0.35
	hero.anim(&"stabbed", true)
	hero.sprite.pause()
	hero.sprite.frame = 0
	create_tween().tween_property(wet, "color:a", 0.9, 0.3)
	var front := Vector2(hero.gpos.x - back * 30.0, gut_y)
	_splatter(front, 22, Color(0.66, 0.02, 0.04), hero.gpos.y + 4.0, 1.0)
	_pool(Vector2(hero.gpos.x, hero.gpos.y + 4.0), Color(0.5, 0.01, 0.03), 14.0, 9.0)
	# held on the blade a moment, shaking
	for i in 6:
		hero.sprite.position.x = (1.0 if i % 2 == 0 else -1.0)
		await get_tree().create_timer(0.09).timeout
	hero.sprite.position.x = 0.0
	# she lets go: the katana stays in him, through his stomach, all the way down to the floor
	# (Martín 2026-12-30). Each collapse frame puts the blade back through his gut (GUT: the gut's
	# pixel in that mm_stabbed frame, DIR: the blade's way through him, in frame terms, facing right).
	# Kept under him in z, so his body hides the length inside him; once he's folded over it points
	# down, the hilt standing out of his back and the point driven into the concrete under him.
	const GUT := [Vector2(74, 59), Vector2(72, 66), Vector2(79, 67), Vector2(85, 77), Vector2(84, 72), Vector2(84, 77), Vector2(84, 78), Vector2(102, 91)]
	const DIR := [Vector2(1, 0.04), Vector2(1, 0.1), Vector2(1, 0.14), Vector2(1, 0.12), Vector2(1, 0.08), Vector2(1, 0.12), Vector2(0.35, 1), Vector2(0.18, 1)]
	var fl := 1.0 if not hero.sprite.flip_h else -1.0
	var floor_y := hero.gpos.y + 3.0
	var seat := func(f: int) -> void:
		var g: Vector2 = GUT[f]
		var tex_c := Vector2(72, 50)
		var loc: Vector2 = hero.sprite.offset + Vector2((g.x - tex_c.x) * fl, g.y - tex_c.y)
		var gp := world.to_local(hero.sprite.to_global(loc))
		var d: Vector2 = DIR[f]
		d = Vector2(d.x * fl, d.y).normalized()
		var along := 60.0    # how far down the blade his gut sits (the thrust left it ~60 px from the guard)
		if d.y > 0.5:        # pointing down: the tip just into the floor under him
			along = clampf(140.0 - (floor_y + 4.0 - gp.y) / d.y, 40.0, 124.0)
			# only the steel under his back is bloody, not the length standing up out of it
			wet.polygon = PackedVector2Array([Vector2(along - 4.0, -2.5), Vector2(128, -1.5), Vector2(142, 1), Vector2(128, 3), Vector2(along - 4.0, 2.5)])
		kat.scale = Vector2.ONE
		kat.rotation = d.angle()
		kat.position = gp - d * along
	seat.call(0)
	# she steps back off the hilt, leaving it in him
	var off := create_tween()
	off.tween_property(j, "position:x", j.position.x + back * 26.0, 0.35).set_trans(Tween.TRANS_SINE)
	_sound("res://assets/sfx/gore/squish_1.ogg", -8.0)
	_splatter(front, 8, Color(0.66, 0.02, 0.04), hero.gpos.y + 4.0, 0.5)
	# he goes down on it: doubled over, staggering, one knee, both knees, slumped, tipping, on his face
	var hold := [0.32, 0.26, 0.3, 0.42, 0.5, 0.16, 0.0]
	for f in range(1, 8):
		hero.sprite.frame = f
		seat.call(f)
		if f == 3 or f == 4:
			_sfx("fall", -14.0, 1.4)   # a knee hits the floor
		if f == 6:
			_sound("res://assets/sfx/gore/squish_0.ogg", -6.0)   # the point grinds into the floor
		if f == 7:
			_sfx("fall", -4.0, 0.9)   # his body on the concrete
			shake = 0.2
		if hold[f - 1] > 0.0:
			await get_tree().create_timer(hold[f - 1]).timeout
	# lying face down, pinned: the blood comes out from under him and runs down the blade
	var under := Vector2(hero.gpos.x + fl * 34.0, hero.gpos.y + 2.0)
	_pool(under, Color(0.5, 0.01, 0.03), 30.0, 12.0)
	_bleed(Vector2(hero.gpos.x + fl * 34.0, hero.gpos.y - 6.0), hero.gpos.y + 4.0)
	for d in 8:   # it seeps out round the wound in his back
		_splatter(kat.position + Vector2.from_angle(kat.rotation) * 86.0, 1, Color(0.6, 0.02, 0.04), hero.gpos.y + 6.0, 0.15)
		await get_tree().create_timer(0.3).timeout


func _bleed(at: Vector2, floor_y: float) -> void:
	for i in 40:
		if not is_instance_valid(self):
			return
		_splatter(at + Vector2(_rng.randf_range(-6, 6), _rng.randf_range(-6, 10)), 2, Color(0.62, 0.02, 0.04), floor_y, 0.35)
		await get_tree().create_timer(0.25).timeout


## A new stage under the black, no elevator (the temple after the stab).
func _to_stage(id: String) -> void:
	_next_stage(id)
	_actors.clear()
	_ink = null
	if _elev != null:
		(_elev.get_meta("holder") as Node2D).visible = false
	var x0 := float(stage.get("start_x", 300.0))
	hero.gpos = Vector2(x0, (floor_band.x + floor_band.y) / 2.0)
	cam_x = clampf(x0 - VIEW.x * 0.4, 0.0, stage_w - VIEW.x)
	cam_lo = cam_x
	_set_cam_hi()
	_place_all()


## A still picture from the cast standing in for Martin (the bandaged Masked Minion on his mat),
## feet where he is.
func _prop(id: String) -> void:
	var a := _actor(id)
	a.position = Vector2(hero.gpos.x, hero.gpos.y)
	a.z_index = int(hero.gpos.y)


func _ko() -> void:
	var b: Label = _hud["big"]
	b.text = "K.O."
	_sfx("ko", -4.0)
	await get_tree().create_timer(1.6).timeout
	b.text = ""
	ended.emit(false)


# ------------------------------------------------------------------ coins, effects, HUD

## Martín 2026-12-30: once Martin's under "below" of his HP, some of a foe's silver drops as health
## packs instead, more the lower he is (brawler.json rules "health_packs").
func _pack_chance() -> float:
	var hp_rule: Dictionary = _rule("health_packs")
	var frac := float(hero.hp) / float(maxi(1, hero.max_hp))
	var below := float(hp_rule.get("below", 0.75))
	if frac >= below:
		return 0.0
	# from "chance_min" just under the line up to "chance_max" near empty
	return lerpf(float(hp_rule.get("chance_min", 0.3)), float(hp_rule.get("chance_max", 0.75)), 1.0 - frac / below)


func _drop_coin(at: Vector2, pack := false) -> void:
	var n := Node2D.new()
	if pack:
		# a little first-aid box: dark edge, white case, red cross
		n.draw.connect(func() -> void:
			n.draw_rect(Rect2(-11, -9, 22, 18), Color(0.2, 0.08, 0.1))
			n.draw_rect(Rect2(-9, -7, 18, 14), Color(0.97, 0.95, 0.92))
			n.draw_rect(Rect2(-2, -5, 4, 10), Color(0.9, 0.1, 0.18))
			n.draw_rect(Rect2(-5, -2, 10, 4), Color(0.9, 0.1, 0.18))
			n.draw_rect(Rect2(-4, -10, 8, 3), Color(0.2, 0.08, 0.1)))
	else:
		n.draw.connect(func() -> void:
			n.draw_circle(Vector2.ZERO, 9.0, Color(0.25, 0.25, 0.3))
			n.draw_circle(Vector2.ZERO, 7.0, COIN_COL)
			n.draw_rect(Rect2(-2, -4, 3, 8), Color(1, 1, 1)))
	world.add_child(n)
	coins.append({"node": n, "g": at + Vector2(0, _rng.randf_range(-12, 12)), "h": 60.0,
		"vh": _rng.randf_range(350, 560), "vx": _rng.randf_range(-150, 150), "age": 0.0, "pack": pack})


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
		if not c.get("pack", false):
			n.scale.x = absf(cos(c["age"] * 6.0))   # spinning (silver; packs just bounce)
		var near := absf(hero.gpos.x - c["g"].x) < 50.0 and absf(hero.gpos.y - c["g"].y) < 34.0
		if c.get("pack", false) and hero.hp >= hero.max_hp:
			near = false   # full: a pack stays on the floor for later
		if c["age"] > 0.5 and near:
			coins.erase(c)
			n.queue_free()
			if c.get("pack", false):
				var heal := int(ceil(hero.max_hp * float((_rule("health_packs") as Dictionary).get("heal", 0.15))))
				var got := mini(heal, hero.max_hp - hero.hp)
				hero.hp += got
				_set_bar(_hud["hp"], hero.hp, hero.max_hp)
				hero.flash(Color(0.8, 2.2, 1.0))
				_float(hero, "+%d" % got, Color(0.5, 1, 0.55))
				_sfx("coin", -8.0, 1.0)
				continue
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


# ------------------------------------------------------------------ the boss's moves (Titan)
## A foe with a "moveset" (brawler.json) picks a move each time it's ready, weighted, from the ones
## that make sense where the hero is ("when": "near" / "far" / "any"). Every move shows its wind-up
## pose (the anim's first frame, blinking red) for "windup" s so it can be read:
##   "kind": "melee"  the anim plays, the hit lands at frame "hit_frame" if the hero's in "reach"
##   "kind": "slam"   both fists into the floor: a shockwave "reach" px both ways along the floor;
##                    jump over it
##   "kind": "charge" a shoulder charge straight along his line of the floor at "speed": step up or
##                    down out of it; he's left winded for "recover" s after (hit him then)
##   "kind": "flex"   he shows off for "time" s ("line" floats over him): free hits, and they hurt more
func _boss_pick(f: FIGHTER) -> void:
	var dx := absf(hero.gpos.x - f.gpos.x)
	var dy := absf(hero.gpos.y - f.gpos.y)
	var near := dx < 170.0 and dy < LANE
	var pool: Array = []
	var total := 0.0
	for m: Dictionary in f.spec["moveset"]:
		var when := String(m.get("when", "any"))
		if (when == "near" and not near) or (when == "far" and near):
			continue
		if m.has("range") and (dx < float(m["range"][0]) or dx > float(m["range"][1]) or dy > LANE * 1.5):
			continue   # a move that only makes sense at some distance (the Fuse's dive, the Zap Bot's bolt)
		pool.append(m)
		total += float(m.get("weight", 1.0))
	if pool.is_empty():
		f.cooldown = 0.25   # nothing fits from here: walk on a moment before looking again
		return
	var roll := _rng.randf() * total
	var mv: Dictionary = pool[0]
	for m: Dictionary in pool:
		roll -= float(m.get("weight", 1.0))
		if roll <= 0.0:
			mv = m
			break
	f.face(int(signf(hero.gpos.x - f.gpos.x)) if dx > 4.0 else f.facing)
	f.move = mv.duplicate()
	f.hit_done = false
	f.attacks += 1
	f.set_state(&"move")
	f.anim(StringName(mv["anim"]), true)
	f.sprite.pause()   # the wind-up pose, held
	f.sprite.frame = 0


func _boss_move_step(f: FIGHTER, delta: float) -> void:
	var mv: Dictionary = f.move
	var kind := String(mv.get("kind", "melee"))
	var wind := float(mv.get("windup", 0.5))
	if f.state == &"move" and f.t < wind:
		f.tell(int(f.t * 12.0) % 2 == 0)
		if kind == "charge":
			f.face(int(signf(hero.gpos.x - f.gpos.x)) if absf(hero.gpos.x - f.gpos.x) > 4.0 else f.facing)
		return
	match kind:
		"melee", "slam":
			if f.sprite.is_playing() == false and not f.hit_done and f.t - delta < wind + 0.001:
				f.tell(false)
				f.sprite.play()
				_sfx("whoosh", -10.0, 0.8)
			var fps := f.sprite.sprite_frames.get_animation_speed(f.sprite.animation)
			if not f.hit_done and f.t >= wind + float(mv.get("hit_frame", 1)) / fps:
				f.hit_done = true
				_foe_lands(f, {"dmg": int(mv.get("dmg", 10)), "reach": float(mv.get("reach", 130)),
					"knock": bool(mv.get("knock", kind == "slam")), "slam": kind == "slam"})
			if f.t >= wind + float(f.sprite.sprite_frames.get_frame_count(f.sprite.animation)) / fps + float(mv.get("recover", 0.3)):
				_boss_done(f)
		"charge":
			if f.state == &"move":
				f.tell(false)
				f.set_state(&"charge")
				f.anim(StringName(mv.get("run_anim", mv["anim"])), true)
				f.set_meta("charge_from", f.gpos.x)
				_sfx("whoosh", -6.0, 0.6)
				return
			if not f.hit_done:
				f.gpos.x += f.facing * float(mv.get("speed", 720.0)) * delta
				shake = maxf(shake, 0.04)
				if _connects(f, hero, 70.0) and hero.state not in [&"down", &"getup", &"dead"] and hero.invuln <= 0.0:
					f.hit_done = true
					_foe_lands(f, {"dmg": int(mv.get("dmg", 14)), "reach": 200.0, "knock": true, "slam": false})
				var lo := cam_x + 60.0
				var hi := cam_x + VIEW.x - 60.0
				var gone := absf(f.gpos.x - float(f.get_meta("charge_from"))) > float(mv.get("distance", 700.0))
				if gone or f.gpos.x <= lo or f.gpos.x >= hi:
					f.hit_done = true
					f.set_meta("winded", 0.0)
					f.anim(&"idle", true)
					shake = maxf(shake, 0.2)
					_sfx("slam", -10.0, 1.2)
			else:
				# winded after the charge: free hits
				f.set_meta("winded", float(f.get_meta("winded", 0.0)) + delta)
				if float(f.get_meta("winded")) >= float(mv.get("recover", 0.9)):
					_boss_done(f)
		"laser":
			# LASER VISION: a beam from his eyes across everything in front of him, the whole floor
			# deep, for "time" s. The only way out is round the back of him (Martín).
			if f.state == &"move":
				f.tell(false)
				f.set_state(&"laser")
				f.anim(StringName(mv.get("anim", "idle")), true)
				f.set_meta("laser_tick", 0.0)
				_laser_fx(f, float(mv.get("time", 1.8)))
				_sound("res://assets/sfx/bot_laser.wav", -2.0, 0.6)
				return
			f.set_meta("laser_tick", float(f.get_meta("laser_tick", 0.0)) - delta)
			var in_front := signf(hero.gpos.x - f.gpos.x) == float(f.facing) and absf(hero.gpos.x - f.gpos.x) > 30.0
			if in_front and float(f.get_meta("laser_tick")) <= 0.0 and hero.state not in [&"down", &"getup", &"dead"] and hero.invuln <= 0.0:
				f.set_meta("laser_tick", 0.35)
				var first := not f.hit_done
				f.hit_done = true
				_foe_lands(f, {"dmg": int(mv.get("dmg", 6)), "reach": 4000.0, "knock": first, "slam": false})
			if f.t >= float(mv.get("time", 1.8)):
				_boss_done(f)
		"zap":
			# ZAP BOLT (the Zap Bot, Martín 2026-12-30): the coil gun fires a bolt that crackles along
			# his line of the floor. Step up or down out of its line, or jump it.
			if f.sprite.is_playing() == false and not f.hit_done and f.t - delta < wind + 0.001:
				f.tell(false)
				f.sprite.play()
			var zfps := f.sprite.sprite_frames.get_animation_speed(f.sprite.animation)
			if not f.hit_done and f.t >= wind + float(mv.get("hit_frame", 1)) / zfps:
				f.hit_done = true
				_zap_bolt(f, mv)
			if f.t >= wind + float(f.sprite.sprite_frames.get_frame_count(f.sprite.animation)) / zfps + float(mv.get("recover", 0.3)):
				_boss_done(f)
		"dive":
			# DIVE BOMB (the Fuse): after the glow it flings itself head first along its line of the
			# floor; if it hits him it goes off (and that's the end of the Fuse), if it misses it skids
			# and lies there dazed for "recover" s.
			if not mv.has("_going"):
				f.tell(false)
				mv["_going"] = true
				mv["_dazed"] = 0.0
				f.set_meta("charge_from", f.gpos.x)
				f.anim(StringName(mv.get("run_anim", "charge")), true)
				_sound("res://assets/sfx/bot_short.wav", -8.0, 1.4)
				return
			if not f.hit_done:
				f.gpos.x += f.facing * float(mv.get("speed", 620.0)) * delta
				if _connects(f, hero, 60.0) and hero.state not in [&"down", &"getup", &"dead"] and hero.invuln <= 0.0:
					f.hit_done = true
					_foe_lands(f, {"dmg": int(mv.get("dmg", 12)), "reach": 200.0, "knock": true, "slam": false})
					_fuse_blows(f)
					return
				var gone := absf(f.gpos.x - float(f.get_meta("charge_from"))) > float(mv.get("distance", 520.0))
				var edge := (f.facing < 0 and f.gpos.x <= cam_x + 40.0) or (f.facing > 0 and f.gpos.x >= cam_x + VIEW.x - 40.0)
				if gone or edge:
					f.hit_done = true
					f.anim(&"hurt", true)
					_dust(f)
					_sfx("fall", -10.0, 1.5)
			else:
				mv["_dazed"] = float(mv["_dazed"]) + delta
				if float(mv["_dazed"]) >= float(mv.get("recover", 1.0)):
					_boss_done(f)
		"flex":
			if f.state == &"move":
				f.tell(false)
				f.set_state(&"flex")
				f.anim(StringName(mv["anim"]), true)
				if mv.has("line"):
					var l := _text(world, f.position + Vector2(-110, -300), 14, String(mv["line"]), Color(1, 0.85, 0.7))
					l.z_index = 4001
					var tw := create_tween()
					tw.tween_interval(float(mv.get("time", 1.6)))
					tw.tween_property(l, "modulate:a", 0.0, 0.3)
					tw.tween_callback(l.queue_free)
			elif f.t >= float(mv.get("time", 1.6)):
				_boss_done(f)


## The laser's look: his eyes flare, a red beam with a white-hot core from his eyes to the edge of the
## screen, and the floor in front of him lit red (that's where it hurts).
func _laser_fx(f: FIGHTER, t: float) -> void:
	var dh := float(f.spec.get("drawn_height", 230.0))
	var eye_at: Array = f.move.get("eye", [0.07, 0.86])
	var eye := Vector2(f.facing * dh * float(eye_at[0]), -dh * float(eye_at[1]))
	var bc: Array = f.move.get("beam", [1.0, 0.15, 0.2])   # the Floodlight's SPOTLIGHT is white-yellow
	var beam_col := Color(bc[0], bc[1], bc[2])
	var holder := Node2D.new()
	holder.z_index = 3500
	holder.z_as_relative = false
	world.add_child(holder)
	var floor_glow := Polygon2D.new()
	floor_glow.color = Color(beam_col.r, beam_col.g * 0.7, beam_col.b * 0.6, 0.0)
	holder.add_child(floor_glow)
	var beam := Line2D.new()
	beam.width = 18.0
	beam.default_color = Color(beam_col, 0.85)
	beam.begin_cap_mode = Line2D.LINE_CAP_ROUND
	holder.add_child(beam)
	var core := Line2D.new()
	core.width = 6.0
	core.default_color = Color(1, 0.95, 0.95)
	holder.add_child(core)
	var flare := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in 12:
		pts.append(Vector2(cos(TAU * i / 12.0), sin(TAU * i / 12.0)) * (20.0 if i % 2 == 0 else 8.0))
	flare.polygon = pts
	flare.color = Color(1, 0.9, 0.9)
	holder.add_child(flare)
	var e := 0.0
	while e < t and is_instance_valid(f) and f.state == &"laser":
		var dt := get_process_delta_time()
		e += dt
		var from := f.position + eye
		var to_x := cam_x + (VIEW.x + 40.0 if f.facing > 0 else -40.0)
		var wob := sin(e * 40.0) * 2.0
		beam.points = PackedVector2Array([from, Vector2(to_x, from.y + wob)])
		core.points = beam.points
		beam.width = 16.0 + sin(e * 30.0) * 4.0
		flare.position = from
		flare.rotation += dt * 9.0
		var x0 := f.gpos.x + f.facing * 30.0
		floor_glow.polygon = PackedVector2Array([Vector2(x0, floor_band.x - 10.0), Vector2(to_x, floor_band.x - 10.0), Vector2(to_x, floor_band.y + 10.0), Vector2(x0, floor_band.y + 10.0)])
		floor_glow.color.a = 0.16 + 0.06 * sin(e * 20.0)
		shake = maxf(shake, 0.05)
		await get_tree().process_frame
	holder.queue_free()


func _boss_done(f: FIGHTER) -> void:
	f.tell(false)
	f.set_state(&"idle")
	f.anim(&"idle")
	var cd: Array = f.spec.get("cooldown", [0.8, 1.6])
	f.cooldown = _rng.randf_range(cd[0], cd[1])


# ------------------------------------------------------------------ the comic intro (Titan)
## Martín's script, after the transformation: the party watches from the back wall, Titan's still a
## drawing (his cutout, no AI). Lines; then free roam with PUNCH: U blinking until Martin hits him;
## lines; the drawing shakes and pops into the animated Titan; one more line; health bars in and FIGHT!
## spec: {"cutout": png, "foe": key, "at": [x, y], "lines_a", "lines_b", "lines_c"}
func _comic_intro(host: Node, spec: Dictionary) -> void:
	var lvl: Node = host.get("level") if host.get("level") != null else (host if host.has_method("say_lines") else null)
	var talk: CanvasLayer = lvl.get("_talk_box") if lvl != null else null
	_lvl = lvl
	_intro_spec = spec
	var talk_layer := talk.layer if talk != null else 0
	if talk != null:
		talk.layer = layer + 5   # the talk box over the brawler
	var hud: Control = _hud["root"]
	hud.visible = false
	# the party, watching from the back wall on the left
	_spawn_watchers()
	var watchers: Array = _party
	# and his girlfriend, the hot girl, at the back on the right, doing her idle ("girl" in the spec)
	if spec.has("girl"):
		var g: Dictionary = spec["girl"]
		var sf := SpriteFrames.new()
		sf.set_animation_speed(&"default", float(g.get("fps", 4)))
		for fp: String in g["frames"]:
			sf.add_frame(&"default", load(fp))
		if g.has("walk"):
			sf.add_animation(&"walk")
			for fp: String in g["walk"]:
				sf.add_frame(&"walk", load(fp))
		var gs := AnimatedSprite2D.new()
		gs.sprite_frames = sf
		gs.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		gs.centered = true
		var gh := float(sf.get_frame_texture(&"default", 0).get_height())
		gs.offset = Vector2(0, -gh / 2.0)
		gs.scale = Vector2.ONE * float(g.get("scale", 0.68))
		gs.flip_h = bool(g.get("flip", false))
		gs.position = Vector2(cam_x + float(g.get("x", 940)), floor_band.x - 2.0)
		gs.z_index = int(gs.position.y) - 1
		world.add_child(gs)
		_girl = gs
		# still her flat drawing until Titan pops to life; she comes alive with him (Martín)
		if g.has("drawing"):
			var dt: Texture2D = load(String(g["drawing"]))
			sf.add_animation(&"drawing")
			sf.add_frame(&"drawing", dt)
			gs.play(&"drawing")
		else:
			gs.play()
	hero.gpos.x = maxf(hero.gpos.x, cam_x + 330.0)
	# Titan, still a drawing
	var key := String(spec.get("foe", "titan"))
	var f: FIGHTER = FIGHTER.new()
	f.setup(key, data["foes"][key])
	var at: Array = spec.get("at", [720, 500])
	f.gpos = Vector2(cam_x + float(at[0]), float(at[1]))   # "at": screen x
	f.face(-1)
	f.side = 1
	world.add_child(f)
	var cut := Sprite2D.new()
	cut.texture = load(String(spec["cutout"]))
	cut.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	cut.centered = true
	cut.offset = Vector2(0, -cut.texture.get_height() / 2.0)
	cut.scale = Vector2.ONE * float(data["foes"][key].get("drawn_height", 230.0)) / cut.texture.get_height()
	cut.flip_h = true   # he faces Martin
	f.add_child(cut)
	f.sprite.visible = false
	f.set_meta("cutout", cut)
	f.set_meta("intro_boss", true)
	f.set_meta("drawing", String(spec["cutout"]))   # what he turns back into when he's beaten
	f.set_meta("drawing_scale", cut.scale.x)
	foes.append(f)
	_place_all()
	await get_tree().create_timer(0.8).timeout
	if lvl != null:
		await lvl.say_lines(spec.get("lines_a", []))
	# free roam: PUNCH: U, blinking, until he's been hit
	var hint := _text(hud.get_parent(), Vector2(0, 470), 22, "PUNCH:  " + Game.punch_button_name(), Color(1, 1, 0.5))
	hint.size = Vector2(VIEW.x, 30)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_constant_override("outline_size", 8)
	var blink := create_tween().set_loops()
	blink.tween_property(hint, "modulate:a", 0.25, 0.4)
	blink.tween_property(hint, "modulate:a", 1.0, 0.4)
	wave_on = true   # the camera stays put
	running = true
	while int(f.get_meta("cutout_hits", 0)) == 0:
		await get_tree().process_frame
	await get_tree().create_timer(0.5).timeout
	running = false
	blink.kill()
	hint.queue_free()
	hero.set_state(&"idle")
	hero.anim(&"idle", true)
	if lvl != null:
		await lvl.say_lines(spec.get("lines_b", []))
	# the drawing shakes a little ... and pops into the animated Titan
	var base := cut.position
	for i in 14:
		cut.position = base + Vector2(_rng.randf_range(-5, 5), _rng.randf_range(-3, 3))
		await get_tree().create_timer(0.05).timeout
	cut.position = base
	_sfx("heavy", -2.0, 0.7)
	shake = 0.3
	var pop := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in 24:
		var r := 150.0 * (1.0 if i % 2 == 0 else 0.45)
		pts.append(Vector2(cos(TAU * i / 24.0), sin(TAU * i / 24.0)) * r)
	pop.polygon = pts
	pop.color = Color(1, 1, 1)
	pop.position = f.position + Vector2(0, -120)
	pop.z_index = 4000
	world.add_child(pop)
	var tw := create_tween().set_parallel()
	tw.tween_property(pop, "scale", Vector2.ONE * 1.8, 0.3)
	tw.tween_property(pop, "modulate:a", 0.0, 0.3)
	tw.chain().tween_callback(pop.queue_free)
	cut.queue_free()
	f.remove_meta("cutout")
	if _girl != null:
		_girl.play(&"default")
		_pop_burst(_girl.position + Vector2(0, -70), 0.6)
	f.sprite.visible = true
	f.anim(&"idle", true)
	f.hp = f.max_hp
	f.cooldown = 1.2
	await get_tree().create_timer(0.9).timeout
	if lvl != null:
		await lvl.say_lines(spec.get("lines_c", []))
	# the health bars come in: Martin's on the left, Titan's on the right, and FIGHT!
	hud.visible = true
	hud.modulate.a = 0.0
	create_tween().tween_property(hud, "modulate:a", 1.0, 0.4)
	_set_bar(_hud["hp"], 0, hero.max_hp)
	_show_foe(f)
	_set_bar(_hud["foe_hp"], 0, f.max_hp)
	await get_tree().create_timer(0.3).timeout
	(_hud["hp"].get_meta("fill") as ColorRect).size.x = 0.0
	create_tween().tween_property(_hud["hp"].get_meta("fill"), "size:x", (_hud["hp"] as ColorRect).size.x, 0.8)
	create_tween().tween_property(_hud["hp"].get_meta("lag"), "size:x", (_hud["hp"] as ColorRect).size.x, 0.8)
	create_tween().tween_property(_hud["foe_hp"].get_meta("fill"), "size:x", (_hud["foe_hp"] as ColorRect).size.x, 0.8)
	create_tween().tween_property(_hud["foe_hp"].get_meta("lag"), "size:x", (_hud["foe_hp"] as ColorRect).size.x, 0.8)
	await get_tree().create_timer(0.9).timeout
	await _card("BOSS  -  " + f.display_name, "FIGHT!")
	if talk != null:
		talk.layer = talk_layer


# ------------------------------------------------------------------ the elevator (stage "exit")
## A stage with "exit": {"x", "next", "tex", "doors": [x0, y0, x1, y1], "scale"} ends in an elevator at
## level x (its middle; it stands at the back of the floor). Once the last wave's down, GO! points
## to it; walking up to it locks the screen, Martin steps in, the doors shut, the car rumbles down
## and the next stage starts with him stepping out of the same elevator (its "arrive" block).

func _exit_x() -> float:
	return float((stage.get("exit", {}) as Dictionary).get("x", stage_w - 300.0))


## Where Martin stands in the car: on its sill, just above the bottom of the doors.
func _sill_y() -> float:
	var ex: Dictionary = stage.get("exit", stage.get("arrive", {}))
	var d: Array = ex.get("doors", [0.2, 0.18, 0.8, 0.97])
	var tex: Texture2D = load(String(ex["tex"])) if ex.has("tex") else null
	var h: float = (tex.get_height() if tex != null else 330.0) * float(ex.get("scale", 1.0))
	return _elev.position.y - (1.0 - float(d[3])) * h - 3.0


func _build_elevator() -> void:
	_elev = null
	_elev_doors.clear()
	var ex: Dictionary = stage.get("exit", stage.get("arrive", {}))
	if ex.is_empty():
		return
	var tex: Texture2D = load(String(ex["tex"])) if ex.has("tex") and ResourceLoader.exists(String(ex["tex"])) else null
	var sc := float(ex.get("scale", 1.0))
	_elev = Node2D.new()
	var x := float(ex.get("x", stage_w - 300.0))
	# "base_y": where its sill meets the picture's back wall (Martín: it floated in front of the lair's
	# wall); "tint" darkens it to the stage's light
	_elev.position = Vector2(x, float(ex.get("base_y", floor_band.x + 6.0)))
	_elev.z_index = int(_elev.position.y) - 70     # behind everyone on the floor and Martin in the car
	world.add_child(_elev)
	if ex.has("tint"):
		var tn: Array = ex["tint"]
		_elev.modulate = Color(float(tn[0]), float(tn[1]), float(tn[2]))
	# a soft contact shadow where it stands, so it sits on the floor
	var sh := Polygon2D.new()
	var spts := PackedVector2Array()
	var shw := 0.58 * float((tex.get_width() if tex != null else 260.0)) * sc
	for i in 24:
		var a := TAU * i / 24.0
		spts.append(Vector2(cos(a) * shw, sin(a) * 10.0 + 2.0))
	sh.polygon = spts
	sh.color = Color(0, 0, 0, 0.45)
	sh.z_index = -1
	_elev.add_child(sh)
	var size := Vector2(260, 330)
	if tex != null:
		var spr := Sprite2D.new()
		spr.texture = tex
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		spr.centered = false
		spr.scale = Vector2.ONE * sc
		size = tex.get_size() * sc
		spr.position = Vector2(-size.x / 2.0, -size.y)
		_elev.add_child(spr)
	# the doors: two steel halves in a clipped box over the car's opening, slid open into the frame
	var d: Array = ex.get("doors", [0.2, 0.18, 0.8, 0.97])   # opening, as fractions of the picture
	var box := Control.new()
	box.clip_contents = true
	box.position = Vector2(-size.x / 2.0 + d[0] * size.x, -size.y + d[1] * size.y)
	box.size = Vector2((d[2] - d[0]) * size.x, (d[3] - d[1]) * size.y)
	var holder := Node2D.new()
	holder.z_index = 2000          # in front of Martin while he rides
	holder.z_as_relative = false
	holder.position = _elev.position
	holder.visible = false
	world.add_child(holder)
	holder.add_child(box)
	# each half is the picture's own slid-open door slab ("slabs": left and right, fractions across the
	# picture), stretched to half the opening; plain steel if there's no picture
	var slabs: Array = ex.get("slabs", [[0.139, 0.294], [0.70, 0.882]])
	for side in [-1, 1]:
		var half: Control
		if tex != null:
			var at := AtlasTexture.new()
			at.atlas = tex
			var sl: Array = slabs[0 if side < 0 else 1]
			var tw := tex.get_width()
			var th := tex.get_height()
			at.region = Rect2(float(sl[0]) * tw, float(d[1]) * th, (float(sl[1]) - float(sl[0])) * tw, (float(d[3]) - float(d[1])) * th)
			var tr := TextureRect.new()
			tr.texture = at
			tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_SCALE
			half = tr
		else:
			var cr := ColorRect.new()
			cr.color = Color(0.36, 0.37, 0.36)
			half = cr
		half.size = Vector2(box.size.x / 2.0, box.size.y)
		half.position = Vector2(0.0 if side < 0 else box.size.x / 2.0, 0)
		box.add_child(half)
		var seam := ColorRect.new()
		seam.color = Color(0.12, 0.12, 0.12)
		seam.size = Vector2(4, box.size.y)
		seam.position = Vector2(half.size.x - 4.0 if side < 0 else 0.0, 0)
		half.add_child(seam)
		half.set_meta("open_x", -half.size.x if side < 0 else box.size.x)
		half.set_meta("shut_x", half.position.x)
		half.position.x = half.get_meta("open_x")
		_elev_doors.append(half)
	_elev.set_meta("holder", holder)


func _doors(shut: bool, t: float) -> void:
	if _elev == null:
		return
	(_elev.get_meta("holder") as Node2D).visible = true
	var tw := create_tween().set_parallel()
	for half: Node in _elev_doors:
		tw.tween_property(half, "position:x", float(half.get_meta("shut_x" if shut else "open_x")), t) \
				.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	_sfx("slam" if shut else "whoosh", -10.0, 0.7)
	await tw.finished


func _exit_check() -> void:
	if not _to_exit or wave_on or _elev == null:
		return
	if absf(hero.gpos.x - _exit_x()) < 70.0 and hero.on_floor() and hero.state in [&"idle", &"walk"]:
		ended.emit(true)


## Martin walks into the car, the doors shut, the screen shakes and goes dark as it drops, and the
## next stage ("exit" "next") builds round him stepping out of its elevator.
func _ride_elevator() -> void:
	_to_exit = false
	var ex: Dictionary = stage["exit"]
	(_hud["go"] as Label).visible = false
	# into the car: to the middle of it, at the back of the floor, then turn to face out
	hero.set_state(&"walk")
	hero.anim(&"walk", true)
	hero.face(1 if _exit_x() > hero.gpos.x else -1)
	hero.set_meta("free_y", true)
	var into := create_tween()
	into.tween_property(hero, "gpos", Vector2(_exit_x(), _sill_y()), 0.7)
	# the party piles into the car behind him
	var crew: Array = _party.filter(func(m: Variant) -> bool: return is_instance_valid(m))
	for i in crew.size():
		var m: PartyMember = crew[i]
		m.scripted = true
		var to := Vector2(_exit_x() - 60.0 + i * 50.0, _sill_y() - 2.0)
		m.face(1 if to.x > m.position.x else -1)
		if m.sprite.sprite_frames.has_animation(&"walk"):
			m.sprite.play(&"walk")
		var t := create_tween()
		t.tween_property(m, "position", to, clampf(m.position.distance_to(to) / 260.0, 0.4, 2.2))
		t.tween_callback(func() -> void:
			m.sprite.play(&"idle")
			m.face(1))
		m.z_index = hero.z_index - 1
	await into.finished
	hero.set_state(&"idle")
	hero.anim(&"idle", true)
	await get_tree().create_timer(0.3).timeout
	for m: Variant in crew:   # wait for the last of them
		while is_instance_valid(m) and (m as PartyMember).sprite.animation == &"walk":
			await get_tree().process_frame
	await _doors(true, 0.8)
	for m: Variant in crew:
		if is_instance_valid(m):
			(m as Node2D).visible = false
	_sfx("slam", -6.0, 0.6)
	shake = 0.4
	await get_tree().create_timer(0.5).timeout
	# going down: a long rumble, the whole picture sliding up, then dark
	var dark := ColorRect.new()
	dark.color = Color.BLACK
	dark.size = VIEW
	dark.z_index = 4000             # over the elevator and its doors too
	dark.z_as_relative = false
	dark.modulate.a = 0.0
	add_child(dark)
	var down := create_tween().set_parallel()
	down.tween_property(self, "_drop", -VIEW.y * 0.35, 2.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	down.tween_property(dark, "modulate:a", 1.0, 2.0).set_delay(0.4)
	for i in 6:
		_sfx("fall", -14.0, 0.5)
		shake = 0.15
		await get_tree().create_timer(0.38).timeout
	if down.is_valid() and down.is_running():   # a slow frame can finish it during the rumble loop: awaiting then hangs
		await down.finished
	await get_tree().create_timer(0.6).timeout
	# the next stage, built round him
	_next_stage(String(ex["next"]))
	await get_tree().create_timer(0.3).timeout
	_sfx("slam", -8.0, 0.5)
	shake = 0.3
	await create_tween().tween_property(dark, "modulate:a", 0.0, 0.6).finished
	dark.queue_free()
	await _doors(false, 0.8)
	hero.set_state(&"walk")
	hero.anim(&"walk", true)
	hero.face(1)
	var out := create_tween()
	out.tween_property(hero, "gpos", Vector2(hero.gpos.x + 110.0, (floor_band.x + floor_band.y) / 2.0), 0.8)
	await out.finished
	hero.remove_meta("free_y")
	hero.set_state(&"idle")
	hero.anim(&"idle", true)
	_spawn_watchers(Vector2(hero.gpos.x - 110.0, _sill_y()))
	await get_tree().create_timer(1.4).timeout   # they file out of the car behind him
	if _elev != null:
		(_elev.get_meta("holder") as Node2D).visible = false
	await _card("STAGE  -  " + String(stage.get("name", stage_id)), "GO!")


func _next_stage(id: String) -> void:
	stage_id = id
	stage = data["stages"][id]
	var fl: Array = stage.get("floor", [420, 580])
	floor_band = Vector2(fl[0], fl[1])
	for f in foes:
		f.queue_free()
	foes.clear()
	for c in coins:
		if c.has("node"):
			(c["node"] as Node).queue_free()
	coins.clear()
	for ch in world.get_children():
		if ch != hero:
			ch.queue_free()
	_drop = 0.0
	var tex: Texture2D = load(String(stage["bg"]))
	var bg := TextureRect.new()
	bg.texture = tex
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.size = Vector2(tex.get_width(), tex.get_height()) * float(stage.get("bg_scale", 1.0))
	bg.z_index = -1
	world.add_child(bg)
	world.move_child(bg, 0)
	stage_w = maxf(VIEW.x, bg.size.x)
	wave_i = 0
	wave_on = false
	cam_x = 0.0
	cam_lo = 0.0
	_build_elevator()
	var ar: Dictionary = stage.get("arrive", {})
	hero.gpos = Vector2(float(ar.get("x", 200.0)), _sill_y() if _elev != null else floor_band.x)
	hero.set_meta("free_y", true)
	cam_x = clampf(hero.gpos.x - VIEW.x * 0.4, 0.0, stage_w - VIEW.x)
	cam_lo = cam_x
	_set_cam_hi()
	if _elev != null:
		(_elev.get_meta("holder") as Node2D).visible = true
		for half: Node in _elev_doors:
			half.position.x = float(half.get_meta("shut_x"))
	_place_all()


# ------------------------------------------------------------------ Dr. Lightbulb's robots
## The Zap Bot's bolt (move kind "zap"): a crackling blue-white bolt from the coil gun that flies along
## his line of the floor at "speed" px/s ("bolt_range" px at most). It hits Martin if he's on that line
## (about a hit's depth, LANE) and not over it: a jump clears it.
func _zap_bolt(f: FIGHTER, mv: Dictionary) -> void:
	var dh := float(f.spec.get("drawn_height", 150.0))
	var dir := f.facing
	var lane_y := f.gpos.y
	var x := f.gpos.x + dir * dh * 0.62
	var height := dh * float(mv.get("bolt_height", 0.42))
	var spd := float(mv.get("speed", 520.0))
	var left := float(mv.get("bolt_range", 900.0))
	var dmg := int(mv.get("dmg", 7))
	_sound("res://assets/sfx/bot_short.wav", -6.0, 1.3)
	var holder := Node2D.new()
	world.add_child(holder)
	var glow := Line2D.new()
	glow.width = 16.0
	glow.default_color = Color(0.35, 0.7, 1.0, 0.45)
	holder.add_child(glow)
	var core := Line2D.new()
	core.width = 4.0
	core.default_color = Color(0.92, 0.97, 1.0)
	holder.add_child(core)
	var ball := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in 10:
		pts.append(Vector2(cos(TAU * i / 10.0), sin(TAU * i / 10.0)) * (14.0 if i % 2 == 0 else 6.0))
	ball.polygon = pts
	ball.color = Color(0.85, 0.95, 1.0)
	holder.add_child(ball)
	while left > 0.0 and running and is_instance_valid(holder):
		var dt := get_process_delta_time()
		if freeze <= 0.0:
			x += dir * spd * dt
			left -= spd * dt
		holder.z_index = int(lane_y) + 1
		var tip := Vector2(x, lane_y - height)
		var zz := PackedVector2Array()
		for i in 7:
			zz.append(tip + Vector2(-dir * i * 11.0, _rng.randf_range(-9.0, 9.0) if i > 0 else 0.0))
		glow.points = zz
		core.points = zz
		ball.position = tip
		ball.rotation += dt * 20.0
		if x < cam_x - 60.0 or x > cam_x + VIEW.x + 60.0:
			break
		if hero.alive() and hero.state not in [&"down", &"getup", &"dead"] and hero.invuln <= 0.0 \
				and absf(hero.gpos.x - x) < 34.0 and absf(hero.gpos.y - lane_y) < LANE + 8.0 and hero.h < height * 0.8:
			# it lands as the Zap Bot's hit, from where the bolt is
			if is_instance_valid(f):
				var was := f.gpos
				var was_face := f.facing
				f.gpos = Vector2(x - dir * 10.0, lane_y)
				f.facing = dir
				_foe_lands(f, {"dmg": dmg, "reach": 60.0, "knock": false, "slam": false})
				f.gpos = was
				f.facing = was_face
			hero.flash(Color(1.5, 2.2, 4.0))
			_pop_burst(tip, 0.25)
			break
		await get_tree().process_frame
	if is_instance_valid(holder):
		var tw := create_tween()
		tw.tween_property(holder, "modulate:a", 0.0, 0.08)
		tw.tween_callback(holder.queue_free)


## The Fuse goes off (it hit him with its DIVE BOMB): a flash, a bang, and it's gone.
func _fuse_blows(f: FIGHTER) -> void:
	var dh := float(f.spec.get("drawn_height", 100.0))
	_pop_burst(f.position + Vector2(0, -dh * 0.5), 0.9)
	_sound("res://assets/sfx/bot_explode.wav", -4.0, 1.2)
	shake = maxf(shake, 0.3)
	f.hp = 0
	f.set_state(&"dead")
	_foe_dies(f)
	f.visible = false   # blown to bits, not fading out
