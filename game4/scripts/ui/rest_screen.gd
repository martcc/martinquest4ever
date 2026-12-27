class_name RestScreen
extends CanvasLayer
## The party sleeping: the screen fades to black, SHORT REST comes up over everyone's portrait with
## their HP / MANA / STAMINA bars, and the bars fill back up. RPG.rest() does the real healing; this
## only shows it.
##     var rest := RestScreen.new()
##     level.add_child(rest)
##     await rest.play(["ben", "joseph", "sanjeev"])   # screen is black again when it returns
##     await rest.fade_in()                             # then frees itself

const FONT: FontFile = preload("res://assets/fonts/Jersey10-Regular.ttf")
const HP := Color(0.93, 0.25, 0.22)
const STA := Color(0.27, 0.8, 0.36)
const MANA := Color(0.33, 0.52, 1.0)
const GOLD := Color(1.0, 0.9, 0.4)
const CARD_W := 250.0
const BAR_W := 200.0
const BAR_H := 16.0

var _black: ColorRect
var _show: Control
var _bars: Array = []
## The big word over the bars (an inn's is LONG REST).
var title_text := "SHORT REST"   # [{"draw": Control, "value": float, "full": float, "col": Color, "label": String}]


func _init() -> void:
	layer = 20
	_black = ColorRect.new()
	_black.color = Color.BLACK
	_black.set_anchors_preset(Control.PRESET_FULL_RECT)
	_black.modulate.a = 0.0
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_black)
	_show = Control.new()
	_show.set_anchors_preset(Control.PRESET_FULL_RECT)
	_show.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_show.modulate.a = 0.0
	add_child(_show)


## Fades out, shows everyone's bars filling, fades the bars away. Leaves the screen black.
func play(party: Array) -> void:
	var view := get_viewport().get_visible_rect().size
	var tw := create_tween()
	tw.tween_property(_black, "modulate:a", 1.0, 1.4)
	await tw.finished
	_build(party, view)
	await get_tree().create_timer(0.4).timeout
	tw = create_tween()
	tw.tween_property(_show, "modulate:a", 1.0, 0.6)
	await tw.finished
	await get_tree().create_timer(0.5).timeout
	tw = create_tween().set_parallel()
	for b: Dictionary in _bars:
		tw.tween_method(_set_bar.bind(b), float(b["value"]), float(b["full"]), 1.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tw.finished
	await get_tree().create_timer(1.3).timeout
	tw = create_tween()
	tw.tween_property(_show, "modulate:a", 0.0, 0.6)
	await tw.finished
	await get_tree().create_timer(0.6).timeout


## Just the fade to black (the inn tucks everyone in behind it before play()).
func fade_out(time := 1.4) -> void:
	var tw := create_tween()
	tw.tween_property(_black, "modulate:a", 1.0, time)
	await tw.finished


## Back from black, then gone (or stays, with done false, for another play()).
func fade_in(time := 1.4, done := true) -> void:
	var tw := create_tween()
	tw.tween_property(_black, "modulate:a", 0.0, time)
	await tw.finished
	if done:
		queue_free()


func _set_bar(v: float, b: Dictionary) -> void:
	b["value"] = v
	(b["draw"] as Control).queue_redraw()


func _build(party: Array, view: Vector2) -> void:
	var title := Label.new()
	title.text = title_text
	title.add_theme_font_override("font", FONT)
	title.add_theme_font_size_override("font_size", 64)
	title.add_theme_color_override("font_color", GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.position = Vector2(0, 70)
	title.size = Vector2(view.x, 70)
	_show.add_child(title)
	var x0 := view.x / 2.0 - CARD_W * party.size() / 2.0
	for i in party.size():
		var id: String = party[i]
		var cx := x0 + CARD_W * (i + 0.5)
		var face := PortraitBox.new()
		face.size = Vector2(128, 128)
		face.position = Vector2(cx - 64, 190)
		_show.add_child(face)
		face.set_who(id)
		var info: Dictionary = Game.PARTY_INFO.get(id, {"name": id.to_upper(), "color": Color.WHITE})
		var name := Label.new()
		name.text = info["name"]
		name.add_theme_font_override("font", FONT)
		name.add_theme_font_size_override("font_size", 30)
		name.add_theme_color_override("font_color", info["color"].lightened(0.25) if info["color"].get_luminance() < 0.3 else info["color"])
		name.add_theme_color_override("font_outline_color", Color.BLACK)
		name.add_theme_constant_override("outline_size", 6)
		name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name.position = Vector2(cx - CARD_W / 2.0, 322)
		name.size = Vector2(CARD_W, 36)
		_show.add_child(name)
		var y := 384.0
		for spec in [["HP", HP, RPG.hp_now(id), RPG.pool(RPG.stat(id, "hp"))],
				["MANA", MANA, RPG.mana_now(id), RPG.pool_of(id, "mana")],
				["STAMINA", STA, RPG.pool_of(id, "stamina"), RPG.pool_of(id, "stamina")]]:
			if int(spec[3]) <= 0:
				continue   # a pool they're locked out of
			var d := Control.new()
			d.position = Vector2(cx - BAR_W / 2.0, y)
			d.size = Vector2(BAR_W, BAR_H)
			d.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_show.add_child(d)
			var b := {"draw": d, "value": float(spec[2]), "full": float(spec[3]), "col": spec[1], "label": spec[0]}
			d.draw.connect(_draw_bar.bind(b))
			_bars.append(b)
			y += 46.0


func _draw_bar(b: Dictionary) -> void:
	var d: Control = b["draw"]
	var col: Color = b["col"]
	var full := maxf(1.0, float(b["full"]))
	d.draw_rect(Rect2(-2, -2, BAR_W + 4, BAR_H + 4), Color(0.85, 0.85, 0.9))
	d.draw_rect(Rect2(0, 0, BAR_W, BAR_H), col.darkened(0.75))
	d.draw_rect(Rect2(0, 0, BAR_W * clampf(float(b["value"]) / full, 0.0, 1.0), BAR_H), col)
	d.draw_string(FONT, Vector2(0, -6), String(b["label"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color.WHITE)
	d.draw_string(FONT, Vector2(0, -6), "%d/%d" % [int(round(float(b["value"]))), int(full)], HORIZONTAL_ALIGNMENT_RIGHT, BAR_W, 22, Color.WHITE)
