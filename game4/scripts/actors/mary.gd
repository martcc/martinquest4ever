class_name Mary
extends Node2D
## Mary Love. She has three forms, and the director (tutorial.gd) picks which one she is in:
##
##   SHOULDER  a crow riding on Martin's shoulder. She sticks to the shoulder point of whatever
##             frame he is showing (walk, punch, crouch...), so she bobs and turns with him.
##             When he is knocked flat there is no shoulder, so she hops off and hovers nearby.
##   FLYING    a crow flying a little behind and above him.
##   HUMAN     the girl with the wing cloak, walking behind him like the old follower.
##
## Going between crow and human plays the smoke-and-feathers transform (and it in reverse).
## `corruption` (0 normal ... 8 nearly gone) drains the colour out of her human form, and from
## FACELESS_AT up her face is gone (smooth skin). `become_faceless()` is the stall ending.

signal arrived

enum Form { SHOULDER, FLYING, HUMAN }

@export var follow_gap := 100.0
@export var speed := 230.0
@export var fly_speed := 520.0
## Where the flying crow hangs around, relative to Martin's feet (x is behind him).
@export var fly_offset := Vector2(-70.0, -250.0)
## 2.5D: in human form she stands this far "behind" Martin (up the screen, drawn under him).
@export var depth := 14.0
## Size of the crow on his shoulder and in flight. She grows to her full size (the
## Sprite's scale) while flying to the spot where she transforms, and shrinks on the way back.
@export var crow_scale := 0.40
## Pushes the perched crow down onto the shoulder, in world pixels (one of Martin's art pixels
## is about 1.7).
@export var perch_drop := 3.5

var leader: Fighter
## Human form only: when false she stands still or walks to a spot given by walk_to().
var following := true
var corruption := 0
var skinwalker := false
var form := Form.HUMAN

## Shoulder point of every frame of Martin's animations, in texture pixels from the frame's
## centre. Made from the sprite sheets by tools; null means "no shoulder in this frame".
var _shoulders: Dictionary = {}
var _goto := 0.0
var _going := false
var _facing := 1
var _busy := false          # a scripted crow move (takeoff, landing, transform) is running
var _returning := false     # become_crow (back to his shoulder) is running and may be cut short
var _move_id := 0           # bumped to cancel a running return to the shoulder
var _shrink_tw: Tween
var _crow_target := Vector2.ZERO
var _catching := false       # human form: walking to catch up with Martin
var _leader_last_x := 0.0
var _idle_wait := 0.0

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var crow: AnimatedSprite2D = $Crow
@onready var legacy: AnimatedSprite2D = $Legacy

const CROW_FEET := Vector2(103.0, 133.0)   # crow's feet in its 220x180 frames
const CROW_FRAME := Vector2(220.0, 180.0)
const CROW_BODY := Vector2(106.0, 91.5)    # middle of the crow's body in its "fly" frame
## Middle of the crow in the first transform frame, from her feet (texture pixels).
const TRANSFORM_CROW := Vector2(-4.0, -179.0)
## Corruption level where her face is gone.
const FACELESS_AT := 6
const FACELESS_FRAMES := preload("res://assets/mary/mary_human_frames_faceless.tres")

var _normal_frames: SpriteFrames


func _ready() -> void:
	process_priority = 100  # after Martin has moved this frame
	var f := FileAccess.open("res://assets/martin/martin_shoulder.json", FileAccess.READ)
	if f:
		_shoulders = JSON.parse_string(f.get_as_text())
	crow.top_level = true
	position.y -= depth
	crow.scale = Vector2.ONE * crow_scale
	legacy.visible = false
	_normal_frames = sprite.sprite_frames
	set_corruption(0)
	_show_form()


func _process(delta: float) -> void:
	match form:
		Form.HUMAN:
			_process_human(delta)
		Form.SHOULDER:
			if not _busy:
				_process_shoulder(delta)
		Form.FLYING:
			if not _busy:
				_process_flying(delta)


# ------------------------------------------------------------------ human

