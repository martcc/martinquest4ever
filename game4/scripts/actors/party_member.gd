class_name PartyMember
extends Node2D
## One of the chapter 1 party (Joseph, Sanjeev, Ben). The one the player picked walks around;
## the other two stand there and talk when you walk up and press E (interact).
## Sprites are pixel stand-ins from tools/build_party_sprites.py, except where a character has
## finished art in ART below (Ben and Sanjeev so far).

const FRAME_W := 32
const FRAME_H := 48
const PIXEL_SCALE := 4.0

## Heights: Ben and Sanjeev are 6'0" (about 209 px on screen), Joseph is 5'10" (about 203 px).
## Placeholder strips are scaled so the drawn figure (44 px Joseph) hits that height.
const PLACEHOLDER_SCALE := {"joseph": 203.0 / 44.0}

## Finished animation strips. Each one is a row of frames, w x h px, facing right, feet 2 px above
## the bottom. scale puts them at Martin's on-screen height. Each animation is [frames, fps, loops].
## idle and walk are required; crouch (going down, played backwards to stand), crouch_idle and
## crouch_walk are used when the character has them. tex_left, if given, is a facing-left sheet
## used instead of flip_h, for lettering that must not read mirrored.
const ART := {
	"ben": {
		"tex": "res://assets/party/ben_anims.png", "w": 96, "h": 100, "scale": 2.75,  # 76 px figure -> 209 px
		# 0-5 walk, 6-9 front idle, 10-13 crouch down, 14-21 crouch-walk
		"idle": [[6, 7, 8, 9, 8, 7], 4.0, true],
		"walk": [[0, 1, 2, 3, 4, 5], 1000.0 / 170.0, true],
		"crouch": [[10, 11, 12, 13], 14.0, false],
		"crouch_idle": [[13], 1.0, true],
		"crouch_walk": [[14, 15, 16, 17, 18, 19, 20, 21], 1000.0 / 150.0, true],
	},
	"sanjeev": {
		"tex": "res://assets/party/sanjeev_anims.png", "w": 96, "h": 100, "scale": 2.75,  # 77 px to the hat brim -> 6'0"
		# Facing-left copy with the Duke D drawn the right way round (flip_h would mirror it).
		"tex_left": "res://assets/party/sanjeev_anims_left.png",
		# 0-7 walk, 8-11 front idle, 12-15 crouch down, 16-23 crouch-walk
		"idle": [[8, 9, 10, 11, 10, 9], 4.0, true],
		"walk": [[0, 1, 2, 3, 4, 5, 6, 7], 1000.0 / 150.0, true],
		"crouch": [[12, 13, 14, 15], 14.0, false],
		"crouch_idle": [[15], 1.0, true],
		"crouch_walk": [[16, 17, 18, 19, 20, 21, 22, 23], 1000.0 / 150.0, true],
	},
}
const CROUCH_SPEED := 0.45

@export var id := "joseph"
@export var speed := 220.0
var controllable := false
var min_x := 0.0
var max_x := 100000.0
## +1 facing right, -1 facing left.
var facing := 1

var sprite: AnimatedSprite2D
## True while the crouch animation plays backwards to stand up.
var _rising := false
var _frames_right: SpriteFrames
var _frames_left: SpriteFrames


func _ready() -> void:
	sprite = AnimatedSprite2D.new()
	_frames_right = make_frames(id)
	if ART.has(id) and ART[id].has("tex_left"):
		_frames_left = _art_frames(ART[id], "tex_left")
	sprite.sprite_frames = _frames_right
	sprite.scale = Vector2.ONE * pixel_scale(id)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# Feet on the node's position.
	if ART.has(id):
		sprite.offset = Vector2(0, -ART[id]["h"] / 2.0 + 2.0)
	else:
		sprite.offset = Vector2(0, -FRAME_H / 2.0)
	add_child(sprite)
	sprite.play(&"idle")
	face(facing)


static func pixel_scale(who: String) -> float:
	if ART.has(who):
		return ART[who]["scale"]
	return PLACEHOLDER_SCALE.get(who, PIXEL_SCALE)


## On-screen height of the sprite frame, for placing prompts above the head.
static func screen_height(who: String) -> float:
	return (ART[who]["h"] if ART.has(who) else FRAME_H) * pixel_scale(who)


