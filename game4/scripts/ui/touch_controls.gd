extends CanvasLayer
## On-screen controls for phones and tablets, autoloaded as "Touch".
##
## Shows only on a touchscreen (or on PC with `-- --touch`, where the mouse stands in for a finger).
## Every button sends the same key the keyboard player would press, so the whole game (and every
## "PRESS E" prompt) works unchanged:
##   joystick = move (analog),  E = OK, use and talk,  U = hit (prologue only),  Q = back,  MENU = TAB.
## The joystick floats: touch anywhere in the lower left and it centres under your thumb; the ball
## follows the thumb and springs back when you let go.
## Touches on the controls are eaten so they don't also count as "tap to continue".
## Android's back button sends ESC.

const JERSEY := preload("res://assets/fonts/Jersey10-Regular.ttf")

## Where the stick rests when nobody is touching it.
const DPAD_CENTER := Vector2(126, 460)
const DPAD_RADIUS := 92.0
## How far (0..1 of the radius) the ball has to go before it counts as a direction.
const DPAD_DEAD := 0.18
## Touches in this box grab the stick (it re-centres under the thumb).
const STICK_ZONE := Rect2(0, 200, 470, 400)
## In a battle everything moves up this far, above the battle menu and its tabs.
const BATTLE_LIFT := 140.0
## How see-through the controls get in a battle while the menu isn't waiting on you.
const BATTLE_IDLE_ALPHA := 0.18
const BALL_RADIUS := 34.0

## name: [centre, radius, key, big label, small label]
const BUTTONS := {
	"E": [Vector2(930, 476), 50.0, KEY_E, "E", "OK"],
	"Q": [Vector2(820, 524), 36.0, KEY_Q, "Q", "BACK"],
	## Punch. Only exists in the prologue.
	"U": [Vector2(842, 408), 40.0, KEY_U, "U", "HIT"],
	"MENU": [Vector2(966, 34), 26.0, KEY_TAB, "MENU", ""],
}

const DIR_ACTIONS := {"up": &"move_up", "down": &"crouch", "left": &"move_left", "right": &"move_right"}

var enabled := false
var _mouse_is_finger := false
var _view: Control
## touch index -> "dpad" or a button name
var _fingers := {}
## The finger on the stick (-1 = none), where the stick is centred now, and where the thumb is.
var _stick_finger := -1
var _stick_center := DPAD_CENTER
var _stick_target := Vector2.ZERO
## The ball's drawn offset, eased towards the thumb so it moves smoothly.
var _ball := Vector2.ZERO
## direction -> strength (0..1) currently held
var _held_dirs := {}
## How far up the controls sit right now (BATTLE_LIFT in a battle), and their fade.
var _lift := 0.0
var _alpha := 1.0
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
	set_process(enabled)


func _process(delta: float) -> void:
	_follow_battle(delta)
	# The stick drifts home when it's let go; the ball eases after the thumb.
	var home := _stick_finger < 0
	if home:
		_stick_target = Vector2.ZERO
		_stick_center = _stick_center.lerp(_home(), 1.0 - exp(-delta * 10.0))
	var before := _ball
	_ball = _ball.lerp(_stick_target, 1.0 - exp(-delta * (14.0 if home else 30.0)))
	if before.distance_to(_ball) > 0.05 or home:
		_view.queue_redraw()
	_update_dirs()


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
	for b in BUTTONS:
		if not _shown(b):
			continue
		if p.distance_to(_btn(b)) <= BUTTONS[b][1] + 10.0:
			return b
	if _zone().has_point(p) or p.distance_to(_home()) <= DPAD_RADIUS:
		return "dpad"
	return ""


func _on_touch(index: int, p: Vector2, pressed: bool) -> void:
	if pressed:
		var what := _hit(p)
		if what == "":
			return
		if what == "dpad":
			if _stick_finger >= 0:
				return
			_stick_finger = index
			# Re-centre under the thumb, kept far enough in that the whole ring stays on screen.
			var z := _zone()
			_stick_center = Vector2(clampf(p.x, DPAD_RADIUS + 8, z.end.x - DPAD_RADIUS),
					clampf(p.y, z.position.y + DPAD_RADIUS, z.end.y - DPAD_RADIUS - 8))
			_stick_target = (p - _stick_center).limit_length(DPAD_RADIUS)
		else:
			_set_button(what, true)
		_fingers[index] = what
	elif _fingers.has(index):
		var what: String = _fingers[index]
		if what == "dpad":
			_stick_finger = -1
			_stick_target = Vector2.ZERO
		else:
			_set_button(what, false)
	_update_dirs()
	_view.queue_redraw()


func _on_drag(index: int, p: Vector2) -> void:
	if _fingers[index] == "dpad":
		_stick_target = (p - _stick_center).limit_length(DPAD_RADIUS)
		_update_dirs()
		_view.queue_redraw()


