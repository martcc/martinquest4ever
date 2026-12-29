extends CanvasLayer
## Speech box for talking to the party in chapter 1: framed portrait, name tag and typewriter text.
##   await talk_box.say("SANJEEV", Color(0.0, 0.325, 0.608), "Where are we? What's going on?", 1.0, "sanjeev")
## E (interact) or confirm finishes the typing, then closes the box.
## Lines can use [b]bold[/b] (a thicker version of the game font).

signal _closed

@export var chars_per_second := 40.0
## Presses this soon after the box opens are ignored (the E that opened it).
@export var input_grace := 0.15

var is_open := false
## Story beats: while locked, E can't skip or close the box (close() does); shake jitters the text.
var locked := false
var shake := 0.0
## The last slow_tail characters of the next line type at slow_cps (lingering "..."); reset after.
var slow_tail := 0
var slow_cps := 2.5
## After a line closes, the box stays on screen this long before it hides. When the next line comes
## right after (the same frame or a few frames later, like Coach's tutorial lines between menus) it
## just carries on in the same box instead of blinking off and back on.
var linger := 0.12
var _hide_in := 0.0
var _age := 0.0
var _visible_f := 0.0
var _text_home := Vector2.ZERO

var _box: Control
var _panel: Control
var _face: Control
var _text: RichTextLabel
var _blip: AudioStreamPlayer
var _speaker := ""
var _who := ""
var _next_on := false
## Faces swapped in for a stretch of the story: {"martin": "martin_mm"} while he's the Masked Minion
## (the brawler sets it). An animated face is a set of <id>_<expression>_<n>.png: the expression is
## picked from the line (capitals: shout, "OW"/"AHH": pained, "...": neutral and still, the rest
## takes turns), n 0/1 bob while the line types, 2 is a glint on the tiara now and then.
static var face_swap := {}
var _anim_id := ""
var _expr := ""
var _ftime := 0.0
var _fn := 0
var _talks := 0

const UI := preload("res://scripts/ui/night_ui.gd")
const PORTRAIT_DIR := "res://assets/party/portraits/"
const PANEL := Rect2(36, 18, 952, 196)
const PORTRAIT := Rect2(22, 2, 240, 240)
## Bigger than the menu font so lines read easily (on a phone too).
const TEXT_FS := 31
const SCREEN_H := 600.0
const NAME_FS := 29


## The layout we've always had (box along the top, a big portrait hanging off its left edge, name tag
## and text 250 in), in the NIGHT SHIFT look: violet glass, a gold frame round the portrait, a gold
## name tag, the menu font; [b]words[/b] light up gold.
func _ready() -> void:
	layer = 10
	add_to_group(&"talk_box")
	_box = Control.new()
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_box)

	_panel = Control.new()
	_panel.position = PANEL.position
	_panel.size = PANEL.size
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_panel.draw.connect(_paint_panel)
	_box.add_child(_panel)

	var T: Dictionary = UI.PAL
	_text = RichTextLabel.new()
	_text.bbcode_enabled = true
	_text.scroll_active = false
	_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_text.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	_text.position = Vector2(250, 56)
	_text.size = Vector2(680, 134)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var font: Font = UI.font(String(T["font"]))
	_text.add_theme_font_override("normal_font", font)
	_text.add_theme_font_override("bold_font", font)
	_text.add_theme_font_size_override("normal_font_size", TEXT_FS)
	_text.add_theme_font_size_override("bold_font_size", TEXT_FS)
	_text.add_theme_color_override("default_color", T["text"])
	_text.add_theme_color_override("font_shadow_color", T["shadow"])
	_text.add_theme_constant_override("shadow_offset_x", 2)
	_text.add_theme_constant_override("shadow_offset_y", 2)
	_text.add_theme_constant_override("line_separation", 6)
	_panel.add_child(_text)

	_face = Control.new()
	_face.position = PORTRAIT.position
	_face.size = PORTRAIT.size
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_face.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_face.draw.connect(_paint_face)
	_box.add_child(_face)

	_blip = AudioStreamPlayer.new()
	_blip.stream = load("res://assets/sfx/voice/e.wav")
	_blip.volume_db = -12.0
	add_child(_blip)
	_box.visible = false


