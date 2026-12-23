extends CanvasLayer
## What the leader could say next in a conversation (dialogue_tree.gd): a list of lines at the
## bottom of the screen, in the NIGHT SHIFT look. W/S picks, E (or U) says it.

signal _picked(index: int)

const UI := preload("res://scripts/ui/night_ui.gd")
const W := 952.0
const TEXT_W := 860.0
const LH := 26.0

var _options: Array = []
var _lines: Array = []      # each option wrapped to the box
var _index := 0
var _age := 0.0
var _cv: Control
var _rect := Rect2()


## Shows the options and waits for one; returns its index.
func choose(options: Array) -> int:
	layer = 12
	var T: Dictionary = UI.PAL
	_options = options
	var h := 18.0
	for o in options:
		var ls := UI.lines(T, String(o), TEXT_W)
		_lines.append(ls)
		h += ls.size() * LH + 12.0
	h += 34.0
	_rect = Rect2(36, 600.0 - 58.0 - h, W, h)
	_cv = Control.new()
	_cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cv.size = Vector2(1024, 600)
	_cv.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_cv.draw.connect(_paint)
	add_child(_cv)
	var i: int = await _picked
	queue_free()
	return i


func _paint() -> void:
	var T: Dictionary = UI.PAL
	UI.panel(_cv, T, _rect)
	var y := _rect.position.y + 14.0
	for i in _lines.size():
		var ls: PackedStringArray = _lines[i]
		var rr := Rect2(_rect.position.x + 12, y - 4, _rect.size.x - 24, ls.size() * LH + 8)
		var on := i == _index
		if on:
			UI.select(_cv, T, rr)
		for k in ls.size():
			UI.text(_cv, T, _rect.position.x + 46, y + k * LH, ls[k], 0, T["sel_text"] if on else T["text"])
		y += ls.size() * LH + 12.0
	UI.text(_cv, T, _rect.position.x + 46, _rect.end.y - 30, "W/S  CHOOSE     E  SAY IT", T["small_fs"], T["dim"])


func _process(delta: float) -> void:
	_age += delta


func _unhandled_input(event: InputEvent) -> void:
	if _lines.is_empty() or event.is_echo() or not event.is_pressed():
		return
	if event.is_action_pressed(&"move_up") or event.is_action_pressed(&"ui_up"):
		_index = wrapi(_index - 1, 0, _lines.size())
	elif event.is_action_pressed(&"crouch") or event.is_action_pressed(&"ui_down"):
		_index = wrapi(_index + 1, 0, _lines.size())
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
	_cv.queue_redraw()
