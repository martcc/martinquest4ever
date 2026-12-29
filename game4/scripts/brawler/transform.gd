extends CanvasLayer
## Martin turns into the Masked Minion (Martin, 2026-12-28): a magical-girl style transformation
## between the turn-based fight and the beat 'em up (battle.gd _brawl).
## STAND-IN until the drawn sequence is ready: the screen goes pink, his silhouette spins in a
## column of light with ribbons and sparkles round him, a white flash, then him tinted pink and
## MASKED MINION! slams in. The real frames will go in res://assets/brawler/transform/ (0.png,
## 1.png ...); when that folder has frames they play instead, at FPS, over the same pink background.

const FONT := preload("res://assets/fonts/PressStart2P-Regular.ttf")
const VIEW := Vector2(1024, 600)
const FRAMES_DIR := "res://assets/brawler/transform"
const FPS := 8.0
const SIL := """shader_type canvas_item;
uniform float white : hint_range(0.0, 1.0) = 1.0;
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	COLOR = vec4(mix(c.rgb, vec3(1.0), white), c.a);
}"""
const PINK := Color(1.0, 0.45, 0.75)

var _rng := RandomNumberGenerator.new()
var _root: Control


func play(host: Node, martin: Node2D) -> void:
	layer = 45
	host.add_child(self)
	_root = Control.new()
	_root.size = VIEW
	add_child(_root)
	var bg := ColorRect.new()
	bg.size = VIEW
	bg.color = Color(0.25, 0.02, 0.15)
	bg.modulate.a = 0.0
	_root.add_child(bg)
	await create_tween().tween_property(bg, "modulate:a", 1.0, 0.4).finished
	var beam := ColorRect.new()
	beam.color = Color(1, 0.85, 0.95, 0.5)
	beam.size = Vector2(0, VIEW.y)
	beam.position = Vector2(VIEW.x / 2.0, 0)
	_root.add_child(beam)
	var tw := create_tween().set_parallel()
	tw.tween_property(beam, "size:x", 220.0, 0.4)
	tw.tween_property(beam, "position:x", VIEW.x / 2.0 - 110.0, 0.4)
	tw.tween_property(bg, "color", Color(0.55, 0.1, 0.35), 0.6)
	var drawn := _drawn_frames()
	if not drawn.is_empty():
		await _play_drawn(drawn)
	else:
		await _stand_in(martin)
	# a straight cut to the beat 'em up (Martín): no fade, so the fight never shows in between;
	# battle.gd builds the brawler in this same frame
	queue_free()


## Starts loading the drawn frames in the background (battle.gd calls it while the party talks), so
## nothing stalls between the zoom on Martin and the first frame.
static func warm() -> void:
	for p in _frame_paths():
		if not ResourceLoader.has_cached(p):
			ResourceLoader.load_threaded_request(p)


static func _frame_paths() -> Array[String]:
	var out: Array[String] = []
	var d := DirAccess.open(FRAMES_DIR)
	if d == null:
		return out
	var nums: Array[int] = []
	for f in d.get_files():
		var n := f.trim_suffix(".import")
		if n.get_extension().to_lower() == "png" and n.get_basename().is_valid_int() and not nums.has(n.get_basename().to_int()):
			nums.append(n.get_basename().to_int())
	nums.sort()
	for n in nums:
		out.append("%s/%d.png" % [FRAMES_DIR, n])
	return out


func _drawn_frames() -> Array[Texture2D]:
	var out: Array[Texture2D] = []
	for p in _frame_paths():
		if ResourceLoader.load_threaded_get_status(p) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			out.append(ResourceLoader.load_threaded_get(p))
		else:
			out.append(load(p))
	return out


func _play_drawn(frames: Array[Texture2D]) -> void:
	var tr := TextureRect.new()
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.size = VIEW
	_root.add_child(tr)
	for tex in frames:
		tr.texture = tex
		_sparkles(3)
		await get_tree().create_timer(1.0 / FPS).timeout
	await get_tree().create_timer(0.6).timeout


