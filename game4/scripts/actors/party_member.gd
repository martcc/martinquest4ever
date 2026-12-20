class_name PartyMember
extends Node2D
## One of the chapter 1 party (Joseph, Sanjeev, Ben). The one the player picked walks around;
## the other two stand there and talk when you walk up and press E (interact).
## Sprites are pixel stand-ins from tools/build_party_sprites.py, except where a character has
## finished art in ART below (Ben's walk so far).

const FRAME_W := 32
const FRAME_H := 48
const PIXEL_SCALE := 4.0

## Heights: Ben and Sanjeev are 6'0" (about 209 px on screen), Joseph is 5'10" (about 203 px).
## Placeholder strips are scaled so the drawn figure (47 px Sanjeev, 44 px Joseph) hits that height.
const PLACEHOLDER_SCALE := {"sanjeev": 209.0 / 47.0, "joseph": 203.0 / 44.0}

## Finished animation strips. Each one is a row of frames, w x h px, facing right, feet 2 px above
## the bottom. scale puts them at Martin's on-screen height. idle/walk are frame lists and fps.
const ART := {
	"ben": {
		"tex": "res://assets/party/ben_walk.png", "w": 96, "h": 100, "scale": 2.75,  # 76 px figure -> 209 px
		"idle": [[0], 1.0], "walk": [[0, 1, 2, 3, 4, 5], 1000.0 / 170.0],
	},
}

@export var id := "joseph"
@export var speed := 220.0
var controllable := false
var min_x := 0.0
var max_x := 100000.0
## +1 facing right, -1 facing left.
var facing := 1

var sprite: AnimatedSprite2D


func _ready() -> void:
	sprite = AnimatedSprite2D.new()
	sprite.sprite_frames = make_frames(id)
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


static func _art_frames(art: Dictionary) -> SpriteFrames:
	var tex: Texture2D = load(art["tex"])
	var frames := SpriteFrames.new()
	frames.remove_animation(&"default")
	for anim in [&"idle", &"walk"]:
		frames.add_animation(anim)
		frames.set_animation_speed(anim, art[anim][1])
		frames.set_animation_loop(anim, true)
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
	if sprite:
		sprite.flip_h = dir < 0


func face_towards(x: float) -> void:
	face(1 if x > position.x else -1)


func _physics_process(delta: float) -> void:
	if not controllable:
		if sprite.animation == &"walk":
			sprite.play(&"idle")
		return
	var dir := Input.get_axis(&"move_left", &"move_right")
	if absf(dir) > 0.2:
		face(int(signf(dir)))
		position.x = clampf(position.x + signf(dir) * speed * delta, min_x, max_x)
		sprite.play(&"walk")
	else:
		sprite.play(&"idle")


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
