extends CanvasLayer
## Visual-novel style dialogue box with Mary's portrait, a typewriter effect and a YES/NO choice.
##   await dialogue.play(lines)          # lines from data/prologue_dialogue.json
##   var i = await dialogue.choose(question, ["YES", "NO"])

signal line_started(line: Dictionary, index: int)
signal _line_done
signal _choice_done(index: int)

@export var chars_per_second := 40.0
## Presses this soon after a line appears are ignored, so mashing doesn't skip lines unread.
@export var input_grace := 0.2

## The choice ignores confirm presses for this long, so mashing through text can't pick an answer.
const CHOICE_GRACE := 0.6
const PORTRAIT_DIR := "res://assets/mary/portraits/"
const VOICE_DIR := "res://assets/sfx/voice/"
## Her babble voice: one short pitched syllable per letter, picked by the letter's vowel sound.
const VOICE_VOWEL := {"b": "u", "c": "i", "d": "i", "f": "e", "g": "i", "h": "a", "j": "a", "k": "a", "l": "e", "m": "e", "n": "e", "p": "i", "q": "u", "r": "a", "s": "e", "t": "i", "v": "i", "w": "u", "x": "e", "y": "a", "z": "e"}

var is_open := false
var is_choosing := false
var _typing := false
var _visible_f := 0.0
var _speed := 1.0
var _no_skip := false  # dramatic last lines: no fast-forward, the text takes its time
var _line_age := 0.0
var _hold_open := false   # a dramatic last line stays on screen after play() returns (the crash freezes it)
var _text_base := Vector2.ZERO
var _shake_t := 0.0
var _blip_every := 2
var _choice := 0
var _choice_count := 0
var _corruption := 0
var _voice := {}

@onready var box: Control = $Box
@onready var panel: Panel = $Box/Panel
@onready var portrait: TextureRect = $Box/Portrait
@onready var portrait_backdrop: TextureRect = $Box/Backdrop
@onready var portrait_frame: TextureRect = $Box/Frame
@onready var name_label: Label = $Box/Panel/Name
@onready var text: Label = $Box/Panel/Text
@onready var next_arrow: Label = $Box/Panel/Next
@onready var choice_box: Control = $Choice
@onready var question_label: Label = $Choice/Panel/Question
@onready var options_row: HBoxContainer = $Choice/Panel/Options
@onready var blip: AudioStreamPlayer = $Blip


func _ready() -> void:
	box.visible = false
	choice_box.visible = false
	for v in ["a", "e", "i", "o", "u"]:
		_voice[v] = load(VOICE_DIR + v + ".wav")
		_voice[v + "_c"] = load(VOICE_DIR + v + "_c.wav")
	_text_base = text.position


func play(lines: Array) -> void:
	is_open = true
	box.visible = true
	for i in lines.size():
		_show_line(lines[i], i)
		await _line_done
	is_open = false
	if not _hold_open:
		box.visible = false


## Hide a line that was left on screen for the ending crash.
func close() -> void:
	_hold_open = false
	_no_skip = false
	text.position = _text_base
	box.visible = false
	is_open = false


func choose(question: String, options: Array) -> int:
	is_choosing = true
	question_label.text = question
	for c in options_row.get_children():
		c.queue_free()
	for o in options:
		var l := Label.new()
		l.text = "  " + str(o)
		l.add_theme_font_size_override(&"font_size", 20)
		options_row.add_child(l)
	_choice_count = options.size()
	_choice = 0
	_line_age = 0.0
	_refresh_choice()
	choice_box.visible = true
	var picked: int = await _choice_done
	choice_box.visible = false
	is_choosing = false
	Game.log_beat("  choice: " + str(options[picked]))
	return picked


func _show_line(line: Dictionary, index: int) -> void:
	_corruption = int(line.get("c", 0))
	Game.log_beat("  MARY (%s c%d): %s" % [line.get("face", ""), _corruption, line.get("text", "")])
	line_started.emit(line, index)
	name_label.text = str(line.get("speaker", "MARY"))
	portrait.texture = _portrait(str(line.get("face", "normal")), _corruption)
	var mat := portrait.material as ShaderMaterial
	if mat:
		# The late portraits are already grey and faceless; the shader just greys earlier ones.
		mat.set_shader_parameter(&"amount", clampf(_corruption / 8.0 * 0.6, 0.0, 0.3) if _corruption < 3 else 0.0)
		mat.set_shader_parameter(&"jitter", 0.0)
	# The box itself goes cold as she changes.
	var style := panel.get_theme_stylebox(&"panel") as StyleBoxFlat
	if style:
		var t := clampf((_corruption - 2) / 6.0, 0.0, 1.0)
		style.border_color = Color(1.0, 0.55, 0.75).lerp(Color(0.45, 0.0, 0.05), t)
		style.bg_color = Color(0.09, 0.06, 0.14, 0.94).lerp(Color(0.02, 0.0, 0.0, 0.97), t)
	# Her portrait frame and backdrop go cold with the box.
	var ft := clampf((_corruption - 2) / 6.0, 0.0, 1.0)
	portrait_frame.self_modulate = Color.WHITE.lerp(Color(0.45, 0.0, 0.05), ft)
	portrait_backdrop.self_modulate = Color.WHITE.lerp(Color(0.25, 0.05, 0.05), ft)
	text.add_theme_color_override(&"font_color", Color.WHITE.lerp(Color(0.85, 0.15, 0.15), clampf((_corruption - 4) / 4.0, 0.0, 1.0)))
	text.text = str(line.get("text", ""))
	text.visible_characters = 0
	_visible_f = 0.0
	_speed = float(line.get("speed", 1.0))
	_no_skip = bool(line.get("no_skip", false))
	_hold_open = _no_skip
	text.position = _text_base
	_blip_every = 2 if _corruption < 3 else 999999  # she stops "beeping" once she's wrong
	_typing = true
	_line_age = 0.0
	next_arrow.visible = false
	if line.get("shake", false):
		_shake()


