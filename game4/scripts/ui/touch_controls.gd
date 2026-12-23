extends CanvasLayer
## On-screen controls for phones and tablets, autoloaded as "Touch".
##
## Shows only on a touchscreen (or on PC with `-- --touch`, where the mouse stands in for a finger).
## Every button sends the same key the keyboard player would press, so the whole game (and every
## "PRESS U" prompt) works unchanged:
##   d-pad = W A S D,  U = hit / OK,  I = back,  L = dash,  E = use / talk,  MENU = TAB.
## Touches on the controls are eaten so they don't also count as "tap to continue".
## Android's back button sends ESC.

const JERSEY := preload("res://assets/fonts/Jersey10-Regular.ttf")

const DPAD_CENTER := Vector2(116, 446)
const DPAD_RADIUS := 100.0
const DPAD_DEAD := 16.0

## name: [centre, radius, key, big label, small label]
const BUTTONS := {
	"U": [Vector2(942, 462), 44.0, KEY_U, "U", "HIT / OK"],
	"I": [Vector2(846, 502), 34.0, KEY_I, "I", "BACK"],
	"L": [Vector2(964, 364), 32.0, KEY_L, "L", "DASH"],
	"E": [Vector2(860, 404), 34.0, KEY_E, "E", "USE"],
	"MENU": [Vector2(966, 34), 26.0, KEY_TAB, "MENU", ""],
}

const DIR_KEYS := {"up": KEY_W, "down": KEY_S, "left": KEY_A, "right": KEY_D}

var enabled := false
var _mouse_is_finger := false
var _view: Control
## touch index -> "dpad" or a button name
var _fingers := {}
## finger index -> Vector2 (only for d-pad fingers)
var _dpad_pos := {}
var _held_dirs := {}
var _held_buttons := {}


func _ready() -> void:
	layer = 120
	process_mode = Node.PROCESS_MODE_ALWAYS
	var forced := "--touch" in OS.get_cmdline_user_args()
	enabled = forced or DisplayServer.is_touchscreen_available() or OS.has_feature("mobile")
	_mouse_is_finger = forced and not DisplayServer.is_touchscreen_available()
	_view = Control.new()
	_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.draw.connect(_draw_controls)
	add_child(_view)
	visible = enabled
	set_process_input(enabled)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_tap_key(KEY_ESCAPE)
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		_release_all()


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_on_touch(event.index, event.position, event.pressed)
		if _fingers.has(event.index) or _hit(event.position) != "":
			get_viewport().set_input_as_handled()
		if not event.pressed:
			_fingers.erase(event.index)
	elif event is InputEventScreenDrag:
		if _fingers.has(event.index):
			_on_drag(event.index, event.position)
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton or event is InputEventMouseMotion:
		if _mouse_is_finger:
			# PC preview: the left mouse button is finger 0.
			if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
				var was := _fingers.has(0)
				_on_touch(0, event.position, event.pressed)
				if was or _fingers.has(0):
					get_viewport().set_input_as_handled()
				if not event.pressed:
					_fingers.erase(0)
			elif event is InputEventMouseMotion and _fingers.has(0):
				_on_drag(0, event.position)
				get_viewport().set_input_as_handled()
		elif event is InputEventMouseButton and _hit(event.position) != "":
			# The phone also turns each touch into a mouse click; eat the ones on the controls.
			get_viewport().set_input_as_handled()


func _hit(p: Vector2) -> String:
	if p.distance_to(DPAD_CENTER) <= DPAD_RADIUS:
		return "dpad"
	for b in BUTTONS:
		var c: Vector2 = BUTTONS[b][0]
		if p.distance_to(c) <= BUTTONS[b][1] + 10.0:
			return b
	return ""


func _on_touch(index: int, p: Vector2, pressed: bool) -> void:
	if pressed:
		var what := _hit(p)
		if what == "":
			return
		_fingers[index] = what
		if what == "dpad":
			_dpad_pos[index] = p
			_update_dirs()
		else:
			_set_button(what, true)
	elif _fingers.has(index):
		var what: String = _fingers[index]
		if what == "dpad":
			_dpad_pos.erase(index)
			_update_dirs()
		else:
			_set_button(what, false)
	_view.queue_redraw()


func _on_drag(index: int, p: Vector2) -> void:
	if _fingers[index] == "dpad":
		_dpad_pos[index] = p
		_update_dirs()
		_view.queue_redraw()


