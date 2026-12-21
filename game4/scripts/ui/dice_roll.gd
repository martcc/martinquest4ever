extends CanvasLayer
## The d20 popup: the die tumbles through numbers, lands, then shows the maths and the result.
##   await dice.check("PERCEPTION (BEN)", Dice.d20(), 2, 12, "DC")      -> true on a pass
##   await dice.damage("RIZZ BOLT", Dice.roll("1d12"))
## Any button skips ahead. Natural 20 always passes, natural 1 always fails.

## How long the die tumbles, and how long the result stays up.
@export var tumble_time := 0.55
@export var hold_time := 1.0

var _root: Control
var _die: Control
var _num: Label
var _num2: Label
var _title: Label
var _math: Label
var _verdict: Label
var _face := 20
var _color := Color.WHITE
var _skip := false
var _sfx: AudioStreamPlayer


func _ready() -> void:
	layer = 30
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.45)
	shade.position = Vector2(312, 170)
	shade.size = Vector2(400, 250)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(shade)
	_title = _label(Vector2(312, 178), Vector2(400, 24), 14)
	_die = Control.new()
	_die.position = Vector2(512 - 56, 206)
	_die.size = Vector2(112, 112)
	_die.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_die.draw.connect(_draw_die)
	_root.add_child(_die)
	_num = _label(Vector2(0, 30), Vector2(112, 50), 34, _die)
	_num2 = _label(Vector2(84, -6), Vector2(60, 30), 16, _die)
	_math = _label(Vector2(312, 326), Vector2(400, 24), 15)
	_verdict = _label(Vector2(312, 356), Vector2(400, 40), 26)
	_sfx = AudioStreamPlayer.new()
	_sfx.stream = load("res://assets/audio/selecting.mp3")
	_sfx.volume_db = -18.0
	add_child(_sfx)
	_root.visible = false


func _label(pos: Vector2, size: Vector2, font_size: int, parent: Control = null) -> Label:
	var l := Label.new()
	l.position = pos
	l.size = size
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 8)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	(parent if parent else _root).add_child(l)
	return l


## A d20 seen face-on: a hexagon with the triangle faces drawn in.
func _draw_die() -> void:
	var c := Vector2(56, 56)
	var pts := PackedVector2Array()
	for i in 6:
		var a := PI / 6.0 + i * PI / 3.0
		pts.append(c + Vector2(cos(a), sin(a)) * 54.0)
	_die.draw_colored_polygon(pts, Color(0.12, 0.08, 0.18))
	var tri := PackedVector2Array([c + Vector2(0, -40), c + Vector2(35, 22), c + Vector2(-35, 22)])
	_die.draw_colored_polygon(tri, Color(0.2, 0.14, 0.3))
	for i in 6:
		_die.draw_line(pts[i], pts[(i + 1) % 6], _color, 3.0)
	for i in 3:
		_die.draw_line(tri[i], tri[(i + 1) % 3], _color * Color(1, 1, 1, 0.6), 2.0)
		_die.draw_line(tri[i], pts[[5, 1, 3][i]], _color * Color(1, 1, 1, 0.4), 2.0)


func _unhandled_input(event: InputEvent) -> void:
	if _root.visible and Game.is_any_button(event):
		_skip = true
		get_viewport().set_input_as_handled()


## A d20 check against a DC or AC. d is from Dice.d20(). Returns whether it passed.
func check(title: String, d: Dictionary, mod: int, target: int, target_name := "DC") -> bool:
	var kept: int = d["kept"]
	var total := kept + mod
	var passed := (total >= target or kept == 20) and kept != 1
	var verdict := ""
	if kept == 20:
		verdict = "NATURAL 20!"
	elif kept == 1:
		verdict = "NATURAL 1..."
	else:
		verdict = "SUCCESS" if passed else "FAIL"
	if target_name == "AC":
		verdict = verdict.replace("SUCCESS", "HIT").replace("FAIL", "MISS")
	var rolls: Array = d["rolls"]
	var other := ""
	if rolls.size() > 1:
		other = str(rolls[1] if rolls[0] == kept else rolls[0])
	var math := "%d %s = %d   vs %s %d" % [kept, Dice.mod_text(mod), total, target_name, target]
	await _show(title, 20, kept, other, math, verdict, Color(0.5, 1, 0.6) if passed else Color(1, 0.45, 0.4))
	return passed


## A plain d20 with no target (initiative). Returns the total.
func plain(title: String, mod: int) -> int:
	var d := Dice.d20()
	var total: int = d["kept"] + mod
	await _show(title, 20, d["kept"], "", "%d %s = %d" % [d["kept"], Dice.mod_text(mod), total], "", Color.WHITE)
	return total


## A damage or healing roll, shown with each die.
func damage(title: String, r: Dictionary, word := "DAMAGE") -> void:
	var parts: Array[String] = []
	for x in r["rolls"]:
		parts.append(str(x))
	var math := " + ".join(parts)
	if r["bonus"] != 0 or parts.is_empty():
		math += (" " if parts.size() else "") + Dice.mod_text(r["bonus"])
	var sides := 6
	var expr: String = r.get("expr", "")
	if expr.contains("d"):
		sides = int(expr.get_slice("d", 1).get_slice("+", 0).get_slice("-", 0))
	await _show(title, sides, r["total"], "", "%s   (%s)" % [math, expr], "%d %s" % [r["total"], word], Color(1, 0.75, 0.35))


func _show(title: String, sides: int, final: int, second: String, math: String, verdict: String, color: Color) -> void:
	_skip = false
	_title.text = title
	_math.text = ""
	_verdict.text = ""
	_num2.text = ""
	_color = Color.WHITE
	_die.queue_redraw()
	_die.pivot_offset = Vector2(56, 56)
	_root.visible = true
	var t := 0.0
	var step := 0.0
	while t < tumble_time and not _skip:
		var dt := get_process_delta_time()
		t += dt
		step += dt
		if step > 0.05:
			step = 0.0
			_num.text = str(randi_range(1, maxi(2, sides)))
			_die.rotation = randf_range(-0.4, 0.4)
			_sfx.pitch_scale = randf_range(1.6, 2.2)
			_sfx.play()
		await get_tree().process_frame
	_die.rotation = 0.0
	_num.text = str(final)
	_num2.text = second
	_num2.add_theme_color_override("font_color", Color(0.6, 0.6, 0.6))
	_color = color
	_die.queue_redraw()
	_math.text = math
	_verdict.text = verdict
	_verdict.add_theme_color_override("font_color", color)
	_skip = false
	t = 0.0
	while t < hold_time and not _skip:
		t += get_process_delta_time()
		await get_tree().process_frame
	_root.visible = false