func _process(delta: float) -> void:
	_line_age += delta
	if is_open and _typing:
		var before := text.visible_characters
		_visible_f += chars_per_second * _speed * delta
		text.visible_characters = mini(int(_visible_f), _type_end())
		if text.visible_characters != before and text.visible_characters % _blip_every == 0:
			var ch := text.text.substr(text.visible_characters - 1, 1)
			var l := ch.to_lower()
			if l >= "a" and l <= "z":
				blip.stream = _voice[l] if _voice.has(l) else _voice[VOICE_VOWEL[l] + "_c"]
				blip.pitch_scale = pow(2.0, randf_range(-2.0, 3.0) / 12.0)
				blip.play()
		if text.visible_characters >= _type_end():
			_typing = false
			if _no_skip:
				# The last line of an ending: no button needed, the game "crashes" the instant
				# the last word is out, before its full stop ever appears.
				_line_done.emit()
	if is_open and _no_skip:
		# Dramatic last line: the words shake while they appear.
		_shake_t -= delta
		if _shake_t <= 0.0:
			_shake_t = 0.04
			text.position = _text_base + Vector2(randf_range(-2.0, 2.0), randf_range(-2.0, 2.0))
	if is_open and not _typing and not _no_skip:
		next_arrow.visible = fmod(_line_age, 0.8) < 0.5


## How many characters to type. Ending lines stop short of their final punctuation.
func _type_end() -> int:
	var n := text.get_total_character_count()
	if _no_skip:
		while n > 0 and ".!?".contains(text.text.substr(n - 1, 1)):
			n -= 1
	return n


func _unhandled_input(event: InputEvent) -> void:
	if is_choosing:
		if event.is_action_pressed(&"move_left") or event.is_action_pressed(&"move_up"):
			_choice = (_choice - 1 + _choice_count) % _choice_count
			_refresh_choice()
		elif event.is_action_pressed(&"move_right") or event.is_action_pressed(&"crouch"):
			_choice = (_choice + 1) % _choice_count
			_refresh_choice()
		elif _is_advance(event) and _line_age > CHOICE_GRACE:
			get_viewport().set_input_as_handled()
			_choice_done.emit(_choice)
		return
	if not is_open or not _is_advance(event):
		return
	get_viewport().set_input_as_handled()
	if _line_age < input_grace:
		return
	if _no_skip:
		return
	if _typing:
		_typing = false
		text.visible_characters = -1
		_line_age = 0.0
	else:
		_line_done.emit()


func _is_advance(event: InputEvent) -> bool:
	if event.is_echo():
		return false
	if event.is_action_pressed(&"confirm") or event.is_action_pressed(&"attack"):
		return true
	return (event is InputEventMouseButton or event is InputEventScreenTouch) and event.is_pressed()


func _refresh_choice() -> void:
	for i in options_row.get_child_count():
		var l := options_row.get_child(i) as Label
		var label := l.text.substr(2)
		l.text = ("> " if i == _choice else "  ") + label
		l.add_theme_color_override(&"font_color", Color(1.0, 0.85, 0.3) if i == _choice else Color(0.8, 0.8, 0.85))


func _portrait(face: String, c: int) -> Texture2D:
	# From c3 on she is losing herself: the grey, then faceless, portraits replace every face.
	if c >= 3:
		var g := "%sblank_c%d.png" % [PORTRAIT_DIR, c]
		if ResourceLoader.exists(g):
			return load(g)
	# Exact art first, then the same face at a lower corruption, then any face at this corruption.
	for k in range(c, -1, -1):
		var p := "%s%s_c%d.png" % [PORTRAIT_DIR, face, k]
		if ResourceLoader.exists(p):
			return load(p)
	for f in ["blank", "normal"]:
		for k in range(c, -1, -1):
			var p := "%s%s_c%d.png" % [PORTRAIT_DIR, f, k]
			if ResourceLoader.exists(p):
				return load(p)
	return null


func _shake() -> void:
	var tw := create_tween()
	for i in 8:
		tw.tween_property(box, "position", Vector2(randf_range(-7, 7), randf_range(-5, 5)), 0.035)
	tw.tween_property(box, "position", Vector2.ZERO, 0.035)
