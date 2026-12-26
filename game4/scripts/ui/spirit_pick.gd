extends CanvasLayer
## Sanjeev picks his guardian spirit (Martin): the room goes dark, coloured motes drift up, and the three
## spirits float side by side on tall cards, each with its gift. The one you're on floats forward (it
## grows, rises and glows; the others sink back and dim). A/D or the arrows (or the mouse) to look, E to
## pick, then a pop-up box asks to be sure, like the shop's (Martin: "same pop up for picking a spirit"):
## the spirit, its gift, YES / NO picked with A/D, E to choose, Q for no. Picked: it casts, a flash, the others fade away.
##   var pick = preload("res://scripts/ui/spirit_pick.gd").new(); level.add_child(pick)
##   var id: String = await pick.choose()    # "boneyard", "magna_carta" or "beamer"

signal _picked(id: String)

const FONT := preload("res://assets/fonts/PressStart2P-Regular.ttf")
const MOVE := preload("res://assets/sfx/whoosh.wav")
const BEEP := preload("res://assets/sfx/blip.wav")
const STING := preload("res://assets/sfx/spirit_chosen.wav")   # a happy jingle: picking one is a good thing (Martin)
const GIGGLE := preload("res://assets/sfx/fairy_giggle.wav")
const UI := preload("res://scripts/ui/night_ui.gd")

## id, name, art (assets/enemies/spirit_<art>_*.png), colour, gift, the gift spelled out
const SPIRITS := [
	["boneyard", "THE SPIRIT OF\nTHE BONEYARD", "katherine", Color(0.35, 1.0, 0.45), "HEALING POWERS",
		"the healing powers one can only find at night in the Boneyard"],
	["magna_carta", "THE SPIRIT OF\nTHE MAGNA CARTA", "magna_carta", Color(1.0, 0.92, 0.7), "AN ARMY TO COMMAND",
		"an army to command from the steamy bathroom"],
	["beamer", "THE SPIRIT OF\nTHE BEAMER", "imaan", Color(1.0, 0.28, 0.22), "DESTRUCTIVE POWER",
		"the destructive power of long impish nights in the Beamer"],
]
const CARD := Vector2(280, 420)
const GAP := 40.0

var _sel := 1
var _live := false
var _confirming := false
var _t := 0.0
var _dim: ColorRect
var _fx: Control             # motes and glows, drawn under the cards
var _cards: Array[Control] = []
var _sprites: Array[AnimatedSprite2D] = []
var _title: Label
var _hint: Label
var _box: Control           # the pop-up asking to be sure (drawn over everything)
var _yes := true
var _box_t0 := 0
var _flash: ColorRect
var _motes: Array = []       # [pos, vel, colour, size, life]


func _init() -> void:
	layer = 9
	_dim = ColorRect.new()
	_dim.color = Color(0.01, 0.0, 0.03, 0.0)
	_dim.size = Vector2(1024, 600)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dim)
	_fx = Control.new()
	_fx.size = Vector2(1024, 600)
	_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx.draw.connect(_draw_fx)
	add_child(_fx)
	_title = _label("CHOOSE YOUR GUARDIAN SPIRIT", 20, Color(1.0, 0.85, 0.4))
	_title.position = Vector2(0, 26)
	_title.size = Vector2(1024, 30)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.modulate.a = 0.0
	add_child(_title)
	var x0 := (1024.0 - (CARD.x * 3 + GAP * 2)) / 2.0
	for i in SPIRITS.size():
		var sp: Array = SPIRITS[i]
		var card := Control.new()
		card.size = CARD
		card.pivot_offset = CARD / 2.0
		card.position = Vector2(x0 + i * (CARD.x + GAP), 104)
		card.mouse_filter = Control.MOUSE_FILTER_STOP
		card.mouse_entered.connect(_hover.bind(i))
		card.gui_input.connect(_card_input.bind(i))
		card.draw.connect(_draw_card.bind(card, i))
		card.modulate.a = 0.0
		add_child(card)
		_cards.append(card)
		var spr := _spirit_sprite(String(sp[2]))
		spr.position = Vector2(CARD.x / 2.0, 250)
		card.add_child(spr)
		_sprites.append(spr)
		var nm := _label(String(sp[1]), 12, Color.WHITE)
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nm.add_theme_constant_override("line_spacing", 8)
		nm.position = Vector2(0, 282)
		nm.size = Vector2(CARD.x, 40)
		card.add_child(nm)
		var gift := _label(String(sp[4]), 12, sp[3])
		gift.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		gift.position = Vector2(0, 334)
		gift.size = Vector2(CARD.x, 20)
		card.add_child(gift)
		var what := _label(String(sp[5]), 8, Color(0.85, 0.85, 0.9))
		what.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		what.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		what.add_theme_constant_override("line_spacing", 6)
		what.position = Vector2(18, 362)
		what.size = Vector2(CARD.x - 36, 50)
		card.add_child(what)
	_hint = _label("A/D  CHOOSE      E  PICK", 11, Color(0.75, 0.75, 0.82))
	_hint.position = Vector2(0, 556)
	_hint.size = Vector2(1024, 20)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.modulate.a = 0.0
	add_child(_hint)
	_box = Control.new()
	_box.size = Vector2(1024, 600)
	_box.z_index = 5
	_box.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_box.mouse_filter = Control.MOUSE_FILTER_STOP
	_box.draw.connect(_draw_box)
	_box.gui_input.connect(_box_input)
	_box.visible = false
	add_child(_box)
	_flash = ColorRect.new()
	_flash.size = Vector2(1024, 600)
	_flash.color = Color(1, 1, 1, 0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flash)