func _process_human(delta: float) -> void:
	if _busy:
		return
	var dx := 0.0
	if _going or not following:
		_catching = false   # catching up only means something while she follows him
	if _going:
		dx = _goto - position.x
		if absf(dx) <= 4.0:
			_going = false
			position.x = _goto
			dx = 0.0
			arrived.emit()
	elif following and leader:
		# Stay on whichever side she is on. Only catch up when he gets too far away; if he walks
		# back through her, she just lets him pass and ends up behind him again.
		var side := signf(position.x - leader.position.x)
		if side == 0.0:
			side = -leader.facing
		var gap := absf(position.x - leader.position.x)
		var leader_moving := absf(leader.position.x - _leader_last_x) > 0.01
		# Start catching up once he is a bit too far, then keep walking with him until he
		# stops and she is back at her gap. (Stopping the moment she got close made her
		# flick between walk and idle every frame while he walked.)
		if gap > follow_gap * 1.15:
			_catching = true
		elif gap < follow_gap - 1.0 or (gap <= follow_gap + 1.0 and not leader_moving):
			_catching = false   # close enough, or he is walking back towards her: let him pass
		if _catching and gap > follow_gap:
			dx = (leader.position.x + side * follow_gap) - position.x
			if absf(dx) < 0.5:
				dx = 0.0
	if leader:
		_leader_last_x = leader.position.x
	var step := 0.0
	if absf(dx) > 0.0:
		var spd := speed   # constant pace, no easing in or out
		step = clampf(dx, -spd * delta, spd * delta)
		position.x += step
		_facing = 1 if step > 0.0 else -1
		_idle_wait = 0.0
		_play(&"walk")
	elif following and (_catching or (sprite.animation == &"human_walk" and _idle_wait < 0.12)):
		# Keep the walk going through a one-frame pause instead of flashing the idle.
		_idle_wait += delta
	else:
		if leader and not skinwalker:
			_facing = 1 if leader.position.x >= position.x else -1
		_play(&"idle")
	_flip_human()


## Walks to x and returns when she gets there. A crow flies there and turns human first.
func walk_to(x: float) -> void:
	# Called while she's still heading back to his shoulder (he punched or walked on mid-return):
	# drop that move right where she is instead of letting the two moves wait on each other.
	if _returning:
		_cancel_return()
	if form != Form.HUMAN:
		await become_human(x)
		return
	following = false
	if absf(x - position.x) <= 4.0:
		position.x = x
		return
	_goto = x
	_going = true
	await arrived


## Spot for talking: a little behind Martin and to his left (screen left), so they overlap a
## bit like a 2.5D scene. Falls back to his right if the level edge is in the way.
func talk_spot(distance := 58.0) -> float:
	var x := leader.position.x - distance
	if x < 60.0:
		x = leader.position.x + distance
	return x


# ------------------------------------------------------------------ crow

func _process_shoulder(_delta: float) -> void:
	var p: Variant = shoulder_point()
	if p == null:
		# He's down (or the frame has no shoulder): hover over him until there is one again.
		crow.play(&"fly")
		_fly_towards(leader.global_position + Vector2(-60.0 * leader.facing, -190.0), _delta)
		return
	var lflip := leader.sprite.flip_h
	if leader.sprite.animation == &"stun":
		crow.play(&"flap")
	elif crow.animation != &"perch":
		crow.play(&"perch")
	crow.global_position = p
	_set_crow_flip(lflip)


func _process_flying(delta: float) -> void:
	var target := leader.global_position + Vector2(fly_offset.x * leader.facing, fly_offset.y)
	crow.play(&"fly")
	_fly_towards(target, delta)


func _fly_towards(target: Vector2, delta: float) -> void:
	var d := target - crow.global_position
	var bob := sin(Time.get_ticks_msec() / 180.0) * 0.6
	if d.length() > 2.0:
		var step := d.limit_length(fly_speed * delta * clampf(d.length() / 120.0, 0.3, 1.0))
		crow.global_position += step + Vector2(0.0, bob)
		if absf(d.x) > 6.0:
			_set_crow_flip(d.x > 0.0)


## Martin's shoulder in world space for the frame he is showing right now, or null.
func shoulder_point() -> Variant:
	if leader == null or leader.dead:
		return null
	var s := leader.sprite
	var list: Array = _shoulders.get(String(s.animation), [])
	if s.frame >= list.size() or list[s.frame] == null:
		return null
	var a: Array = list[s.frame]
	var ax: float = a[0]
	if s.flip_h:
		ax = -ax
	return s.to_global(s.offset + Vector2(ax, a[1])) + Vector2(0.0, perch_drop)


