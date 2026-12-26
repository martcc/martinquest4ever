extends CanvasLayer
## Dice popups.
##   await dice.ask("ROLL PERCEPTION?", "SANJEEV  +2")                  -> true for YES
##   await dice.check("PERCEPTION (BEN)", Dice.d20(), 2, 12, "DC")      -> true on a pass
##   await dice.raw("PERCEPTION")                                       -> the face rolled, 1-20
## check() throws a real d20: a 3D die tumbles across a tray with physics, slowed down, and the
## face that ends up on top is the roll (the d passed in only matters for advantage/disadvantage,
## whose second die is rolled the plain way). The pixelated tray matches the game's look.
## A button skips the wait once the die has landed. Natural 20 always passes, natural 1 always fails.

## How long the die tumbles, and how long the result stays up.
@export var tumble_time := 0.55
@export var hold_time := 1.0

var _root: Control
var _void: TextureRect
var _shade: ColorRect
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

# --- the 3D tray
const PHI := 1.618034
const TRAY := Vector2(9.0, 6.0)      # floor size in metres (the die is 2 m across)
## Less than Earth's gravity and a wide tray: the roll is slow enough to follow.
@export var tray_gravity := 12.4   # 5.5 x 1.5^2: with the throw x1.5, the same roll plays 1.5x faster
@export var roll_max_time := 9.0
var _vp: SubViewport
var _view: TextureRect
var _cam: Camera3D
var _d20: RigidBody3D
var _faces: Array[Dictionary] = []    # {"normal": Vector3 (die space), "value": int}
var _landed := false
var _rolling := false
var _knock: AudioStreamPlayer

# --- yes / no
const NIGHT_UI := preload("res://scripts/ui/night_ui.gd")
var _ask_root: Control
var _ask_box: Control
var _ask_names: Array = []
var _ask_cancel := -1
var _ask_q: Label
var _ask_detail: Label
var _ask_opts: Array[Label] = []
var _ask_pick := 0
var _ask_open := false
signal _asked(pick: int)


func _ready() -> void:
	layer = 30
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_shade = ColorRect.new()
	_shade.color = Color(0, 0, 0, 0.6)
	_shade.position = Vector2(312, 170)
	_shade.size = Vector2(400, 250)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_shade)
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
	_sfx.stream = load("res://assets/sfx/die_tick.wav")
	_sfx.volume_db = -18.0
	add_child(_sfx)
	_knock = AudioStreamPlayer.new()
	_knock.stream = load("res://assets/sfx/die_knock.wav")
	_knock.volume_db = -10.0
	add_child(_knock)
	_root.visible = false
	_build_tray()
	_build_ask()


# ------------------------------------------------------------------ yes / no

func _build_ask() -> void:
	_ask_root = Control.new()
	_ask_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ask_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_ask_root)
	# The talk box's own window (violet glass, framed, solid), so whatever is behind the box (a
	# whiteboard, a sign) never reads through the question.
	_ask_box = Control.new()
	_ask_box.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_ask_box.draw.connect(func() -> void:
		var T: Dictionary = NIGHT_UI.PAL
		NIGHT_UI.panel(_ask_box, T, Rect2(Vector2.ZERO, _ask_box.size)))
	_ask_box.resized.connect(_ask_box.queue_redraw)
	_ask_box.position = Vector2(332, 190)
	_ask_box.size = Vector2(360, 150)
	_ask_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ask_root.add_child(_ask_box)
	_ask_q = _label(Vector2(332, 204), Vector2(360, 32), 22, _ask_root)
	_ask_detail = _label(Vector2(332, 238), Vector2(360, 22), 13, _ask_root)
	_ask_detail.add_theme_color_override("font_color", Color(0.75, 0.73, 0.68))
	_ask_root.visible = false


## A yes/no box. Left/right (A/D) picks, E or Enter confirms; I or Esc means no.
func ask(question: String, detail := "") -> bool:
	return await choose(question, ["YES", "NO"], detail, 1) == 0


