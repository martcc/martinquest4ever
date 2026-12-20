extends CanvasLayer
## Opening shot of chapter 1: the real GSSM campus from above, burning, with the camera sinking
## down onto the courtyard lawn where the party is lying. Art comes from tools/build_gssm_intro.py.
## Any confirm key skips it. Call play() and await it.

signal done

const DIR := "res://assets/gssm/intro/"
const PIXEL := 4.0              # the overhead is 256x150, shown 4x
const END_ZOOM := 7.0          # how far it sinks in on the lawn
const LENGTH := 8.5             # seconds, start to cut

var _holder: Node2D
var _fire: Sprite2D
var _smoke: Node2D
var _captions: Array[Label] = []
var _spots: Dictionary = {}
var _t := 0.0
var _playing := false
var _flicker := 0.0
var _puffs: Array = []          # [x, y, age, life]
var _puff_clock := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	layer = 50
	_rng.seed = 7
	_spots = JSON.parse_string(FileAccess.get_file_as_string(DIR + "spots.json"))
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.size = Vector2(1024, 600)
	add_child(black)
	_holder = Node2D.new()
	add_child(_holder)
	var bg := Sprite2D.new()
	bg.centered = false
	bg.texture = load(DIR + "overhead.png")
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_holder.add_child(bg)
	_fire = Sprite2D.new()
	_fire.centered = false
	_fire.texture = load(DIR + "fire.png")
	_fire.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_holder.add_child(_fire)
	_smoke = Node2D.new()
	_smoke.draw.connect(_draw_smoke)
	_holder.add_child(_smoke)
	for i in 2:
		var l := Label.new()
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.position = Vector2(0, 470 + i * 44)
		l.size = Vector2(1024, 40)
		l.add_theme_font_size_override("font_size", 20 if i == 0 else 14)
		l.add_theme_color_override("font_color", Color(0.95, 0.88, 0.72) if i == 0 else Color(0.8, 0.7, 0.62))
		l.add_theme_color_override("font_outline_color", Color.BLACK)
		l.add_theme_constant_override("outline_size", 8)
		l.modulate.a = 0.0
		add_child(l)
		_captions.append(l)
	_captions[0].text = "SOUTH CAROLINA GOVERNOR'S SCHOOL\nFOR SCIENCE AND MATHEMATICS"
	_captions[0].position.y = 440
	_captions[1].text = "WHAT'S LEFT OF IT."
	_captions[1].position.y = 520
	for i in 40:  # start with smoke already in the air
		_spawn_puff()
		var age := _rng.randf() * float(_puffs[-1][3])
		_puffs[-1][2] = age
		_puffs[-1][0] += age * 7.0
		_puffs[-1][1] -= age * 3.0
	_place(0.0)


func play() -> void:
	_playing = true
	var tw := create_tween()
	tw.tween_interval(0.6)
	tw.tween_property(_captions[0], "modulate:a", 1.0, 1.0)
	tw.tween_interval(1.6)
	tw.tween_property(_captions[1], "modulate:a", 1.0, 0.8)
	tw.tween_interval(1.8)
	tw.tween_property(_captions[0], "modulate:a", 0.0, 0.8)
	tw.parallel().tween_property(_captions[1], "modulate:a", 0.0, 0.8)
	await done


func _process(delta: float) -> void:
	if not _playing:
		return
	_t += delta
	_place(clampf(_t / LENGTH, 0.0, 1.0))
	_flicker -= delta
	if _flicker <= 0.0:
		_flicker = _rng.randf_range(0.06, 0.14)
		_fire.modulate.a = _rng.randf_range(0.65, 1.0)
		_fire.position.y = -1.0 if _rng.randf() < 0.3 else 0.0
	_puff_clock -= delta
	if _puff_clock <= 0.0:
		_puff_clock = 0.12
		_spawn_puff()
	for i in _puffs.size():
		_puffs[i][2] += delta
		_puffs[i][0] += delta * 7.0
		_puffs[i][1] -= delta * 3.0
	_puffs = _puffs.filter(func(p: Array) -> bool: return p[2] < p[3])
	_smoke.queue_redraw()
	if _t >= LENGTH:
		_finish()


## Camera: starts on the whole campus, then sinks towards the lawn (slow at first, then faster).
func _place(k: float) -> void:
	var e := k * k * (3.0 - 2.0 * k)
	e = e * e
	var z := lerpf(PIXEL, END_ZOOM, e)
	var lawn := Vector2(_spots["lawn"][0], _spots["lawn"][1]) + Vector2(1.5, 0.5)
	var focus := Vector2(128, 75).lerp(lawn, minf(1.0, k * 1.6))
	_holder.scale = Vector2.ONE * z
	_holder.position = Vector2(512, 300) - focus * z
	# never show past the picture's edges
	_holder.position.x = clampf(_holder.position.x, 1024.0 - 256.0 * z, 0.0)
	_holder.position.y = clampf(_holder.position.y, 600.0 - 150.0 * z, 0.0)


func _spawn_puff() -> void:
	var f: Array = _spots["fires"][_rng.randi() % _spots["fires"].size()]
	_puffs.append([float(f[0]) + _rng.randf_range(-1, 1), float(f[1]) - 2.0, 0.0, _rng.randf_range(3.0, 5.5)])


## Smoke drawn in whole picture pixels so it stays pixel art when zoomed. Opaque pixels thinned out
## with a checker pattern as a puff ages, instead of see-through colour.
func _draw_smoke() -> void:
	for p: Array in _puffs:
		var k: float = p[2] / p[3]
		var r := int(1.0 + k * 5.0)
		var c := Color(0.16, 0.13, 0.13).lerp(Color(0.36, 0.32, 0.32), k)
		var cx := int(p[0])
		var cy := int(p[1])
		for dy in range(-r, r + 1):
			var w := int(sqrt(float(r * r - dy * dy)))
			if k < 0.45:
				_smoke.draw_rect(Rect2(cx - w, cy + dy, w * 2 + 1, 1), c)
			else:
				var step := 2 if k < 0.8 else 3
				for x in range(cx - w, cx + w + 1):
					if (x + cy + dy) % step == 0:
						_smoke.draw_rect(Rect2(x, cy + dy, 1, 1), c)


func _unhandled_input(event: InputEvent) -> void:
	if not _playing:
		return
	if event.is_action_pressed(&"interact") or event.is_action_pressed(&"confirm") or event.is_action_pressed(&"ui_accept"):
		get_viewport().set_input_as_handled()
		_finish()


func _finish() -> void:
	if not _playing:
		return
	_playing = false
	done.emit()