## Analog: how far the thumb is pushed sets how hard each direction is held, so walking speeds up
## smoothly. A direction turns on and off with one input event, so menus step once per push.
func _update_dirs() -> void:
	var v := _stick_target / DPAD_RADIUS if _stick_finger >= 0 else Vector2.ZERO
	var want := {}
	if v.length() >= DPAD_DEAD:
		# Past the dead zone, ramp 0..1 so a light push is a slow walk.
		var k := clampf((v.length() - DPAD_DEAD) / (0.85 - DPAD_DEAD), 0.0, 1.0)
		var n := v.normalized()
		# 8-way for menus and crouch: a diagonal holds two directions.
		if n.x > 0.38: want["right"] = maxf(0.05, n.x * k)
		if n.x < -0.38: want["left"] = maxf(0.05, -n.x * k)
		if n.y > 0.6: want["down"] = 1.0
		if n.y < -0.6: want["up"] = 1.0
	for d in DIR_ACTIONS:
		var a: StringName = DIR_ACTIONS[d]
		if want.has(d):
			if not _held_dirs.has(d):
				_action_event(a, true, want[d])
			Input.action_press(a, want[d])
			_held_dirs[d] = want[d]
		elif _held_dirs.has(d):
			_held_dirs.erase(d)
			Input.action_release(a)
			_action_event(a, false, 0.0)


func _action_event(a: StringName, pressed: bool, strength: float) -> void:
	var e := InputEventAction.new()
	e.action = a
	e.pressed = pressed
	e.strength = strength
	Input.parse_input_event(e)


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
		Input.action_release(DIR_ACTIONS[d])
		_action_event(DIR_ACTIONS[d], false, 0.0)
	for b in _held_buttons.keys():
		_key(BUTTONS[b][2], false)
	_held_dirs.clear()
	_held_buttons.clear()
	_fingers.clear()
	_stick_finger = -1
	_stick_target = Vector2.ZERO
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
	# Joystick: just a ring, and a ball where the thumb is.
	var held := _stick_finger >= 0
	_view.draw_circle(_stick_center, DPAD_RADIUS, FILL)
	_view.draw_arc(_stick_center, DPAD_RADIUS, 0, TAU, 64, LINE, 2.0, true)
	_view.draw_circle(_stick_center + _ball, BALL_RADIUS, Color(1, 1, 1, 0.42 if held else 0.26), true, -1.0, true)
	_view.draw_arc(_stick_center + _ball, BALL_RADIUS, 0, TAU, 48, LINE, 2.0, true)

	for b in BUTTONS:
		if not _shown(b):
			continue
		var c := _btn(b)
		var r: float = BUTTONS[b][1]
		var on := _held_buttons.has(b)
		if b == "MENU":
			var rect := Rect2(c - Vector2(46, r * 0.75), Vector2(92, r * 1.5))
			_view.draw_rect(rect, FILL_ON if on else FILL)
			_view.draw_rect(rect, LINE, false, 2.0)
			_label(c, "MENU", 22, TEXT)
			if not _in_prologue() and RPG.any_level_up():
				NightUI.alert_badge(_view, c + Vector2(44, -14), 10.0)
			continue
		_view.draw_circle(c, r, FILL_ON if on else FILL)
		_view.draw_arc(c, r, 0, TAU, 40, LINE, 2.0)
		_label(c + Vector2(0, -4), BUTTONS[b][3], int(r * 0.95), TEXT)
		var small: String = BUTTONS[b][4]
		_label(c + Vector2(0, r * 0.52), small, 14, TEXT_SMALL)


func _label(center: Vector2, s: String, size: int, col: Color) -> void:
	var w := JERSEY.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var asc := JERSEY.get_ascent(size)
	var desc := JERSEY.get_descent(size)
	_view.draw_string(JERSEY, center + Vector2(-w / 2.0, (asc - desc) / 2.0), s,
			HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)


## In the prologue U is the punch; after it, U is OK, use and talk.
func _in_prologue() -> bool:
	var cur := get_tree().current_scene
	return cur != null and cur.scene_file_path.ends_with("tutorial.tscn")


## Battles: the controls sit above the battle menu, and fade right down while it isn't waiting on a
## pick (attacks playing out), so you can see the fight behind them.
func _follow_battle(delta: float) -> void:
	var battle := get_tree().get_first_node_in_group(&"battle")
	var lift := 0.0
	var alpha := 1.0
	if battle != null and battle.is_inside_tree():
		lift = BATTLE_LIFT
		# Waiting on you (a menu, a target, or a line to read on): fully there. Otherwise faded.
		var waiting := String(battle.get("_choosing")) != ""
		for tb in get_tree().get_nodes_in_group(&"talk_box"):
			if tb.get("is_open"):
				waiting = true
		if not waiting:
			alpha = BATTLE_IDLE_ALPHA
	if lift != _lift:
		_stick_center.y += _lift - lift
		_lift = lift
	_alpha = move_toward(_alpha, alpha, delta * 4.0)
	_view.modulate.a = _alpha


func _home() -> Vector2:
	return DPAD_CENTER - Vector2(0, _lift)


func _zone() -> Rect2:
	return Rect2(STICK_ZONE.position, STICK_ZONE.size - Vector2(0, _lift))


## U (punch) is only on screen in the prologue; after it E does everything.
func _shown(b: String) -> bool:
	return b != "U" or _in_prologue()


func _btn(b: String) -> Vector2:
	var c: Vector2 = BUTTONS[b][0]
	return c if b == "MENU" else c - Vector2(0, _lift)