## The same box with any options side by side (WHO SHOULD GO IN?). Returns the index picked;
## I or Esc returns cancel_index (-1: can't back out).
func choose(question: String, options: Array, detail := "", cancel_index := -1) -> int:
	for o in _ask_opts:
		o.queue_free()
	_ask_opts.clear()
	_ask_names = options
	_ask_cancel = cancel_index
	var font := _ask_q.get_theme_font("font")
	# each slot fits its name with the "> <" arrows round it, plus a gap, so arrows never overlap a neighbour
	var slot := 140.0 if options.size() <= 2 else 170.0
	for o in options:
		slot = maxf(slot, font.get_string_size("> %s <" % String(o), HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 36.0)
	var w := maxf(360.0, slot * options.size() + 40.0)
	w = maxf(w, font.get_string_size(question, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x + 48.0)
	var x0 := 512.0 - w / 2.0
	_ask_box.position.x = x0
	_ask_box.size.x = w
	_ask_q.position.x = x0
	_ask_q.size.x = w
	_ask_detail.position.x = x0
	_ask_detail.size.x = w
	# With no detail line the box is shorter and the question sits as far from the top as the
	# options sit from the bottom, so the text is centred in the box instead of hugging the top.
	var has_detail := detail != ""
	_ask_box.size.y = 150.0 if has_detail else 124.0
	_ask_q.position.y = 204.0 if has_detail else 210.0
	_ask_detail.visible = has_detail
	var opt_y := 284.0 if has_detail else 266.0
	for i in options.size():
		var cx := 512.0 + (i - (options.size() - 1) / 2.0) * slot
		var o := _label(Vector2(cx - slot / 2.0, opt_y), Vector2(slot, 34), 20, _ask_root)
		_ask_opts.append(o)
	_ask_q.text = question
	_ask_detail.text = detail
	_ask_pick = 0
	_paint_ask()
	_ask_root.visible = true
	_ask_open = true
	var pick: int = await _asked
	_ask_open = false
	_ask_root.visible = false
	return pick


func _paint_ask() -> void:
	for i in _ask_opts.size():
		var on := i == _ask_pick
		_ask_opts[i].text = ("> %s <" if on else "%s") % String(_ask_names[i])
		_ask_opts[i].add_theme_color_override("font_color", Color(1, 0.95, 0.8) if on else Color(0.5, 0.5, 0.5))


func _ask_input(event: InputEvent) -> void:
	if event.is_echo() or not event.is_pressed():
		return
	if event.is_action(&"move_left") or event.is_action(&"ui_left"):
		_ask_pick = maxi(0, _ask_pick - 1)
	elif event.is_action(&"move_right") or event.is_action(&"ui_right"):
		_ask_pick = mini(_ask_opts.size() - 1, _ask_pick + 1)
	elif event.is_action(&"interact") or event.is_action(&"confirm") or event.is_action(&"ui_accept"):
		get_viewport().set_input_as_handled()
		Game.play_select()
		_asked.emit(_ask_pick)
		return
	elif event.is_action(&"back") or event.is_action(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		if _ask_cancel >= 0:
			_asked.emit(_ask_cancel)
		return
	else:
		return
	Game.play_select()
	_paint_ask()
	get_viewport().set_input_as_handled()


# ------------------------------------------------------------------ the tray and the die

func _build_tray() -> void:
	_vp = SubViewport.new()
	_vp.size = Vector2i(270, 180)          # drawn at 2x with nearest filtering: chunky pixels
	_vp.own_world_3d = true
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_vp.transparent_bg = true               # no table: the die tumbles in the dark over the game
	add_child(_vp)
	# A soft pool of darkness behind it, fading out to nothing.
	var img := Image.create(96, 64, false, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 96:
			var r := Vector2((x - 47.5) / 48.0, (y - 31.5) / 32.0).length()
			var a := 0.95 * (1.0 - smoothstep(0.35, 1.0, r))
			img.set_pixel(x, y, Color(0.02, 0.0, 0.04, a))
	var void_tex := ImageTexture.create_from_image(img)
	_void = TextureRect.new()
	_void.texture = void_tex
	_void.stretch_mode = TextureRect.STRETCH_SCALE
	_void.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_void.position = Vector2(512 - 420, 40)
	_void.size = Vector2(840, 560)
	_void.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_void)
	_void.visible = false
	_view = TextureRect.new()
	_view.texture = _vp.get_texture()
	_view.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_view.position = Vector2(512 - 270, 116)
	_view.size = Vector2(540, 360)
	_view.stretch_mode = TextureRect.STRETCH_SCALE
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_view)
	_view.visible = false

	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 0, 0)   # fully clear, or the tray rectangle shows up grey
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.55, 0.6)
	env.ambient_light_energy = 0.6
	var we := WorldEnvironment.new()
	we.environment = env
	_vp.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-60, 30, 0)
	sun.light_energy = 1.3
	sun.shadow_enabled = true
	_vp.add_child(sun)
	_cam = Camera3D.new()
	_cam.fov = 42.0
	_vp.add_child(_cam)

	# An invisible floor and walls keep the die in; nothing of the tray is drawn.
	_static_box(Vector3(TRAY.x, 1, TRAY.y), Vector3(0, -0.5, 0), null)
	for side in [-1, 1]:
		_static_box(Vector3(TRAY.x, 10, 0.5), Vector3(0, 5.5, side * (TRAY.y + 0.5) / 2.0), null)
		_static_box(Vector3(0.5, 10, TRAY.y), Vector3(side * (TRAY.x + 0.5) / 2.0, 5.5, 0), null)
	_static_box(Vector3(TRAY.x, 0.5, TRAY.y), Vector3(0, 10.5, 0), null)   # lid

	_d20 = _make_d20()
	_vp.add_child(_d20)
	_d20.freeze = true


