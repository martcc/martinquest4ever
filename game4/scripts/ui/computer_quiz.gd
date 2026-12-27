extends CanvasLayer
## Ben and Sanjeev's computer up close (the Sanjeev Central Intelligence System), over the game the way the
## security keypad is: a beige CRT with a green screen. All scripted (Martin): the story puts a question
## up, then the cursor moves and picks by itself, or the answer types itself out after a blinking cursor.
## It sits under the talk box, so the lines play with the screen still up.
##   var scr = preload("res://scripts/ui/computer_quiz.gd").new(); level.add_child(scr)
##   scr.show_question("QUESTION ONE!", "DID YOU EVER...", ["YES", "NOT ON MY BIRTHDAY...."])
##   await scr.pick(1)                       # the cursor steps down to it, a beep a step, green flash
##   scr.show_question("LAST QUESTION!", "HOW MANY...", [])   # no answers: a blinking cursor to type at
##   await scr.type_answer("ONLY ONE")      # a key sound a letter

const FONT := preload("res://assets/fonts/PressStart2P-Regular.ttf")
const BEEP := preload("res://assets/sfx/blip.wav")
const KEY := preload("res://assets/sfx/key_type.wav")
const GREEN := Color(0.45, 1.0, 0.55)
const DIM := Color(0.2, 0.55, 0.28)
const SCREEN := Color(0.03, 0.09, 0.05)

var _title: Label
var _question: Label
var _rows: Array[Label] = []
var _answers: Array = []
var _typed: Label
var _typed_text := ""
var _screen: ColorRect
var _pick := 0
var _typing := false
var _blink := 0.0


func _init() -> void:
	layer = 9   # under the talk box (10)
	var back := Panel.new()   # a semi-opaque black box behind the monitor, the game showing round it
	var bb := StyleBoxFlat.new()
	bb.bg_color = Color(0, 0, 0, 0.6)
	bb.set_corner_radius_all(8)
	back.add_theme_stylebox_override("panel", bb)
	back.size = Vector2(660, 372)
	back.position = Vector2(512 - 330, 218)
	add_child(back)
	var bezel := Panel.new()   # the beige case
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.78, 0.74, 0.62)
	sb.border_color = Color(0.45, 0.42, 0.34)
	sb.set_border_width_all(6)
	sb.set_corner_radius_all(14)
	bezel.add_theme_stylebox_override("panel", sb)
	bezel.size = Vector2(620, 340)
	bezel.position = Vector2(512 - 310, 234)
	add_child(bezel)
	_screen = ColorRect.new()
	_screen.color = SCREEN
	_screen.position = Vector2(30, 26)
	_screen.size = Vector2(560, 260)
	bezel.add_child(_screen)
	var led := ColorRect.new()   # power light
	led.color = Color(0.3, 1.0, 0.4)
	led.position = Vector2(572, 304)
	led.size = Vector2(14, 10)
	bezel.add_child(led)
	var brand := _label("SCIS-9000", 10, Color(0.4, 0.37, 0.3))
	brand.position = Vector2(34, 302)
	bezel.add_child(brand)
	_title = _label("", 16, GREEN)
	_title.position = Vector2(20, 18)
	_screen.add_child(_title)
	_question = _label("", 13, GREEN)
	_question.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_question.add_theme_constant_override("line_spacing", 10)
	_question.position = Vector2(20, 56)
	_question.size = Vector2(520, 100)
	_screen.add_child(_question)
	_typed = _label("", 13, GREEN)
	_typed.position = Vector2(20, 178)
	_screen.add_child(_typed)


func _label(text: String, fs: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", FONT)
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	return l


## Puts a question up. With answers, the cursor waits on the first; with none, a blinking cursor waits
## for typing.
func show_question(title: String, question: String, answers: Array) -> void:
	_title.text = title
	_question.text = question
	_answers = answers
	for r in _rows:
		r.queue_free()
	_rows.clear()
	for i in answers.size():
		var r := _label("", 13, DIM)
		r.position = Vector2(20, 168 + i * 34)
		_screen.add_child(r)
		_rows.append(r)
	_pick = 0
	_typing = answers.is_empty()
	_typed_text = ""
	_typed.text = ""
	_typed.visible = _typing
	_paint()
	_sound(BEEP, -8.0, 1.2)


## Plain text on the screen (PRINTING...), nothing to answer.
func show_text(title: String, text: String) -> void:
	show_question(title, text, [])
	_typing = false
	_typed.visible = false


func _paint() -> void:
	for i in _rows.size():
		_rows[i].add_theme_color_override("font_color", GREEN if i == _pick else DIM)
		_rows[i].text = ("> " if i == _pick else "  ") + String(_answers[i])


func _process(delta: float) -> void:
	if _typing:
		_blink += delta
		_typed.text = "> " + _typed_text + ("_" if fmod(_blink, 1.0) < 0.5 else "")


func _sound(s: AudioStream, db: float, pitch := 1.0) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = s
	p.volume_db = db
	p.pitch_scale = pitch
	add_child(p)
	p.play()
	p.finished.connect(p.queue_free)


func _flash_right() -> void:
	_sound(BEEP, -6.0, 1.2)
	for i in 3:
		_screen.color = Color(0.1, 0.35, 0.15)
		await get_tree().create_timer(0.12).timeout
		_screen.color = SCREEN
		await get_tree().create_timer(0.1).timeout


## The cursor steps to answer i by itself (a beep a step), stops a beat, and it's picked (green flash).
func pick(i: int) -> void:
	await get_tree().create_timer(0.5).timeout
	while _pick != i:
		_pick += 1 if i > _pick else -1
		_sound(BEEP, -10.0, 1.8)
		_paint()
		await get_tree().create_timer(0.45).timeout
	await get_tree().create_timer(0.5).timeout
	await _flash_right()


## The answer types itself out at the blinking cursor, a key sound a letter, then it's taken.
func type_answer(text: String) -> void:
	for ch in text:
		_typed_text += ch
		_blink = 0.0
		_sound(KEY, -4.0, randf_range(0.9, 1.15))
		await get_tree().create_timer(0.09 if ch == " " else randf_range(0.12, 0.2)).timeout
	await get_tree().create_timer(0.6).timeout
	_typing = false
	_typed.text = "> " + _typed_text
	await _flash_right()