## Idle (2 frames) and walk (4 frames) from the character's strip, or the finished art in ART.
static func make_frames(who: String) -> SpriteFrames:
	if ART.has(who):
		return _art_frames(ART[who])
	var tex: Texture2D = load("res://assets/party/%s.png" % who)
	var frames := SpriteFrames.new()
	frames.remove_animation(&"default")
	for anim in [[&"idle", [0, 1], 2.0], [&"walk", [2, 3, 4, 5], 8.0]]:
		frames.add_animation(anim[0])
		frames.set_animation_speed(anim[0], anim[2])
		frames.set_animation_loop(anim[0], true)
		for i in anim[1]:
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(i * FRAME_W, 0, FRAME_W, FRAME_H)
			frames.add_frame(anim[0], at)
	return frames


static func _art_frames(art: Dictionary, tex_key := "tex") -> SpriteFrames:
	var tex: Texture2D = load(art[tex_key])
	var frames := SpriteFrames.new()
	frames.remove_animation(&"default")
	for anim in [&"idle", &"walk", &"crouch", &"crouch_idle", &"crouch_walk"]:
		if not art.has(anim):
			continue
		frames.add_animation(anim)
		frames.set_animation_speed(anim, art[anim][1])
		frames.set_animation_loop(anim, art[anim][2] if art[anim].size() > 2 else true)
		for i in art[anim][0]:
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(i * art["w"], 0, art["w"], art["h"])
			frames.add_frame(anim, at)
	return frames


func face(dir: int) -> void:
	if dir == 0:
		return
	facing = dir
	if not sprite:
		return
	if _frames_left == null:
		sprite.flip_h = dir < 0
		return
	var want := _frames_left if dir < 0 else _frames_right
	if sprite.sprite_frames == want:
		return
	# Swap sheets without restarting the animation.
	var anim := sprite.animation
	var frame := sprite.frame
	var progress := sprite.frame_progress
	var playing := sprite.is_playing()
	var backwards := sprite.get_playing_speed() < 0.0
	sprite.sprite_frames = want
	if playing:
		if backwards:
			sprite.play_backwards(anim)
		else:
			sprite.play(anim)
	else:
		sprite.animation = anim
	sprite.set_frame_and_progress(frame, progress)


func face_towards(x: float) -> void:
	face(1 if x > position.x else -1)


func _physics_process(delta: float) -> void:
	if not controllable:
		if sprite.animation != &"idle":
			sprite.play(&"idle")
		return
	var dir := Input.get_axis(&"move_left", &"move_right")
	var moving := absf(dir) > 0.2
	var frames := sprite.sprite_frames
	var can_crouch := frames.has_animation(&"crouch")
	var crouch := can_crouch and Input.is_action_pressed(&"crouch")
	if moving:
		face(int(signf(dir)))
		var step := speed * (CROUCH_SPEED if crouch else 1.0)
		position.x = clampf(position.x + signf(dir) * step * delta, min_x, max_x)
	if crouch:
		if _rising:
			sprite.play(&"crouch")  # back down from wherever the stand-up got to
		_rising = false
		if moving:
			sprite.play(&"crouch_walk")
		elif sprite.animation == &"crouch_walk":
			sprite.play(&"crouch_idle")
		elif sprite.animation != &"crouch" and sprite.animation != &"crouch_idle":
			sprite.play(&"crouch")
		elif sprite.animation == &"crouch" and not sprite.is_playing():
			sprite.play(&"crouch_idle")
		return
	if can_crouch and sprite.animation in [&"crouch_idle", &"crouch_walk"]:
		# Stand back up: the crouch-down frames in reverse.
		sprite.play_backwards(&"crouch")
		_rising = true
		return
	if _rising and sprite.is_playing() and not moving:
		return
	_rising = false
	sprite.play(&"walk" if moving else &"idle")


## Wake-up pose: lying on his back on the ground, head away from where he faces.
func lie_down() -> void:
	sprite.stop()
	sprite.rotation = -PI / 2.0 * facing
	sprite.position = Vector2(0, -8 * pixel_scale(id))


## Sits up and stands, pivoting on the feet.
func get_up(time := 0.7) -> void:
	var tw := create_tween().set_parallel()
	tw.tween_property(sprite, "rotation", 0.0, time).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(sprite, "position", Vector2.ZERO, time)
	await tw.finished
	sprite.play(&"idle")