func _static_box(size: Vector3, pos: Vector3, mat: Material) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	if mat:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = size
		bm.material = mat
		mi.mesh = bm
		body.add_child(mi)
	var pm := PhysicsMaterial.new()
	pm.bounce = 0.25
	pm.friction = 0.8
	body.physics_material_override = pm
	_vp.add_child(body)


## A d20: an icosahedron with flat faces and a number on each face. Opposite faces add up to 21,
## like a real die.
func _make_d20() -> RigidBody3D:
	var v: Array[Vector3] = []
	for a in [-1.0, 1.0]:
		for b in [-PHI, PHI]:
			v.append(Vector3(0, a, b).normalized())
			v.append(Vector3(a, b, 0).normalized())
			v.append(Vector3(b, 0, a).normalized())
	var edge := INF
	for i in v.size():
		for j in range(i + 1, v.size()):
			edge = minf(edge, v[i].distance_to(v[j]))
	var tris: Array = []
	for i in v.size():
		for j in range(i + 1, v.size()):
			if absf(v[i].distance_to(v[j]) - edge) > 0.01:
				continue
			for k in range(j + 1, v.size()):
				if absf(v[i].distance_to(v[k]) - edge) < 0.01 and absf(v[j].distance_to(v[k]) - edge) < 0.01:
					var t := [v[i], v[j], v[k]]
					var n: Vector3 = (t[1] - t[0]).cross(t[2] - t[0])
					if n.dot(t[0] + t[1] + t[2]) < 0.0:
						t = [v[i], v[k], v[j]]
					tris.append(t)
	# numbers: pair each face with its opposite
	_faces.clear()
	var normals: Array[Vector3] = []
	for t in tris:
		normals.append(((t[0] + t[1] + t[2]) / 3.0).normalized())
	var values: Array[int] = []
	values.resize(tris.size())
	values.fill(0)
	var next := 1
	for i in tris.size():
		if values[i] != 0:
			continue
		values[i] = next
		for j in tris.size():
			if values[j] == 0 and normals[i].dot(normals[j]) < -0.99:
				values[j] = 21 - next
		next += 1

	var body := RigidBody3D.new()
	body.mass = 1.0
	var pm := PhysicsMaterial.new()
	pm.bounce = 0.3
	pm.friction = 0.7
	body.physics_material_override = pm
	body.angular_damp = 0.6
	body.linear_damp = 0.15
	body.continuous_cd = true
	var shape := CollisionShape3D.new()
	var conv := ConvexPolygonShape3D.new()
	conv.points = PackedVector3Array(v)
	shape.shape = conv
	body.add_child(shape)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for t in tris:
		var n: Vector3 = (t[1] - t[0]).cross(t[2] - t[0]).normalized()
		for p: Vector3 in [t[0], t[2], t[1]]:
			st.set_normal(n)
			st.add_vertex(p)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.32, 0.12, 0.42)
	mat.roughness = 0.35
	mat.metallic_specular = 0.6
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	body.add_child(mi)

	for i in tris.size():
		var t: Array = tris[i]
		var c: Vector3 = (t[0] + t[1] + t[2]) / 3.0
		var n := normals[i]
		var lab := Label3D.new()
		lab.text = str(values[i]) + ("." if values[i] in [6, 9] else "")
		lab.font_size = 64
		lab.outline_size = 0
		lab.pixel_size = 0.0042
		lab.modulate = Color(0.97, 0.93, 0.8)
		lab.double_sided = false
		var up: Vector3 = (t[0] - c).normalized()
		lab.transform = Transform3D(Basis.looking_at(-n, up), c * 1.003)
		body.add_child(lab)
		_faces.append({"normal": n, "value": values[i]})
	return body


