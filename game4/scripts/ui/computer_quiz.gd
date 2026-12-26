class_name ComputerQuiz
extends CanvasLayer
## Ben and Sanjeev's computer up close (the Sanjeev Central Intelligence System), over the game the way the
## security keypad is: a beige CRT with a green screen, a question in capitals and the answers under it.
## W/S (or the arrows) picks, E / ENTER / SPACE answers, or click one. A wrong answer flashes the screen
## red with a buzz and asks again; the right one flashes green and it closes.
##   var quiz := ComputerQuiz.new(); level.add_child(quiz)
##   await quiz.ask("QUESTION ONE!", "DID YOU EVER...?", [">YES", ">NOT ON MY BIRTHDAY...."], 1)

signal _done

const FONT := preload("res://assets/fonts/PressStart2P-Regular.ttf")
const BEEP := preload("res://assets/sfx/blip.wav")
const WRONG := preload("res://assets/sfx/pin_wrong.wav")
const GREEN := Color(0.45, 1.0, 0.55)
const DIM := Color(0.2, 0.55, 0.28)
const RED := Color(1.0, 0.35, 0.3)

var _title: Label
var _question: Label
var _rows: Array[Label] = []
var _screen: ColorRect
var _pick := 0
var _right := 0
var _live := false
var _busy := false


func _init() -> void:
	layer = 9
	var back := Panel.new()   # a semi-opaque black box behind the monitor, the game showing round it
	var bb := StyleBoxFlat.new()
	bb.bg_color = Color(0, 0, 0, 0.6)
	bb.set_corner_radius_all(8)
	back.add_theme_stylebox_override("panel", bb)
	back.size = Vector2(720, 500)
	back.position = Vector2(512 - 360, 40)
	add_child(back)
	var bezel := Panel.new()   # the beige case
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.78, 0.74, 0.62)
	sb.border_color = Color(0.45, 0.42, 0.34)
	sb.set_border_width_all(6)
	sb.set_corner_radius_all(14)
	bezel.add_theme_stylebox_override("panel", sb)
	bezel.size = Vector2(660, 440)
	bezel.position = Vector2(512 - 330, 64)
	add_child(bezel)
	_screen = ColorRect.new()
	_screen.color = Color(0.03, 0.09, 0.05)
	_screen.position = Vector2(36, 34)
	_screen.size = Vector2(588, 330)
	bezel.add_child(_screen)
	var led := ColorRect.new()   # power light
	led.color = Color(0.3, 1.0, 0.4)
	led.position = Vector2(600, 392)
	led.size = Vector2(14, 10)
	bezel.add_child(led)
	var brand := _label("SCIS-9000", 10, Color(0.4, 0.37, 0.3))
	brand.position = Vector2(40, 384)
	bezel.add_child(brand)
	_title = _label("", 18, GREEN)
	_title.position = Vector2(24, 22)
	_screen.add_child(_title)
	_question = _label("", 14, GREEN)
	_question.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_question.add_theme_constant_override("line_spacing", 12)
	_question.position = Vector2(24, 70)
	_question.size = Vector2(540, 120)
	_screen.add_child(_question)
	var hint := _label("W/S  E", 10, DIM)
	hint.position = Vector2(24, 302)
	_screen.add_child(hint)


func _label(text: String, fs: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", FONT)
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	l.mouse_filter = Control.MOUSE_FILTER_STOP
	return l


## Shows the question and waits until the player picks the right answer (index `right` of `answers`).
func ask(title: String, question: String, answers: Array, right: int) -> void:
	_title.text = title
	_question.text = question
	_right = right
	for r in _rows:
		r.queue_free()
	_rows.clear()
	for i in answers.size():
		var r := _label(String(answers[i]), 14, DIM)
		r.position = Vector2(24, 200 + i * 40)
		r.gui_input.connect(_row_input.bind(i))
		_screen.add_child(r)
		_rows.append(r)
	_pick = 0
	_paint()
	_live = true
	await _done


func _paint() -> void:
	for i in _rows.size():
		_rows[i].add_theme_color_override("font_color", GREEN if i == _pick else DIM)
		var t := _rows[i].text.trim_prefix("  ").trim_prefix("> ")
		_rows[i].text = ("> " if i == _pick else "  ") + t


func _sound(s: AudioStream, db: float, pitch := 1.0) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = s
	p.volume_db = db
	p.pitch_scale = pitch
	add_child(p)
	p.play()
	p.finished.connect(p.queue_free)


func _move(d: int) -> void:
	_pick = wrapi(_pick + d, 0, _rows.size())
	_sound(BEEP, -10.0, 1.8)
	_paint()


func _answer() -> void:
	if _busy:
		return
	_busy = true
	if _pick == _right:
		_sound(BEEP, -6.0, 1.2)
		for i in 3:
			_screen.color = Color(0.1, 0.35, 0.15)
			await get_tree().create_timer(0.12).timeout
			_screen.color = Color(0.03, 0.09, 0.05)
			await get_tree().create_timer(0.1).timeout
		_live = false
		_busy = false
		_done.emit()
		return
	_sound(WRONG, -6.0)
	var keep := _question.text
	_question.text = "INCORRECT!"
	for i in 3:
		_screen.color = Color(0.35, 0.05, 0.04)
		await get_tree().create_timer(0.14).timeout
		_screen.color = Color(0.03, 0.09, 0.05)
		await get_tree().create_timer(0.1).timeout
	await get_tree().create_timer(0.5).timeout
	_question.text = keep
	_busy = false


func _row_input(event: InputEvent, i: int) -> void:
	if not _live or _busy:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_pick = i
		_paint()
		_answer()


func _unhandled_input(event: InputEvent) -> void:
	if not _live or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	get_viewport().set_input_as_handled()
	if _busy:
		return
	match event.keycode:
		KEY_W, KEY_UP:
			_move(-1)
		KEY_S, KEY_DOWN:
			_move(1)
		KEY_E, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			_answer()