func _paint_panel() -> void:
	var T: Dictionary = UI.PAL
	var r := Rect2(Vector2.ZERO, PANEL.size)
	UI.panel(_panel, T, r)
	if _speaker != "":
		var nt := {"font": T["font"], "fs": NAME_FS, "text": T["text"], "shadow": Color(0, 0, 0, 0)}
		var nr := Rect2(250, 12, maxf(130.0, UI.width(nt, _speaker) + 26), 36)
		_panel.draw_rect(nr, T["accent"])
		UI.text(_panel, nt, nr.position.x + 13, nr.position.y + 2, _speaker, 0, Color("0b0a12"))
	if _next_on:
		UI.tri(_panel, r.end.x - 26, r.end.y - 18, 7, T["text"])


func _paint_face() -> void:
	var T: Dictionary = UI.PAL
	var pr := Rect2(Vector2.ZERO, PORTRAIT.size)
	if _anim_id != "":
		var r := pr.grow(-6)
		_face.draw_rect(r, Color.BLACK)
		var bd := _load(_who + "_backdrop")
		if bd != null:
			_face.draw_texture_rect(bd, r.grow(-2), false)
		var ft := _load("%s_%s_%d" % [_anim_id, _expr, _fn])
		if ft != null:
			var sz := ft.get_size()
			var k := sz.x * 0.045
			_face.draw_texture_rect_region(ft, r.grow(-2), Rect2(k, k, sz.x - 2 * k, sz.y - 2 * k))
		UI.ring(_face, r, T["inset_line"])
		_face.draw_rect(pr.grow(-3), T["accent"], false, 6.0)
		_face.draw_rect(pr, Color("0b0a12"), false, 1.0)
		return
	if _who == "" or _load(_who) == null:
		return
	UI.portrait(_face, T, _who, pr.grow(-6))
	_face.draw_rect(pr.grow(-3), T["accent"], false, 6.0)
	_face.draw_rect(pr, Color("0b0a12"), false, 1.0)


## who: the party member's id ("ben", "sanjeev", "joseph") for the portrait; empty shows none.
## Every line has a speaker (there is no narrator box).
func say(speaker: String, color: Color, line: String, pitch := 1.0, who := "") -> void:
	_speaker = speaker
	_who = who
	_anim_id = String(face_swap.get(who, ""))
	if _anim_id != "":
		_expr = "neutral"   # Martín: a normal face, no expression swaps
		_fn = 0
		_ftime = 0.0
	_next_on = false
	_text.text = line.replace("[b]", "[color=#%s]" % (UI.PAL["accent"] as Color).to_html(false)).replace("[/b]", "[/color]")
	_panel.queue_redraw()
	_face.queue_redraw()
	_text_home = _text.position
	_text.visible_characters = 0
	_visible_f = 0.0
	_age = 0.0
	_blip.pitch_scale = pitch
	_hide_in = 0.0
	_box.visible = true
	is_open = true
	await _closed


## Moves the box to the bottom of the screen (to keep the top clear) or back to the top. At the
## bottom it's the same layout mirrored: the text box lines up with the bottom of the portrait
## instead of the top, so the portrait is never cut off by the edge of the screen.
func set_bottom(on: bool) -> void:
	offset = Vector2.ZERO
	if on:
		_face.position.y = SCREEN_H - PORTRAIT.position.y - PORTRAIT.size.y
		_panel.position.y = _face.position.y + PORTRAIT.size.y - (PANEL.position.y - PORTRAIT.position.y) - PANEL.size.y
	else:
		_face.position.y = PORTRAIT.position.y
		_panel.position.y = PANEL.position.y


## Closes the box from code (a locked line that something else cuts off).
func close() -> void:
	if not is_open:
		return
	_text.position = _text_home
	_finish()