## Throws the die and waits for it to stop. Returns the number on top.
func _throw() -> int:
	_landed = false
	PhysicsServer3D.area_set_param(_d20.get_world_3d().space, PhysicsServer3D.AREA_PARAM_GRAVITY, tray_gravity)
	_cam.position = Vector3(0, 8.2, 6.2)
	_cam.look_at(Vector3(0, 0, 0.5))
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var from_left := randf() < 0.5
	_d20.freeze = false
	_d20.global_transform = Transform3D(Basis(Quaternion.from_euler(Vector3(randf() * TAU, randf() * TAU, randf() * TAU))),
			Vector3((-1 if from_left else 1) * (TRAY.x / 2.0 - 1.3), 3.0, randf_range(-1.2, 1.2)))
	# thrown across the tray, roughly at the middle
	var aim := Vector3(randf_range(-1.0, 1.0), 0.0, randf_range(-0.8, 0.8)) - Vector3(_d20.global_position.x, 0.0, _d20.global_position.z)
	_d20.linear_velocity = aim.normalized() * randf_range(10.5, 13.5) + Vector3(0, randf_range(0.0, 1.5), 0)
	_d20.angular_velocity = Vector3(randf_range(-13.5, 13.5), randf_range(-13.5, 13.5), randf_range(-13.5, 13.5))
	var t := 0.0
	var still := 0.0
	var last_v := 0.0
	while t < roll_max_time:
		await get_tree().physics_frame
		var dt := get_physics_process_delta_time()
		t += dt
		var v := _d20.linear_velocity.length()
		# clack when it hits the floor or a wall hard
		if last_v - v > 1.2:
			_knock.pitch_scale = randf_range(0.85, 1.1)
			_knock.play()
		last_v = v
		if v < 0.06 and _d20.angular_velocity.length() < 0.06:
			still += dt
			if still > 0.22:
				if _top_dot() > 0.93:
					break
				# balanced on an edge: nudge it over
				_d20.apply_central_impulse(Vector3(randf_range(-0.6, 0.6), 0.8, randf_range(-0.6, 0.6)))
				still = 0.0
		else:
			still = 0.0
	_d20.freeze = true
	_landed = true
	return _top_value()


func _top_dot() -> float:
	var best := -2.0
	for f in _faces:
		best = maxf(best, (_d20.global_basis * (f["normal"] as Vector3)).dot(Vector3.UP))
	return best


func _top_value() -> int:
	var best := -2.0
	var val := 1
	for f in _faces:
		var d := (_d20.global_basis * (f["normal"] as Vector3)).dot(Vector3.UP)
		if d > best:
			best = d
			val = f["value"]
	return val