## Crow art faces left, like Martin's.
func _set_crow_flip(flip: bool) -> void:
	crow.flip_h = flip
	var off := CROW_FRAME * 0.5 - CROW_FEET
	crow.offset = Vector2(-off.x if flip else off.x, off.y)


# ------------------------------------------------------------------ changing form

## Turn into a crow and go sit on his shoulder (or just fly, with `to_shoulder` false).
## She turns back in the air at half her height, then flies straight to him at a steady speed.
func become_crow(to_shoulder := true) -> void:
	if form != Form.HUMAN:
		form = Form.SHOULDER if to_shoulder else Form.FLYING
		return
	_move_id += 1
	var id := _move_id
	_returning = true
	_busy = true
	_going = false
	# The crow at the end of the reverse transform faces left; point it at Martin.
	var to_right := leader != null and leader.position.x > position.x
	sprite.flip_h = to_right
	_play_raw(&"untransform")
	await sprite.animation_finished
	if id != _move_id:
		return
	crow.global_position = _hover_point(global_position, to_right)
	crow.scale = sprite.scale   # same size as the crow in the transform's last frame
	_set_crow_flip(to_right)
	form = Form.SHOULDER if to_shoulder else Form.FLYING
	_show_form()
	crow.play(&"fly")
	if to_shoulder:
		await _fly_to_shoulder(id)
	if id != _move_id:
		return
	_returning = false
	_busy = false


## Stop a return to the shoulder part way: still human, she just stands there; already a crow,
## she keeps flying from where she is (walk_to then turns her human where she's needed).
func _cancel_return() -> void:
	_move_id += 1
	_returning = false
	_busy = false
	if _shrink_tw:
		_shrink_tw.kill()
	if form == Form.HUMAN:
		_show_form()
		_play(&"idle", true)
	else:
		form = Form.FLYING
		crow.speed_scale = 1.0
		crow.play(&"fly")


## Leave his shoulder, fly to the air above x at half her height and turn human there.
## The flight takes at most twice as long as the transform and never slows down.
func become_human(x := INF) -> void:
	if form == Form.HUMAN:
		return
	_busy = true
	if x == INF:
		x = talk_spot()
	var spot := Vector2(x, position.y)
	var to_right := spot.x > crow.global_position.x
	var hover := _hover_point(spot, to_right)
	var dur := _flight_duration(crow.global_position.distance_to(hover))
	_set_crow_flip(to_right)
	if form == Form.SHOULDER:
		_play_crow_within(&"takeoff", dur * 0.5)
	else:
		crow.play(&"fly")
	var tw := create_tween().set_parallel()
	tw.tween_property(crow, "global_position", hover, dur).set_trans(Tween.TRANS_LINEAR)
	tw.tween_property(crow, "scale", sprite.scale, dur).set_trans(Tween.TRANS_LINEAR)
	await tw.finished
	crow.speed_scale = 1.0
	position.x = spot.x
	_facing = 1 if leader and leader.position.x >= position.x else -1
	form = Form.HUMAN
	following = false
	sprite.flip_h = to_right   # so the crow in the first frame faces the way it flew
	_play_raw(&"transform")
	_show_form()
	await sprite.animation_finished
	_busy = false
	_play(&"idle", true)


## Where the crow's feet go so that its body lines up with the crow in the first frame of the
## transform: half her height above the spot she will stand on.
func _hover_point(feet: Vector2, to_right: bool) -> Vector2:
	var k := sprite.scale.x
	var body := (TRANSFORM_CROW - (CROW_BODY - CROW_FEET)) * k
	if to_right:
		body.x = -body.x
	return feet + body


## Length of an animation in seconds.
func _anim_time(frames: SpriteFrames, anim: StringName) -> float:
	var ticks := 0.0
	for i in frames.get_frame_count(anim):
		ticks += frames.get_frame_duration(anim, i)
	return ticks / frames.get_animation_speed(anim)


## Flight time at fly_speed, but never more than twice the transform.
func _flight_duration(dist: float) -> float:
	var limit := 2.0 * _anim_time(sprite.sprite_frames, &"transform")
	return clampf(dist / fly_speed, 0.25, limit)