func _label(text: String, fs: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", FONT)
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## Their battle art (144 x 110 frames): idle floats, cast for the pick.
func _spirit_sprite(art: String) -> AnimatedSprite2D:
	var frames := SpriteFrames.new()
	frames.remove_animation(&"default")
	for a in [["idle", [0, 1], 1000.0 / 600.0, true], ["cast", [0, 1, 2, 2, 3, 3, 3], 1000.0 / 150.0, false]]:
		var tex: Texture2D = load("res://assets/enemies/spirit_%s_%s.png" % [art, a[0]])
		frames.add_animation(a[0])
		frames.set_animation_speed(a[0], a[2])
		frames.set_animation_loop(a[0], a[3])
		for f: int in a[1]:
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(f * 144, 0, 144, tex.get_height())
			frames.add_frame(a[0], at)
	var spr := AnimatedSprite2D.new()
	spr.sprite_frames = frames
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.offset = Vector2(0, -55)
	spr.scale = Vector2(2.2, 2.2)
	spr.play(&"idle")
	return spr


## Comes up, waits for a pick, goes away. Returns the spirit's id.
func choose() -> String:
	_sound(GIGGLE, -10.0)
	var tw := create_tween()
	tw.tween_property(_dim, "color:a", 0.86, 0.7)
	tw.tween_property(_title, "modulate:a", 1.0, 0.5)
	for i in _cards.size():
		_cards[i].position.y += 40
		var ct := create_tween().set_parallel()
		ct.tween_property(_cards[i], "modulate:a", 1.0, 0.5).set_delay(0.6 + 0.18 * i)
		ct.tween_property(_cards[i], "position:y", _cards[i].position.y - 40, 0.6).set_delay(0.6 + 0.18 * i) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await get_tree().create_timer(1.4).timeout
	create_tween().tween_property(_hint, "modulate:a", 1.0, 0.4)
	_live = true
	_focus(true)
	var id: String = await _picked
	return id


func _sound(s: AudioStream, db: float, pitch := 1.0) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = s
	p.volume_db = db
	p.pitch_scale = pitch
	add_child(p)
	p.play()
	p.finished.connect(p.queue_free)


## The one you're on floats forward; the others sink back and dim.
func _focus(quiet := false) -> void:
	if not quiet:
		_sound(MOVE, -14.0, 1.4)
	for i in _cards.size():
		var on := i == _sel
		var tw := create_tween().set_parallel()
		tw.tween_property(_cards[i], "scale", Vector2.ONE * (1.13 if on else 0.9), 0.28) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(_cards[i], "modulate", Color(1, 1, 1, 1) if on else Color(0.42, 0.42, 0.5, 1), 0.25)
		_cards[i].z_index = 1 if on else 0
		_sprites[i].speed_scale = 1.6 if on else 0.8


func _hover(i: int) -> void:
	if _live and not _confirming and i != _sel:
		_sel = i
		_focus()


func _card_input(event: InputEvent, i: int) -> void:
	if not _live:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if i != _sel:
			_sel = i
			_focus()
		_press()


func _press() -> void:
	if not _confirming:
		_confirming = true
		_sound(BEEP, -8.0, 1.1)
		_hint.visible = false
		_yes = true
		_box_t0 = Time.get_ticks_msec()
		_box.visible = true
		return
	if Time.get_ticks_msec() - _box_t0 < 150:
		return   # not on the same mash that opened it
	if not _yes:
		_back_out()
		return
	_live = false
	_box.visible = false
	_chosen()


## NO (or Q): the box goes, back to looking.
func _back_out() -> void:
	_confirming = false
	_box.visible = false
	_hint.visible = true
	_sound(BEEP, -10.0, 0.8)


func _box_rects() -> Array:
	var r := Rect2(512 - 260, 300 - 130, 520, 260)
	var bw := 150.0
	var by := r.end.y - 58
	return [r, Rect2(r.get_center().x - bw - 16, by, bw, 38), Rect2(r.get_center().x + 16, by, bw, 38)]


## The pop-up, in the same look as the shop's: the screen dimmed, a box with the spirit's name and
## its gift in its colour, YES / NO.
func _draw_box() -> void:
	var T: Dictionary = UI.PAL
	var k := clampf((Time.get_ticks_msec() - _box_t0) / 90.0, 0.0, 1.0)
	_box.draw_rect(Rect2(0, 0, 1024, 600), Color(0, 0, 0, 0.55 * k))
	var rs := _box_rects()
	var full: Rect2 = rs[0]
	var r := Rect2(full.get_center() - full.size * (0.85 + 0.15 * k) / 2, full.size * (0.85 + 0.15 * k))
	UI.panel(_box, T, r)
	if k < 1.0:
		return
	var sp: Array = SPIRITS[_sel]
	var col: Color = sp[3]
	var x := r.position.x + 28
	var w := r.size.x - 56
	UI.head(_box, T, x, r.position.y + 22, "PICK THIS SPIRIT?", T["label"])
	UI.head(_box, T, x, r.position.y + 70, String(sp[1]).replace("\n", " "), col, HORIZONTAL_ALIGNMENT_CENTER, w)
	UI.text(_box, T, x, r.position.y + 110, String(sp[4]), 0, col, HORIZONTAL_ALIGNMENT_CENTER, w)
	var ly := r.position.y + 144
	for ln in UI.lines(T, String(sp[5]), w, int(T["small_fs"])):
		UI.text(_box, T, x, ly, ln, T["small_fs"], T["text"], HORIZONTAL_ALIGNMENT_CENTER, w)
		ly += 20
	for i in 2:
		var br: Rect2 = rs[1 + i]
		var on := _yes == (i == 0)
		if on:
			UI.select(_box, T, br)
		else:
			UI.inset(_box, T, br)
		UI.text(_box, T, br.position.x, br.position.y + 7, "YES" if i == 0 else "NO", 0,
			T["sel_text"] if on else T["dim"], HORIZONTAL_ALIGNMENT_CENTER, br.size.x)


func _box_input(event: InputEvent) -> void:
	if not _live or not _confirming:
		return
	var rs := _box_rects()
	if event is InputEventMouseMotion:
		for i in 2:
			if (rs[1 + i] as Rect2).has_point(event.position) and _yes != (i == 0):
				_yes = i == 0
				_sound(MOVE, -16.0, 1.6)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		for i in 2:
			if (rs[1 + i] as Rect2).has_point(event.position):
				_yes = i == 0
				_box_t0 = 0
				_press()


func _chosen() -> void:
	var id := String(SPIRITS[_sel][0])
	_sprites[_sel].play(&"cast")
	_sound(STING, -6.0)
	var tw := create_tween().set_parallel()
	tw.tween_property(_cards[_sel], "scale", Vector2.ONE * 1.25, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_cards[_sel], "position:x", (1024.0 - CARD.x) / 2.0, 0.6).set_trans(Tween.TRANS_SINE)
	for i in _cards.size():
		if i != _sel:
			tw.tween_property(_cards[i], "modulate:a", 0.0, 0.5)
			tw.tween_property(_cards[i], "position:y", _cards[i].position.y + 60, 0.5)
	# a burst of motes in its colour
	for k in 70:
		var a := randf() * TAU
		_motes.append([Vector2(512, 290), Vector2(cos(a), sin(a)) * randf_range(80, 360),
			SPIRITS[_sel][3], randf_range(2, 6), randf_range(0.8, 1.8)])
	await tw.finished
	var fl := create_tween()
	fl.tween_property(_flash, "color:a", 0.85, 0.15)
	fl.tween_property(_flash, "color:a", 0.0, 0.7)
	await get_tree().create_timer(1.6).timeout
	var out := create_tween().set_parallel()
	out.tween_property(_cards[_sel], "modulate:a", 0.0, 0.6)
	out.tween_property(_title, "modulate:a", 0.0, 0.6)
	out.tween_property(_dim, "color:a", 0.0, 0.8)
	await out.finished
	_picked.emit(id)


func _process(delta: float) -> void:
	_t += delta
	# drifting motes in the spirits' colours, rising slowly
	if _dim.color.a > 0.3 and randf() < delta * 22.0:
		var c: Color = SPIRITS[randi() % SPIRITS.size()][3]
		_motes.append([Vector2(randf() * 1024.0, 610.0), Vector2(randf_range(-12, 12), randf_range(-60, -25)),
			c, randf_range(1.5, 3.5), randf_range(5.0, 9.0)])
	for m in _motes:
		m[0] += m[1] * delta
		m[1] *= 1.0 - 0.8 * delta
		m[4] -= delta
	_motes = _motes.filter(func(m: Array) -> bool: return m[4] > 0.0)
	# each spirit bobs on its card
	for i in _sprites.size():
		_sprites[i].position.y = 250.0 + sin(_t * 2.0 + i * 1.7) * 6.0
	_fx.queue_redraw()
	if _box.visible:
		_box.queue_redraw()
	for c in _cards:
		c.queue_redraw()


func _draw_fx() -> void:
	for m in _motes:
		var c: Color = m[2]
		c.a = clampf(m[4], 0.0, 1.0) * 0.7
		_fx.draw_circle(m[0], m[3] * 2.2, Color(c, c.a * 0.25))
		_fx.draw_circle(m[0], m[3], c)


## A card: a dark panel with a border in the spirit's colour, and a soft glow behind the spirit that
## pulses brighter on the one you're on.
func _draw_card(card: Control, i: int) -> void:
	var col: Color = SPIRITS[i][3]
	var on := i == _sel and _live
	var r := Rect2(Vector2.ZERO, CARD)
	card.draw_rect(r, Color(0.05, 0.04, 0.09, 0.92))
	var pulse := 0.5 + 0.5 * sin(_t * 3.0)
	var glow := 0.35 + (0.35 * pulse if on else 0.0)
	for k in 6:
		card.draw_circle(Vector2(CARD.x / 2.0, 200), 120.0 - k * 18.0, Color(col, glow * 0.12))
	card.draw_rect(r, Color(col, 0.9 if on else 0.45), false, 3.0)
	card.draw_rect(r.grow(-7), Color(col, 0.25), false, 1.0)
	if on:
		card.draw_rect(r.grow(5), Color(col, 0.25 + 0.35 * pulse), false, 2.0)


func _unhandled_input(event: InputEvent) -> void:
	if not _live or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	get_viewport().set_input_as_handled()
	match event.keycode:
		KEY_A, KEY_LEFT, KEY_D, KEY_RIGHT, KEY_W, KEY_UP, KEY_S, KEY_DOWN when _confirming:
			_yes = not _yes
			_sound(MOVE, -16.0, 1.6)
		KEY_A, KEY_LEFT:
			if not _confirming:
				_sel = wrapi(_sel - 1, 0, SPIRITS.size())
				_focus()
		KEY_D, KEY_RIGHT:
			if not _confirming:
				_sel = wrapi(_sel + 1, 0, SPIRITS.size())
				_focus()
		KEY_E, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			_press()
		KEY_Q, KEY_ESCAPE:
			if _confirming:
				_back_out()