## Slowly moves the camera over the die so the top face reads clearly.
func _close_up() -> void:
	var p := _d20.global_position
	var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var start := _cam.global_transform
	var end_pos := p + Vector3(0, 4.6, 0.9)
	var end := Transform3D(Basis.looking_at(p - end_pos, Vector3.UP), end_pos)
	tw.tween_method(func(k: float) -> void: _cam.global_transform = start.interpolate_with(end, k), 0.0, 1.0, 0.6)
	await tw.finished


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
	if _ask_open:
		_ask_input(event)
		return
	if _root.visible and Game.is_any_button(event):
		# the die is always watched to the end; a button only cuts the wait after it lands
		if _rolling and not _landed:
			get_viewport().set_input_as_handled()
			return
		_skip = true
		get_viewport().set_input_as_handled()


## A d20 check against a DC or AC. d is from Dice.d20(). Returns whether it passed.
func check(title: String, d: Dictionary, mod: int, target: int, target_name := "DC") -> bool:
	var real := await _roll_for_real(title)
	var rolls: Array = d["rolls"].duplicate()
	rolls[0] = real
	var kept: int = real
	if rolls.size() > 1:
		kept = maxi(rolls[0], rolls[1]) if d["kept"] == maxi(d["rolls"][0], d["rolls"][1]) else mini(rolls[0], rolls[1])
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
	var other := ""
	if rolls.size() > 1:
		other = str(rolls[1] if rolls[0] == kept else rolls[0])
	var math := "%d %s = %d   vs %s %d" % [kept, Dice.mod_text(mod), total, target_name, target]
	if mod == 0:
		math = "ROLLED %d   NEEDED %d" % [kept, target]
	await _show_result(kept, other, math, verdict, Color(0.5, 1, 0.6) if passed else Color(1, 0.45, 0.4))
	return passed


## Opens the tray and throws the 3D die. The popup stays up for _show_result.
func _roll_for_real(title: String) -> int:
	_skip = false
	_title.text = title
	_math.text = ""
	_verdict.text = ""
	_num.text = ""
	_num2.text = ""
	_die.visible = false
	_view.visible = true
	_void.visible = true
	_shade.visible = false
	_shade.position = Vector2(222, 78)
	_shade.size = Vector2(580, 472)
	_title.position = Vector2(222, 86)
	_title.size = Vector2(580, 24)
	_math.position = Vector2(222, 480)
	_math.size = Vector2(580, 24)
	_verdict.position = Vector2(222, 504)
	_verdict.size = Vector2(580, 40)
	_root.visible = true
	_rolling = true
	var value := await _throw()
	await _close_up()
	_rolling = false
	return value


func _show_result(kept: int, second: String, math: String, verdict: String, color: Color) -> void:
	_math.text = math + ("   (other die %s)" % second if second != "" else "")
	_verdict.text = verdict
	_verdict.add_theme_color_override("font_color", color)
	_skip = false
	var t := 0.0
	while t < hold_time + 1.2 and not _skip:
		t += get_process_delta_time()
		await get_tree().process_frame
	_root.visible = false
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_restore_flat_layout()


func _restore_flat_layout() -> void:
	_view.visible = false
	_void.visible = false
	_shade.visible = true
	_die.visible = true
	_shade.position = Vector2(312, 170)
	_shade.size = Vector2(400, 250)
	_title.position = Vector2(312, 178)
	_title.size = Vector2(400, 24)
	_math.position = Vector2(312, 326)
	_math.size = Vector2(400, 24)
	_verdict.position = Vector2(312, 356)
	_verdict.size = Vector2(400, 40)


## A raw d20 thrown in the 3D tray, with no bonus and no target: returns the face that lands on
## top, for rolls whose result picks a reward tier.  label(n) -> the line shown under the die.
##   var n := await dice.raw("PERCEPTION", func(n): return "NOTHING" if n <= 5 else "%d SILVER" % ((n - 1) / 5))
func raw(title: String, label := Callable()) -> int:
	var n := await _roll_for_real(title)
	var line: String = label.call(n) if label.is_valid() else ""
	await _show_result(n, "", "ROLLED %d" % n, line, Color(1, 0.85, 0.45))
	return n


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
			_sfx.pitch_scale = randf_range(0.9, 1.15)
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
