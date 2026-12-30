extends Node2D
## One fighter in the beat 'em up (scripts/brawler/brawler.gd): the Masked Minion or a foe.
## It lives on the floor at gpos (x along the stage, y = depth on the floor band) and can be h px off
## the floor (jumps, being launched). brawler.gd decides what it does; this holds its body: the
## sprite, its shadow, moving, falling, getting hit, and the animation fallbacks.

## An animation that isn't drawn yet plays the first of these that is.
const FALLBACK := {
	&"punch2": [&"punch"], &"punch3": [&"punch2", &"punch"], &"kick": [&"punch3", &"punch"],
	&"jump": [&"walk", &"idle"], &"jump_kick": [&"kick", &"punch"], &"slam": [&"punch"],
	&"getup": [&"idle"], &"down": [&"hurt", &"idle"], &"hurt": [&"idle"], &"win": [&"idle"],
	&"walk": [&"idle"], &"punch": [&"idle"], &"charge": [&"walk", &"idle"], &"flex": [&"idle"],
}
const GRAVITY := 2600.0
const ANIM_NAMES := ["idle", "walk", "punch", "punch2", "punch3", "kick", "jump", "jump_kick", "slam",
	"hurt", "down", "getup", "win", "charge", "flex", "stomp"]

var spec: Dictionary
var kind := ""          # "hero" or the foe's key in brawler.json
var display_name := ""
var hero := false
var hp := 10
var max_hp := 10
var gpos := Vector2.ZERO   # x on the stage, y = depth (the floor band)
var h := 0.0               # height off the floor
var vh := 0.0              # upward speed
var vel := Vector2.ZERO    # knockback slide along the floor
var facing := 1
var state := &"idle"       # idle walk attack hurt air down getup dead
var t := 0.0               # time in this state
var invuln := 0.0
var cooldown := 0.0
var move := {}             # the attack being thrown (hero: a brawler.json move; foe: its punch/slam)
var move_name := &""
var hit_done := false
var queued := &""          # the hero's next combo hit, pressed during this one
var hits_taken := 0        # hits in a row: the third knocks the hero down
var hits_clock := 0.0
var attacks := 0           # foe: swings thrown (Titan slams every few)
var side := 1              # foe: which side of the hero it wants to stand on
var sprite: AnimatedSprite2D
var half_w := 40.0         # half the drawn body's width on screen (idle), for hit boxes: _measure()
var shadow: Polygon2D
var _raw_faces := 1
var _tint := Color.WHITE


## Martín: the bandages after the temple are a permanent outfit change. Swaps every art path's
## folder (masked_minion -> masked_minion_bandaged), keeping the animation that's playing.
func reskin(from_dir: String, to_dir: String) -> void:
	var art: Dictionary = (spec.get("art", {}) as Dictionary).duplicate(true)
	for n in art:
		var a: Array = art[n]
		var p := String(a[0]).replace(from_dir, to_dir)
		if ResourceLoader.exists(p):
			a[0] = p
	var s2 := spec.duplicate()
	s2["art"] = art
	s2["frames_dir"] = String(spec.get("frames_dir", "")).replace(from_dir, to_dir)
	var cur := sprite.animation
	var old := sprite
	spec = s2
	sprite = _build_sprite(art, float(spec.get("scale", 2.75)), float(spec.get("feet", 0)))
	sprite.self_modulate = _tint
	sprite.flip_h = old.flip_h
	add_child(sprite)
	old.queue_free()
	anim(cur, true)


func setup(key: String, s: Dictionary) -> void:
	kind = key
	spec = s
	hero = key == "hero"
	display_name = String(s.get("name", key.to_upper()))
	max_hp = int(s.get("hp", 10))
	hp = max_hp
	_raw_faces = int(s.get("faces", 1))
	if s.has("tint"):
		var tn: Array = s["tint"]
		_tint = Color(tn[0], tn[1], tn[2])
	shadow = Polygon2D.new()
	var pts := PackedVector2Array()
	for i in 20:
		var a := TAU * i / 20.0
		pts.append(Vector2(cos(a) * 46.0, sin(a) * 11.0))
	shadow.polygon = pts
	shadow.color = Color(0, 0, 0, 0.35)
	shadow.z_as_relative = false
	add_child(shadow)
	sprite = _build_sprite(s.get("art", {}), float(s.get("scale", 2.75)), float(s.get("feet", 0)))
	sprite.self_modulate = _tint
	add_child(sprite)
	anim(&"idle")
	_measure()


## How wide the body really is on screen, from the idle picture's drawn pixels (Martín: kicks that
## visibly hit Titan did nothing, the hit box was the size of a goon).
func _measure() -> void:
	var fr := sprite.sprite_frames
	var a: StringName = &"idle" if fr.has_animation(&"idle") else fr.get_animation_names()[0]
	var tex := fr.get_frame_texture(a, 0)
	var img := tex.get_image() if tex != null else null
	if img == null:
		return
	half_w = img.get_used_rect().size.x * absf(sprite.scale.x) / 2.0