## Play a crow animation sped up so it fits in `time`, then keep flapping.
func _play_crow_within(anim: StringName, time: float) -> void:
	var length := _anim_time(crow.sprite_frames, anim)
	crow.speed_scale = maxf(1.0, length / maxf(time, 0.05))
	crow.play(anim)
	await crow.animation_finished
	if crow.animation == anim:
		crow.speed_scale = 1.0
		crow.play(&"fly")


## Straight to his shoulder at a steady speed (it follows him if he moves), landing at the end.
func _fly_to_shoulder(id := -1) -> void:
	var p: Variant = shoulder_point()
	var tries := 0
	while p == null and tries < 120:
		await get_tree().process_frame
		if id != -1 and id != _move_id:
			return
		p = shoulder_point()
		tries += 1
	if p == null:
		form = Form.FLYING
		return
	var dur := _flight_duration(crow.global_position.distance_to(p))
	var spd := maxf(fly_speed, crow.global_position.distance_to(p) / dur)
	var land_time := minf(0.25, dur * 0.4)
	crow.play(&"fly")
	_shrink_tw = create_tween()
	_shrink_tw.tween_property(crow, "scale", Vector2.ONE * crow_scale, dur).set_trans(Tween.TRANS_LINEAR)
	while true:
		var dt := get_process_delta_time()
		p = shoulder_point()
		if p == null:
			p = crow.global_position
		var d: Vector2 = (p as Vector2) - crow.global_position
		if absf(d.x) > 2.0:
			_set_crow_flip(d.x > 0.0)
		if d.length() <= spd * dt:
			crow.global_position = p
			break
		crow.global_position += d.normalized() * spd * dt
		if d.length() / spd < land_time and crow.animation != &"land":
			_play_crow_within(&"land", land_time)
		await get_tree().process_frame
		if id != -1 and id != _move_id:
			return
	crow.speed_scale = 1.0
	crow.play(&"perch")


func _show_form() -> void:
	var human := form == Form.HUMAN and not skinwalker
	sprite.visible = human
	legacy.visible = skinwalker
	crow.visible = form != Form.HUMAN and not skinwalker


## Put her straight into a form with no animation (scene setup).
func set_form_now(f: Form) -> void:
	form = f
	_busy = false
	_show_form()
	if f == Form.SHOULDER and leader:
		var p: Variant = shoulder_point()
		crow.global_position = p if p != null else leader.global_position + fly_offset
		crow.play(&"perch")
	elif f == Form.FLYING and leader:
		crow.global_position = leader.global_position + fly_offset
		crow.play(&"fly")


# ------------------------------------------------------------------ looks

func set_corruption(c: int) -> void:
	corruption = clampi(c, 0, 8)
	var mat := sprite.material as ShaderMaterial
	if mat:
		# Only grey: no glitching.
		mat.set_shader_parameter(&"amount", corruption / 8.0 * 0.85)
		mat.set_shader_parameter(&"jitter", 0.0)
	_set_frames(FACELESS_FRAMES if corruption >= FACELESS_AT else _normal_frames)


## Swap her sprite sheet without restarting what she is doing.
func _set_frames(frames: SpriteFrames) -> void:
	if frames == null or sprite.sprite_frames == frames:
		return
	var anim := sprite.animation
	var frame := sprite.frame
	var progress := sprite.frame_progress
	var playing := sprite.is_playing()
	sprite.sprite_frames = frames
	sprite.animation = anim
	sprite.set_frame_and_progress(frame, progress)
	if playing:
		sprite.play(anim)


## The stall ending: she is grey and faceless, standing still. Nothing jumps out.
func become_faceless() -> void:
	if form != Form.HUMAN:
		position.x = crow.global_position.x
		form = Form.HUMAN
	set_corruption(8)
	_show_form()
	_play(&"idle", true)


func _play(kind: StringName, force := false) -> void:
	if _busy:
		return
	if skinwalker:
		var anim := StringName("skinwalker_%s" % kind)
		if force or legacy.animation != anim:
			legacy.play(anim)
			var tex := legacy.sprite_frames.get_frame_texture(anim, 0)
			legacy.offset.y = -tex.get_height() * 0.5 + 6.0
		return
	_play_raw(StringName("human_%s" % kind), force)


func _play_raw(anim: StringName, force := false) -> void:
	if force or sprite.animation != anim or not sprite.is_playing():
		sprite.play(anim)


func _flip_human() -> void:
	# Her art faces left.
	sprite.flip_h = _facing > 0
	legacy.flip_h = _facing < 0
