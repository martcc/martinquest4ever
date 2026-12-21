class_name PortraitBox
extends Control
## A party member's portrait as the talk box draws it: striped backdrop, the photo, the coloured
## frame on top (assets/party/portraits/). Empty id = an empty slot.

const DIR := "res://assets/party/portraits/"

var _back: TextureRect
var _face: TextureRect
var _frame: TextureRect
var _empty: Panel


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_empty = Panel.new()
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.1, 0.09, 0.13, 0.9)
	st.border_color = Color(0.4, 0.38, 0.45)
	st.set_border_width_all(2)
	_empty.add_theme_stylebox_override("panel", st)
	_empty.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_empty)
	for i in 3:
		var t := TextureRect.new()
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_SCALE
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(t)
		if i == 0:
			_back = t
		elif i == 1:
			_face = t
		else:
			_frame = t
	resized.connect(_fit)


func set_who(id: String) -> void:
	_back.texture = _load(id + "_backdrop") if id != "" else null
	_face.texture = _load(id) if id != "" else null
	_frame.texture = _load(id + "_frame") if id != "" else null
	_empty.visible = id == ""
	_fit()


func _fit() -> void:
	for c: Control in [_empty, _back, _face, _frame]:
		c.position = Vector2.ZERO
		c.size = size


func _load(name: String) -> Texture2D:
	var p := DIR + name + ".png"
	return load(p) if ResourceLoader.exists(p) else null