## Keeps a just-closed box on screen a while longer (only if it's still lingering), so a pause of
## that length before the next line doesn't flash it off and on.
func hold(seconds: float) -> void:
	if not is_open and _box.visible:
		_hide_in = maxf(_hide_in, seconds)


## The line is over: stop taking input and tell whoever is waiting, but leave the box up for
## `linger` seconds (say() in that time reuses it).
func _finish() -> void:
	is_open = false
	_next_on = false
	_panel.queue_redraw()
	_hide_in = linger
	if _hide_in <= 0.0:
		_box.visible = false
	_closed.emit()


## True while the line is still typing out.
func typing() -> bool:
	return is_open and _typing()


var _tex_cache := {}

## Kept in a cache: a texture only held by a local while it's drawn is freed before the frame
## renders, and draws as a white square.
func _load(name: String) -> Texture2D:
	if _tex_cache.has(name):
		return _tex_cache[name]
	var p := PORTRAIT_DIR + name + ".png"
	var t: Texture2D = load(p) if name != "" and ResourceLoader.exists(p) else null
	_tex_cache[name] = t
	return t


func _pick_expr(line: String) -> String:
	var plain := line.replace("[b]", "").replace("[/b]", "").strip_edges()
	var letters := 0
	var caps := 0
	for ch in plain:
		if ch.to_upper() != ch.to_lower():
			letters += 1
			if ch == ch.to_upper():
				caps += 1
	var up := plain.to_upper()
	if up.begins_with("OW") or up.begins_with("AHH") or "HURTS" in up or (plain.begins_with("Fuck...") or plain in ["I...", "I'm..."]):
		return "pained"
	if letters >= 3 and caps >= letters * 0.8:
		return "shout" if _talks % 3 != 2 else "cross"
	if letters == 0:
		return "neutral"
	_talks += 1
	var low := plain.to_lower()
	for w in ["baby", "fun", "kicking ass", "classics", "kick ass"]:
		if w in low:
			return "smug"
	return ["neutral", "point", "neutral", "neutral", "point"][_talks % 5] if "?" not in plain else "point"


func _typing() -> bool:
	return _text.visible_characters < _text.get_total_character_count()


func _process(delta: float) -> void:
	if not is_open:
		if _box.visible and _hide_in > 0.0:
			_hide_in -= delta
			if _hide_in <= 0.0:
				_box.visible = false
		return
	_age += delta
	if _anim_id != "":
		# the face: bobbing while the line types, a glint on the tiara now and then once it's done
		_ftime += delta
		var want := _fn
		if _typing() and _expr != "neutral" or (_typing() and _age > 0.0 and _expr == "neutral" and _text.get_total_character_count() > 3):
			want = int(_ftime / 0.13) % 2
		else:
			want = 2 if fmod(_ftime, 2.4) < 0.18 else 0
		if want != _fn:
			_fn = want
			_face.queue_redraw()
	if _typing():
		var before := _text.visible_characters
		var left := _text.get_total_character_count() - _text.visible_characters
		_visible_f += (slow_cps if left <= slow_tail else chars_per_second) * delta
		var total := _text.get_total_character_count()
		_text.visible_characters = mini(int(_visible_f), total)
		if _text.visible_characters != before and _text.visible_characters % 2 == 0 \
				and _text.get_parsed_text()[_text.visible_characters - 1] != " ":
			_blip.play()
	var nxt := not _typing() and fmod(_age, 0.8) < 0.5 and not locked
	if nxt != _next_on:
		_next_on = nxt
		_panel.queue_redraw()
	if shake > 0.0:
		_text.position = _text_home + Vector2(randf_range(-shake, shake), randf_range(-shake, shake))


func _unhandled_input(event: InputEvent) -> void:
	if not is_open or event.is_echo() or locked:
		return
	if not (event.is_action_pressed(&"interact") or event.is_action_pressed(&"confirm") or event.is_action_pressed(&"ui_accept")):
		return
	get_viewport().set_input_as_handled()
	if _age < input_grace:
		return
	if _typing():
		_text.visible_characters = _text.get_total_character_count()
		return
	_finish()