func _update_dirs() -> void:
	var want := {}
	for i in _dpad_pos:
		var v: Vector2 = _dpad_pos[i] - DPAD_CENTER
		if v.length() < DPAD_DEAD:
			continue
		var n := v.normalized()
		# 8-way: a diagonal holds two directions.
		if n.x > 0.38: want["right"] = true
		if n.x < -0.38: want["left"] = true
		if n.y > 0.38: want["down"] = true
		if n.y < -0.38: want["up"] = true
	for d in DIR_KEYS:
		var on := want.has(d)
		if on != _held_dirs.has(d):
			_key(DIR_KEYS[d], on)
			if on:
				_held_dirs[d] = true
			else:
				_held_dirs.erase(d)


func _set_button(b: String, on: bool) -> void:
	if on == _held_buttons.has(b):
		return
	if on:
		_held_buttons[b] = true
		Input.vibrate_handheld(12)
	else:
		_held_buttons.erase(b)
	_key(BUTTONS[b][2], on)


func _release_all() -> void:
	for d in _held_dirs.keys():
		_key(DIR_KEYS[d], false)
	for b in _held_buttons.keys():
		_key(BUTTONS[b][2], false)
	_held_dirs.clear()
	_held_buttons.clear()
	_fingers.clear()
	_dpad_pos.clear()
	if _view:
		_view.queue_redraw()


func _key(code: Key, pressed: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	e.pressed = pressed
	Input.parse_input_event(e)


func _tap_key(code: Key) -> void:
	_key(code, true)
	await get_tree().process_frame
	await get_tree().process_frame
	_key(code, false)


# --- drawing ---------------------------------------------------------------------------------

const FILL := Color(0.0, 0.0, 0.0, 0.32)
const FILL_ON := Color(1.0, 1.0, 1.0, 0.30)
const LINE := Color(1.0, 1.0, 1.0, 0.45)
const TEXT := Color(1.0, 1.0, 1.0, 0.75)
const TEXT_SMALL := Color(1.0, 1.0, 1.0, 0.5)


func _draw_controls() -> void:
	# D-pad: a ring with four arrow wedges that light up while held.
	_view.draw_circle(DPAD_CENTER, DPAD_RADIUS, FILL)
	_view.draw_arc(DPAD_CENTER, DPAD_RADIUS, 0, TAU, 48, LINE, 2.0)
	var arrows := {"up": Vector2.UP, "down": Vector2.DOWN, "left": Vector2.LEFT, "right": Vector2.RIGHT}
	var letters := {"up": "W", "down": "S", "left": "A", "right": "D"}
	for d in arrows:
		var dir: Vector2 = arrows[d]
		var tip := DPAD_CENTER + dir * (DPAD_RADIUS - 14)
		var base := DPAD_CENTER + dir * (DPAD_RADIUS - 46)
		var side := dir.orthogonal() * 22
		var col := FILL_ON if _held_dirs.has(d) else Color(1, 1, 1, 0.14)
		_view.draw_colored_polygon(PackedVector2Array([tip, base + side, base - side]), col)
		_view.draw_polyline(PackedVector2Array([tip, base + side, base - side, tip]), LINE, 2.0)
		_label(DPAD_CENTER + dir * (DPAD_RADIUS - 68), letters[d], 18, TEXT_SMALL)
	for i in _dpad_pos:
		var v: Vector2 = _dpad_pos[i] - DPAD_CENTER
		_view.draw_circle(DPAD_CENTER + v.limit_length(DPAD_RADIUS - 20), 20, Color(1, 1, 1, 0.22))

	for b in BUTTONS:
		var c: Vector2 = BUTTONS[b][0]
		var r: float = BUTTONS[b][1]
		var on := _held_buttons.has(b)
		if b == "MENU":
			var rect := Rect2(c - Vector2(46, r * 0.75), Vector2(92, r * 1.5))
			_view.draw_rect(rect, FILL_ON if on else FILL)
			_view.draw_rect(rect, LINE, false, 2.0)
			_label(c, "MENU", 22, TEXT)
			continue
		_view.draw_circle(c, r, FILL_ON if on else FILL)
		_view.draw_arc(c, r, 0, TAU, 40, LINE, 2.0)
		_label(c + Vector2(0, -4), BUTTONS[b][3], int(r * 0.95), TEXT)
		_label(c + Vector2(0, r * 0.52), BUTTONS[b][4], 14, TEXT_SMALL)


func _label(center: Vector2, s: String, size: int, col: Color) -> void:
	var w := JERSEY.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var asc := JERSEY.get_ascent(size)
	var desc := JERSEY.get_descent(size)
	_view.draw_string(JERSEY, center + Vector2(-w / 2.0, (asc - desc) / 2.0), s,
			HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)
