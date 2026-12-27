class_name PinPad
extends CanvasLayer
## The security office's keypad, up close: a steel box with a little green screen, an LED and a 3 x 4
## grid of buttons. Type with the number keys (or click), BACKSPACE takes one off, ENTER tries it (it
## also tries by itself at 4 digits), ESC / Q / E walks away. Wrong: the LED flashes red, it buzzes and
## clears. Right: the LED goes green and it closes.
##   var ok: bool = await pad.enter(code)    # the player types; true once they get it right
##   await pad.play_typed("0000")            # a story beat types it for them (always wrong here)

signal _done(ok: bool)

const FONT := preload("res://assets/fonts/PressStart2P-Regular.ttf")
const BEEP := preload("res://assets/sfx/blip.wav")
const WRONG := preload("res://assets/sfx/pin_wrong.wav")   # soft double beep (tools/sfx_recorded/build_pin_wrong.py)
const RIGHT := preload("res://assets/sfx/door_open.wav")
const KEYS := ["1", "2", "3", "4", "5", "6", "7", "8", "9", "CLR", "0", "OK"]
const LED_OFF := Color(0.25, 0.08, 0.07)
const LED_RED := Color(1.0, 0.18, 0.12)
const LED_GREEN := Color(0.25, 1.0, 0.4)

var _code := ""
var _typed := ""
var _screen: Label
var _led: ColorRect
var _live := false   # taking the player's input
var _busy := false   # flashing a result


func _init() -> void:
	layer = 9
	# a semi-opaque black box behind the keypad only, the game still showing round it (Martin)
	var back := Panel.new()
	var bb := StyleBoxFlat.new()
	bb.bg_color = Color(0, 0, 0, 0.6)
	bb.set_corner_radius_all(8)
	back.add_theme_stylebox_override("panel", bb)
	back.size = Vector2(360, 480)
	back.position = Vector2(512 - 180, 300 - 240 - 20)
	add_child(back)
	var box := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.22, 0.23, 0.26)
	sb.border_color = Color(0.1, 0.1, 0.12)
	sb.set_border_width_all(6)
	sb.set_corner_radius_all(6)
	box.add_theme_stylebox_override("panel", sb)
	box.size = Vector2(300, 420)
	box.position = Vector2(512 - 150, 300 - 210 - 20)
	add_child(box)
	var scr := ColorRect.new()
	scr.color = Color(0.06, 0.16, 0.1)
	scr.position = Vector2(30, 30)
	scr.size = Vector2(190, 56)
	box.add_child(scr)
	_screen = Label.new()
	_screen.add_theme_font_override("font", FONT)
	_screen.add_theme_font_size_override("font_size", 28)
	_screen.add_theme_color_override("font_color", Color(0.45, 1.0, 0.55))
	_screen.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_screen.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_screen.size = scr.size
	scr.add_child(_screen)
	_led = ColorRect.new()
	_led.color = LED_OFF
	_led.position = Vector2(238, 44)
	_led.size = Vector2(28, 28)
	box.add_child(_led)
	for i in KEYS.size():
		var b := Button.new()
		b.text = KEYS[i]
		b.add_theme_font_override("font", FONT)
		b.add_theme_font_size_override("font_size", 14 if KEYS[i].length() > 1 else 20)
		b.focus_mode = Control.FOCUS_NONE
		b.position = Vector2(30 + (i % 3) * 82, 110 + (i / 3) * 72)
		b.size = Vector2(72, 62)
		b.pressed.connect(_press.bind(KEYS[i]))
		box.add_child(b)
	var hint := Label.new()
	hint.text = "0-9  ENTER  ESC"
	hint.add_theme_font_override("font", FONT)
	hint.add_theme_font_size_override("font_size", 10)
	hint.add_theme_color_override("font_color", Color(0.7, 0.7, 0.72))
	hint.position = Vector2(30, 400)
	box.add_child(hint)
	_show()


func _show() -> void:
	var s := ""
	for i in 4:
		s += _typed[i] if i < _typed.length() else "_"
	_screen.text = s


func _beep() -> void:
	var p := AudioStreamPlayer.new()
	p.stream = BEEP
	p.volume_db = -8.0
	p.pitch_scale = 1.6
	add_child(p)
	p.play()
	p.finished.connect(p.queue_free)


func _sound(s: AudioStream, db: float) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = s
	p.volume_db = db
	add_child(p)
	p.play()
	p.finished.connect(p.queue_free)


## The player types until they get it right (true) or walk away (false).
func enter(code: String) -> bool:
	_code = code
	_live = true
	var ok: bool = await _done
	return ok


## Types a code for a story beat, a beep per digit, then shows it wrong (red, buzz).
func play_typed(digits: String) -> void:
	for d in digits:
		await get_tree().create_timer(0.35).timeout
		_typed += d
		_show()
		_beep()
	await get_tree().create_timer(0.4).timeout
	await _flash(false)


func _press(k: String) -> void:
	if not _live or _busy:
		return
	match k:
		"CLR":
			_typed = ""
			_beep()
		"OK":
			_try()
			return
		_:
			if _typed.length() < 4:
				_typed += k
				_beep()
	_show()
	if _typed.length() == 4:
		_try()


func _try() -> void:
	if _typed.is_empty():
		return
	var ok := _typed == _code
	await _flash(ok)
	if ok:
		_live = false
		_done.emit(true)


func _flash(ok: bool) -> void:
	_busy = true
	if ok:
		_led.color = LED_GREEN
		_sound(RIGHT, -4.0)
		await get_tree().create_timer(0.9).timeout
	else:
		_sound(WRONG, -6.0)
		for i in 3:
			_led.color = LED_RED
			_screen.add_theme_color_override("font_color", Color(1.0, 0.35, 0.3))
			await get_tree().create_timer(0.14).timeout
			_led.color = LED_OFF
			await get_tree().create_timer(0.1).timeout
		_screen.add_theme_color_override("font_color", Color(0.45, 1.0, 0.55))
		_typed = ""
		_show()
	_busy = false


func _unhandled_input(event: InputEvent) -> void:
	if not _live or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var k: Key = event.keycode
	get_viewport().set_input_as_handled()
	if k >= KEY_0 and k <= KEY_9:
		_press(str(k - KEY_0))
	elif k >= KEY_KP_0 and k <= KEY_KP_9:
		_press(str(k - KEY_KP_0))
	elif k == KEY_BACKSPACE and not _busy and _typed.length() > 0:
		_typed = _typed.substr(0, _typed.length() - 1)
		_show()
	elif k in [KEY_ENTER, KEY_KP_ENTER]:
		_press("OK")
	elif k in [KEY_ESCAPE, KEY_Q, KEY_E] and not _busy:
		_live = false
		_done.emit(false)
