extends CanvasLayer
## Speech box for talking to the party in chapter 1, styled like Mary's dialogue box:
## framed portrait, name tag and typewriter text.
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
var _age := 0.0
var _visible_f := 0.0
var _text_home := Vector2.ZERO

var _box: Control
var _panel: Panel
var _name_tag: Label
var _text: RichTextLabel
var _next: Label
var _backdrop: TextureRect
var _portrait: TextureRect
var _frame: TextureRect
var _blip: AudioStreamPlayer

const PORTRAIT_DIR := "res://assets/party/portraits/"


## Same layout as Mary's dialogue box: dark glass panel along the top, framed portrait on the left.
func _ready() -> void:
	layer = 10
	_box = Control.new()
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_box)

	_panel = Panel.new()
	_panel.position = Vector2(36, 18)
	_panel.size = Vector2(952, 158)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.09, 0.06, 0.14, 0.94)
	style.set_border_width_all(4)
	style.border_color = Color.WHITE
	_panel.add_theme_stylebox_override("panel", style)
	_box.add_child(_panel)

	_name_tag = Label.new()
	_name_tag.position = Vector2(250, 16)
	_name_tag.size = Vector2(110, 22)
	_name_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_name_tag.add_theme_font_size_override("font_size", 14)
	_name_tag.add_theme_color_override("font_color", Color(0.1, 0.03, 0.08))
	var tag := StyleBoxFlat.new()
	tag.bg_color = Color.WHITE
	_name_tag.add_theme_stylebox_override("normal", tag)
	_panel.add_child(_name_tag)

	_text = RichTextLabel.new()
	_text.bbcode_enabled = true
	_text.scroll_active = false
	_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_text.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	_text.position = Vector2(250, 50)
	_text.size = Vector2(680, 96)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var font: Font = load("res://assets/fonts/PressStart2P-Regular.ttf")
	var bold := FontVariation.new()
	bold.base_font = font
	bold.variation_embolden = 1.2
	_text.add_theme_font_override("normal_font", font)
	_text.add_theme_font_override("bold_font", bold)
	_text.add_theme_font_size_override("normal_font_size", 15)
	_text.add_theme_font_size_override("bold_font_size", 15)
	_text.add_theme_constant_override("line_separation", 10)
	_panel.add_child(_text)

	_next = Label.new()
	_next.text = "E"
	_next.position = Vector2(912, 128)
	_next.add_theme_font_size_override("font_size", 14)
	_panel.add_child(_next)

	_backdrop = _portrait_rect()
	_portrait = _portrait_rect()
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_frame = _portrait_rect()

	_blip = AudioStreamPlayer.new()
	_blip.stream = load("res://assets/sfx/voice/e.wav")
	_blip.volume_db = -12.0
	add_child(_blip)
	_box.visible = false


func _portrait_rect() -> TextureRect:
	var r := TextureRect.new()
	r.position = Vector2(22, 2)
	r.size = Vector2(240, 240)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(r)
	return r


## who: the party member's id ("ben", "sanjeev", "joseph") for the portrait; empty shows none.
## An empty speaker is narration: no name tag, and the text takes the whole box.
func say(speaker: String, color: Color, line: String, pitch := 1.0, who := "") -> void:
	var narration := speaker == ""
	_name_tag.visible = not narration
	_text.position = Vector2(40, 34) if narration else Vector2(250, 50)
	_text.size = Vector2(870, 110) if narration else Vector2(680, 96)
	_name_tag.text = speaker
	(_name_tag.get_theme_stylebox("normal") as StyleBoxFlat).bg_color = color
	# dark tag colours (Duke blue) get white text, light ones dark text
	_name_tag.add_theme_color_override("font_color", Color.WHITE if color.get_luminance() < 0.45 else Color(0.1, 0.03, 0.08))
	(_panel.get_theme_stylebox("panel") as StyleBoxFlat).border_color = color
	_next.add_theme_color_override("font_color", Color.WHITE if narration else color)
	_backdrop.texture = _load(who + "_backdrop")
	_portrait.texture = _load(who)
	_frame.texture = _load(who + "_frame")
	_text.text = line
	_text_home = _text.position
	_text.visible_characters = 0
	_visible_f = 0.0
	_age = 0.0
	_blip.pitch_scale = pitch
	_box.visible = true
	is_open = true
	await _closed


## Closes the box from code (a locked line that something else cuts off).
func close() -> void:
	if not is_open:
		return
	_text.position = _text_home
	_box.visible = false
	is_open = false
	_closed.emit()


## True while the line is still typing out.
func typing() -> bool:
	return is_open and _typing()


func _load(name: String) -> Texture2D:
	var p := PORTRAIT_DIR + name + ".png"
	return load(p) if name != "" and ResourceLoader.exists(p) else null


func _typing() -> bool:
	return _text.visible_characters < _text.get_total_character_count()


func _process(delta: float) -> void:
	if not is_open:
		return
	_age += delta
	if _typing():
		var before := _text.visible_characters
		var left := _text.get_total_character_count() - _text.visible_characters
		_visible_f += (slow_cps if left <= slow_tail else chars_per_second) * delta
		var total := _text.get_total_character_count()
		_text.visible_characters = mini(int(_visible_f), total)
		if _text.visible_characters != before and _text.visible_characters % 2 == 0 \
				and _text.get_parsed_text()[_text.visible_characters - 1] != " ":
			_blip.play()
	_next.visible = not _typing() and fmod(_age, 0.8) < 0.5 and not locked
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
	_box.visible = false
	is_open = false
	_closed.emit()
