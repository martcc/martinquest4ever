extends CanvasLayer
## Simple speech box for talking to the party in chapter 1: name tag + typewriter text.
##   await talk_box.say("SANJEEV", Color.GREEN, "Where are we? What's going on?")
## E (interact) or confirm finishes the typing, then closes the box.

signal _closed

@export var chars_per_second := 40.0
## Presses this soon after the box opens are ignored (the E that opened it).
@export var input_grace := 0.15

var is_open := false
var _age := 0.0
var _visible_f := 0.0

var _panel: Panel
var _name_tag: Label
var _text: Label
var _next: Label
var _blip: AudioStreamPlayer


func _ready() -> void:
	layer = 10
	_panel = Panel.new()
	_panel.position = Vector2(112, 160)
	_panel.size = Vector2(800, 130)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.05, 0.08, 0.94)
	style.set_border_width_all(4)
	style.border_color = Color.WHITE
	_panel.add_theme_stylebox_override("panel", style)
	add_child(_panel)

	_name_tag = Label.new()
	_name_tag.position = Vector2(16, -22)
	_name_tag.add_theme_font_size_override("font_size", 16)
	_name_tag.add_theme_color_override("font_outline_color", Color.BLACK)
	_name_tag.add_theme_constant_override("outline_size", 8)
	_panel.add_child(_name_tag)

	_text = Label.new()
	_text.position = Vector2(24, 28)
	_text.size = Vector2(752, 80)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.add_theme_font_size_override("font_size", 16)
	_panel.add_child(_text)

	_next = Label.new()
	_next.text = "E"
	_next.position = Vector2(760, 100)
	_next.add_theme_font_size_override("font_size", 12)
	_panel.add_child(_next)

	_blip = AudioStreamPlayer.new()
	_blip.stream = load("res://assets/sfx/voice/e.wav")
	_blip.volume_db = -12.0
	add_child(_blip)
	_panel.visible = false


func say(speaker: String, color: Color, line: String, pitch := 1.0) -> void:
	_name_tag.text = speaker
	_name_tag.add_theme_color_override("font_color", color)
	(_panel.get_theme_stylebox("panel") as StyleBoxFlat).border_color = color
	_text.text = line
	_text.visible_characters = 0
	_visible_f = 0.0
	_age = 0.0
	_blip.pitch_scale = pitch
	_panel.visible = true
	is_open = true
	await _closed


func _typing() -> bool:
	return _text.visible_characters < _text.text.length()


func _process(delta: float) -> void:
	if not is_open:
		return
	_age += delta
	if _typing():
		var before := _text.visible_characters
		_visible_f += chars_per_second * delta
		_text.visible_characters = mini(int(_visible_f), _text.text.length())
		if _text.visible_characters != before and _text.visible_characters % 2 == 0 \
				and _text.text[_text.visible_characters - 1] != " ":
			_blip.play()
	_next.visible = not _typing() and fmod(_age, 0.8) < 0.5


func _unhandled_input(event: InputEvent) -> void:
	if not is_open or event.is_echo():
		return
	if not (event.is_action_pressed(&"interact") or event.is_action_pressed(&"confirm") or event.is_action_pressed(&"ui_accept")):
		return
	get_viewport().set_input_as_handled()
	if _age < input_grace:
		return
	if _typing():
		_text.visible_characters = _text.text.length()
		return
	_panel.visible = false
	is_open = false
	_closed.emit()