func _stand_in(martin: Node2D) -> void:
	# his silhouette, from his fight stance
	var tex: Texture2D = null
	if martin is PartyMember:
		var pm := martin as PartyMember
		tex = pm.sprite.sprite_frames.get_frame_texture(pm.sprite.animation, pm.sprite.frame)
	var body := Sprite2D.new()
	body.texture = tex
	body.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	body.position = VIEW / 2.0 + Vector2(0, 10)
	body.scale = Vector2.ONE * 3.6
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = SIL
	body.material = mat
	_root.add_child(body)
	# ribbons spiralling round him
	var ribbons: Array[Line2D] = []
	for i in 3:
		var l := Line2D.new()
		l.width = 10.0
		l.default_color = [PINK, Color(1, 1, 1), Color(1, 0.8, 0.3)][i]
		l.joint_mode = Line2D.LINE_JOINT_ROUND
		_root.add_child(l)
		ribbons.append(l)
	var whoosh := AudioStreamPlayer.new()
	whoosh.stream = load("res://assets/sfx/spirit_chosen.wav")
	whoosh.volume_db = -6.0
	add_child(whoosh)
	whoosh.play()
	var t := 0.0
	var spin_time := 2.6
	while t < spin_time:
		var dt := get_process_delta_time()
		t += dt
		var spin := t * (4.0 + t * 3.0)
		body.scale.x = 3.6 * cos(spin)   # spinning on the spot, faster and faster
		body.position = Vector2(VIEW.x / 2.0, VIEW.y / 2.0 + 10.0 - t * 12.0)
		for i in ribbons.size():
			var pts := PackedVector2Array()
			for k in 40:
				var u := k / 39.0
				var a := spin * 1.3 + u * TAU * 1.5 + i * TAU / 3.0
				var y := lerpf(VIEW.y - 40.0, 60.0, u) - t * 20.0
				pts.append(Vector2(VIEW.x / 2.0 + cos(a) * (120.0 - u * 50.0), y + sin(a) * 18.0))
			ribbons[i].points = pts
			ribbons[i].modulate.a = minf(1.0, t * 2.0)
		if _rng.randf() < 0.5:
			_sparkles(1)
		await get_tree().process_frame
	# flash, and he's the Masked Minion
	var flash := ColorRect.new()
	flash.size = VIEW
	flash.color = Color.WHITE
	_root.add_child(flash)
	for l in ribbons:
		l.queue_free()
	body.scale = Vector2(3.6, 3.6)
	body.position = VIEW / 2.0 - Vector2(0, 20)
	mat.set_shader_parameter("white", 0.0)
	body.modulate = Color(1.0, 0.72, 0.9)
	var ft := create_tween()
	ft.tween_property(flash, "modulate:a", 0.0, 0.5)
	_sparkles(24)
	var title := Label.new()
	title.text = "MASKED MINION!"
	title.add_theme_font_override("font", FONT)
	title.add_theme_font_size_override("font_size", 46)
	title.add_theme_color_override("font_color", Color(1, 0.9, 0.97))
	title.add_theme_color_override("font_outline_color", Color(0.45, 0.0, 0.25))
	title.add_theme_constant_override("outline_size", 14)
	title.size = Vector2(VIEW.x, 70)
	title.position = Vector2(0, VIEW.y - 130)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.pivot_offset = title.size / 2.0
	title.scale = Vector2.ONE * 3.0
	_root.add_child(title)
	create_tween().tween_property(title, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var slam := AudioStreamPlayer.new()
	slam.stream = load("res://assets/sfx/reveal_sting.wav")
	slam.volume_db = -4.0
	add_child(slam)
	slam.play()
	await get_tree().create_timer(1.8).timeout


func _sparkles(n: int) -> void:
	for i in n:
		var p := Polygon2D.new()
		var pts := PackedVector2Array()
		for k in 8:
			var r := 12.0 if k % 2 == 0 else 3.0
			var a := TAU * k / 8.0
			pts.append(Vector2(cos(a), sin(a)) * r)
		p.polygon = pts
		p.color = [Color.WHITE, Color(1, 0.8, 0.95), Color(1, 0.95, 0.5)][_rng.randi() % 3]
		p.position = VIEW / 2.0 + Vector2(_rng.randf_range(-260, 260), _rng.randf_range(-260, 240))
		p.scale = Vector2.ZERO
		_root.add_child(p)
		var tw := create_tween()
		tw.tween_property(p, "scale", Vector2.ONE * _rng.randf_range(0.8, 1.8), 0.2)
		tw.tween_property(p, "scale", Vector2.ZERO, 0.3)
		tw.tween_callback(p.queue_free)