func _build_sprite(art: Dictionary, px: float, feet: float) -> AnimatedSprite2D:
	var frames := SpriteFrames.new()
	frames.remove_animation(&"default")
	var height := 100.0
	for n: String in art:
		var a: Array = art[n]
		if not ResourceLoader.exists(a[0]):
			continue   # not drawn yet: FALLBACK covers it
		var tex: Texture2D = load(a[0])
		var w: int = a[1]
		height = tex.get_height()
		frames.add_animation(n)
		frames.set_animation_speed(n, a[3])
		frames.set_animation_loop(n, a[4])
		for f in a[2]:
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(int(f) * w, 0, w, tex.get_height())
			frames.add_frame(n, at)
	# Hand-drawn frames (Martin draws them): res://assets/brawler/<who>/<anim>/ holding 0.png, 1.png ...
	# replaces that animation's stand-in. Any size; the feet go on the bottom edge. fps from "fps"
	# (low on purpose: choppy), "loop" lists which loop.
	var dir: String = spec.get("frames_dir", "res://assets/brawler/%s" % kind)
	var fps: Dictionary = spec.get("fps", {})
	var drawn := false
	for n: String in ANIM_NAMES:
		var files := _frame_files("%s/%s" % [dir, n])
		if files.is_empty():
			continue
		if frames.has_animation(n):
			frames.remove_animation(n)
		frames.add_animation(n)
		frames.set_animation_speed(n, float(fps.get(n, 8.0)))
		frames.set_animation_loop(n, n in ["idle", "walk"])
		for f: String in files:
			var tex: Texture2D = load(f)
			frames.add_frame(n, tex)
		if n == "idle":
			height = (load(files[0]) as Texture2D).get_height()
			drawn = true
	var s := AnimatedSprite2D.new()
	s.sprite_frames = frames
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.centered = true
	s.offset = Vector2(0, -height / 2.0 + feet)   # feet on the node
	s.scale = Vector2.ONE * px
	if drawn:   # drawings come in at any size: scale them to "drawn_height" screen px tall
		s.scale = Vector2.ONE * float(spec.get("drawn_height", 190.0)) / height
	return s


## The numbered frame pictures in a folder, in order (0.png, 1.png ... 10.png). In an exported
## game the folder lists .import files, so those count too.
func _frame_files(path: String) -> Array[String]:
	var out: Array[String] = []
	var d := DirAccess.open(path)
	if d == null:
		return out
	var nums: Array[int] = []
	for f in d.get_files():
		var name := f.trim_suffix(".import")
		if name.get_extension().to_lower() == "png" and name.get_basename().is_valid_int():
			var n := name.get_basename().to_int()
			if not nums.has(n):
				nums.append(n)
	nums.sort()
	for n in nums:
		out.append("%s/%d.png" % [path, n])
	return out


## Plays an animation, or the nearest one that's drawn. restart: from frame 0 even if it's on.
func anim(n: StringName, restart := false) -> void:
	var pick := n
	if not sprite.sprite_frames.has_animation(pick):
		pick = &""
		for f: StringName in FALLBACK.get(n, []):
			if sprite.sprite_frames.has_animation(f):
				pick = f
				break
		if pick == &"":
			pick = &"idle" if sprite.sprite_frames.has_animation(&"idle") else sprite.sprite_frames.get_animation_names()[0]
	if sprite.animation != pick or restart or not sprite.is_playing():
		sprite.play(pick)
		if restart:
			sprite.frame = 0


func set_state(s: StringName) -> void:
	state = s
	t = 0.0


func face(dir: int) -> void:
	if dir != 0:
		facing = signi(dir)


func alive() -> bool:
	return state != &"dead" and hp > 0


## Free to act: standing, walking or idle, not hit, down or mid-swing.
func can_act() -> bool:
	return state in [&"idle", &"walk"]


func on_floor() -> bool:
	return h <= 0.0 and vh <= 0.0


## Body step: knockback slide, gravity, the sprite's place and draw order. brawler.gd moves gpos
## itself when walking.
func step(delta: float, floor_band: Vector2, xmin: float, xmax: float) -> void:
	t += delta
	invuln = maxf(0.0, invuln - delta)
	cooldown = maxf(0.0, cooldown - delta)
	hits_clock = maxf(0.0, hits_clock - delta)
	if hits_clock == 0.0:
		hits_taken = 0
	if vel != Vector2.ZERO:
		gpos += vel * delta
		if on_floor():
			vel = vel.move_toward(Vector2.ZERO, 1400.0 * delta)
	if h > 0.0 or vh > 0.0:
		vh -= GRAVITY * delta
		h = maxf(0.0, h + vh * delta)
		if h == 0.0:
			vh = 0.0
	if not has_meta("free_y"):   # set while he's stepping into / out of an elevator at the back wall
		gpos.y = clampf(gpos.y, floor_band.x, floor_band.y)
	gpos.x = clampf(gpos.x, xmin, xmax)
	position = Vector2(gpos.x, gpos.y - h)
	shadow.position = Vector2(0, h)
	shadow.scale = Vector2.ONE * clampf(1.0 - h / 400.0, 0.5, 1.0)
	z_index = int(gpos.y)
	sprite.flip_h = facing != _raw_faces
	# blinking while invulnerable after getting up
	# hidden while something else stands in for it (Titan's flat drawing: the "cutout"/"hide_sprite" meta)
	sprite.visible = not has_meta("cutout") and not has_meta("hide_sprite") and not (invuln > 0.0 and state != &"down" and int(invuln * 20.0) % 2 == 0)


## A white flash on being hit (the tint comes back after).
func flash(col := Color(4, 4, 4)) -> void:
	sprite.self_modulate = col
	var tw := create_tween()
	tw.tween_property(sprite, "self_modulate", _tint, 0.16)


## The red glow foes get while winding up a swing (the tell).
func tell(on: bool) -> void:
	sprite.self_modulate = Color(1.6, 0.55, 0.45) if on else _tint
