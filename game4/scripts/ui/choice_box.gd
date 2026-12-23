extends CanvasLayer
## What the leader could say next in a conversation (dialogue_tree.gd): a list of lines at the
## bottom of the screen. W/S picks, E (or U) says it.

signal _picked(index: int)

const GOLD := Color(1, 0.85, 0.3)
const TEXT := Color(0.9, 0.88, 0.8)
const DIM := Color(0.6, 0.58, 0.54)

var _labels: Array[Label] = []
var _cursors: Array[Label] = []   # the ">" sits in its own column, so wrapped lines keep the text's margin
var _index := 0
var _age := 0.0
var _font: Font = preload("res://assets/fonts/PressStart2P-Regular.ttf")


## Shows the options and waits for one; returns its index.
func choose(options: Array) -> int:
	layer = 12
	var panel := Panel.new()
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.07, 0.05, 0.11, 0.96)
	st.border_color = Color(0.85, 0.82, 0.72)
	st.set_border_width_all(3)
	st.set_corner_radius_all(4)
	panel.add_theme_stylebox_override("panel", st)
	add_child(panel)
	var y := 16.0
	for i in options.size():
		var l := Label.new()
		l.add_theme_font_override("font", _font)
		l.add_theme_font_size_override("font_size", 13)
		l.add_theme_constant_override("line_spacing", 6)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.position = Vector2(48, y)
		l.size = Vector2(880, 0)
		l.text = String(options[i])
		panel.add_child(l)
		_labels.append(l)
		var c := Label.new()
		c.add_theme_font_override("font", _font)
		c.add_theme_font_size_override("font_size", 13)
		c.position = Vector2(22, y)
		c.text = ">"
		panel.add_child(c)
		_cursors.append(c)
		var lines := ceilf(float(l.text.length()) / 66.0)
		y += 13.0 * lines + 6.0 * (lines - 1) + 16.0
	var hint := Label.new()
	hint.add_theme_font_override("font", _font)
	hint.add_theme_font_size_override("font_size", 9)
	hint.add_theme_color_override("font_color", DIM)
	hint.text = "W/S  CHOOSE     E  SAY IT"
	hint.position = Vector2(46, y)
	panel.add_child(hint)
	y += 24.0
	panel.size = Vector2(952, y)
	panel.position = Vector2(36, 600.0 - 58.0 - y)
	_draw()
	var i: int = await _picked
	queue_free()
	return i


func _draw() -> void:
	for i in _labels.size():
		var on := i == _index
		_labels[i].add_theme_color_override("font_color", GOLD if on else TEXT)
		_cursors[i].add_theme_color_override("font_color", GOLD)
		_cursors[i].visible = on


func _process(delta: float) -> void:
	_age += delta


func _unhandled_input(event: InputEvent) -> void:
	if _labels.is_empty() or event.is_echo() or not event.is_pressed():
		return
	if event.is_action_pressed(&"move_up") or event.is_action_pressed(&"ui_up"):
		_index = wrapi(_index - 1, 0, _labels.size())
	elif event.is_action_pressed(&"crouch") or event.is_action_pressed(&"ui_down"):
		_index = wrapi(_index + 1, 0, _labels.size())
	elif event.is_action_pressed(&"interact") or event.is_action_pressed(&"confirm") or event.is_action_pressed(&"ui_accept"):
		get_viewport().set_input_as_handled()
		if _age < 0.25:
			return
		Game.play_select()
		_picked.emit(_index)
		return
	else:
		return
	get_viewport().set_input_as_handled()
	Game.play_select()
	_draw()
