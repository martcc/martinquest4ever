class_name PartyMember
extends Node2D
## One of the chapter 1 party (Joseph, Sanjeev, Ben). The one the player picked walks around;
## the other two stand there and talk when you walk up and press E (interact, same button as OK).
## Sprites are pixel stand-ins from tools/build_party_sprites.py, except where a character has
## finished art in ART below.

const FRAME_W := 32
const FRAME_H := 48
const PIXEL_SCALE := 4.0

## Heights: Ben and Sanjeev are 6'0" (about 209 px on screen), Joseph is 5'10" (about 203 px).
const PLACEHOLDER_SCALE := {}

## Finished animation strips. Each one is a row of frames, w x h px, facing right, feet 2 px above
## the bottom. scale puts them at Martin's on-screen height. Each animation is [frames, fps, loops].
## idle and walk are required; crouch (going down, played backwards to stand), crouch_idle and
## crouch_walk are used when the character has them. An animation can come from its own strip:
## a fourth entry {"tex", "w", "h"} (feet still 2 px above that strip's bottom).
const ART := {
	"ben": {
		"tex": "res://assets/party/ben_anims.png", "w": 96, "h": 100, "scale": 2.75,  # 76 px figure -> 209 px
		# 0-5 walk, 6-9 front idle, 10-13 crouch down, 14-21 crouch-walk
		"idle": [[6, 7, 8, 9, 8, 7], 4.0, true],
		"walk": [[0, 1, 2, 3, 4, 5], 1000.0 / 170.0, true],
		"crouch": [[10, 11, 12, 13], 14.0, false],
		"crouch_idle": [[13], 1.0, true],
		"crouch_walk": [[14, 15, 16, 17, 18, 19, 20, 21], 1000.0 / 150.0, true],
		# draw, aim, release on frame 4, back to rest (the battle fires the arrow on frame 4)
		"bow": [[0, 1, 2, 3, 4, 5], 1000.0 / 110.0, false, {"tex": "res://assets/party/ben_bow.png", "w": 96, "h": 112}],
		"strips": {
			# Knocked out: takes a knee, leaning on his bow, then looks up.
			"down": ["res://assets/party/ben_down.png", 128, [0, 1, 2, 3], 1000.0 / 170.0],
			"wake": ["res://assets/party/ben_wake.png", 144, [0, 1, 2, 3], 1000.0 / 420.0],
			"rifle": ["res://assets/party/ben_rifle.png", 112, [0, 1, 0, 2, 3, 2], 5.0, true],
			"puke_in": ["res://assets/party/ben_puke.png", 112, [0, 1, 1, 2, 2, 2, 3, 4], 5.0],
			"puke": ["res://assets/party/ben_puke.png", 112, [5, 6, 6, 6], 4.0, true],
			# Melee: stabs with an arrow held like a dagger.
			"attack": ["res://assets/party/ben_attack.png", 176, [0, 1, 2, 3], 1000.0 / 110.0],
			# SHADOW BACKSHOT: 0-6 melts into his shadow and sinks (backwards to rise), 7-8 the pool
			# sliding along; then the hip thrust: 0/1 thrusts, 2 big wind-up, 3 big thrust, 4 rest.
			"shadow": ["res://assets/party/ben_shadow.png", 176, [0, 1, 2, 3, 4, 5, 6, 7, 8], 11.0],
			"backshot": ["res://assets/party/ben_backshot.png", 176, [0, 1, 2, 3, 4], 9.0],
			# Hit in a fight: head snaps back, staggers, catches himself (tools/build_party_poses.py).
			"hurt": ["res://assets/party/ben_hurt.png", 128, [1, 2, 2, 3], 1000.0 / 110.0],
			# GUARD: braces (held until his next turn). Won the fight: cheers, then stands proud.
			"guard": ["res://assets/party/ben_guard.png", 128, [0, 1], 12.0],
			"cheer": ["res://assets/party/ben_guard.png", 128, [2, 2, 2, 2, 3], 6.0],
		},
	},
	"sanjeev": {
		"tex": "res://assets/party/sanjeev_anims.png", "w": 96, "h": 100, "scale": 2.75,  # 77 px to the hat brim -> 6'0"
		# 0-7 walk, 8-11 front idle, 12-15 crouch down, 16-23 crouch-walk
		"idle": [[8, 9, 10, 11, 10, 9], 4.0, true],
		"walk": [[0, 1, 2, 3, 4, 5, 6, 7], 1000.0 / 150.0, true],
		"crouch": [[12, 13, 14, 15], 14.0, false],
		"crouch_idle": [[15], 1.0, true],
		"crouch_walk": [[16, 17, 18, 19, 20, 21, 22, 23], 1000.0 / 150.0, true],
		"down_flat": true,  # his "down" strip ends flat on his back (same as the wake strip's frame 0)
		"strips": {
			# Knocked out: goes stiff and falls flat on his back, no stagger.
			"down": ["res://assets/party/sanjeev_down.png", 176, [0, 1, 2, 3, 4], 1000.0 / 90.0],
			"wake": ["res://assets/party/sanjeev_wake.png", 144, [0, 1, 2, 3], 1000.0 / 420.0],
			# Digging through rubble (the gym's way to the SAC).
			"rifle": ["res://assets/party/sanjeev_rifle.png", 112, [0, 1, 0, 2, 3, 2], 5.0, true],
			# Melee: staff poke. Magic: points the wand and casts.
			"attack": ["res://assets/party/sanjeev_attack.png", 176, [0, 1, 2, 3], 1000.0 / 110.0],
			"cast": ["res://assets/party/sanjeev_cast.png", 96, [0, 1, 2, 3, 3], 1000.0 / 160.0],
			# ANALYZE: turns a blue orb over in his hands (story code floats the item in it):
			# tools/build_sanjeev_analyze.py
			"analyze": ["res://assets/party/sanjeev_analyze.png", 112, [0, 1, 2, 3, 2, 1], 1000.0 / 420.0, true],
			# FIREBOLT: 0 ready, 1-4 charging at the hip, 5 throw, 6 follow-through (battle.gd times them)
			"firebolt": ["res://assets/party/sanjeev_firebolt.png", 176, [0, 1, 2, 3, 4, 5, 6], 1000.0 / 110.0],
			# CRACKLE: 0 ready, 1 arm out, 2-4 lightning pouring from the hand, 5 follow-through
			"crackle": ["res://assets/party/sanjeev_crackle.png", 176, [0, 1, 2, 3, 4, 5], 1000.0 / 110.0],
			# Hit in a fight: head snaps back, staggers, catches himself (tools/build_party_poses.py).
			"hurt": ["res://assets/party/sanjeev_hurt.png", 128, [1, 2, 2, 3], 1000.0 / 110.0],
			# GUARD: braces (held until his next turn). Won the fight: cheers, then stands proud.
			"guard": ["res://assets/party/sanjeev_guard.png", 128, [0, 1], 12.0],
			"cheer": ["res://assets/party/sanjeev_guard.png", 128, [2, 2, 2, 2, 3], 6.0],
		},
	},
	"joseph": {
		"tex": "res://assets/party/joseph_anims.png", "w": 96, "h": 120, "scale": 2.75,  # 74 px kippah to soles -> 5'10"
		# 0-3 walk, 4-7 front idle, 8-11 crouch down (11 = first crouch-walk frame), 12-15 crouch-walk,
		# 16-19 raising the glizzy staff. The hot-dog staff is one rigid 72 px piece, held at the crouched height (bottom at his shoes) in walk, crouch and crouch-walk; his hand moves down it.
		"idle": [[4, 5, 6, 7, 6, 5], 1000.0 / 300.0, true],
		"walk": [[0, 1, 2, 3], 1000.0 / 160.0, true],
		"crouch": [[8, 9, 10, 11], 1000.0 / 220.0, false],
		"crouch_idle": [[11], 1.0, true],
		"crouch_walk": [[12, 13, 14, 15], 1000.0 / 200.0, true],
		"staff_raise": [[16, 17, 18, 19], 1000.0 / 250.0, false],
		"strips": {
			# Knocked out: sits down on the floor and reads the Torah.
			"down": ["res://assets/party/joseph_down.png", 144, [0, 1, 2, 3], 1000.0 / 220.0],
			"wake": ["res://assets/party/joseph_wake.png", 144, [0, 1, 2, 3], 1000.0 / 420.0],
			# Digging through rubble (the gym's way to the SAC).
			"rifle": ["res://assets/party/joseph_rifle.png", 112, [0, 1, 0, 2, 3, 2], 5.0, true],
			# Melee: a punch, hot dog staff still in his other hand.
			"attack": ["res://assets/party/joseph_attack.png", 176, [0, 1, 2, 3], 1000.0 / 110.0],
			# GLIZZY BASH: ready, staff overhead, swing, slammed on the floor. RIZZ: leans and smirks,
			# finger gun and wink, hand through the hair, blows a kiss. All three from Diffus renders:
			# tools/build_party_poses.py
			"bash": ["res://assets/party/joseph_bash.png", 128, [0, 1, 1, 2, 3, 3, 3], 1000.0 / 120.0],
			"rizz": ["res://assets/party/joseph_rizz.png", 128, [0, 1, 1, 2, 2, 3, 3], 1000.0 / 330.0],
			# PRAY: down on one knee, hands round the staff, head bowed (holds the last frame).
			"pray": ["res://assets/party/joseph_pray.png", 128, [0, 1, 2, 3], 1000.0 / 260.0],
			# Hit in a fight: head snaps back, staggers, catches himself (tools/build_party_poses.py).
			"hurt": ["res://assets/party/joseph_hurt.png", 128, [1, 2, 2, 3], 1000.0 / 110.0],
			# GUARD: braces (held until his next turn). Won the fight: cheers, then stands proud.
			"guard": ["res://assets/party/joseph_guard.png", 128, [0, 1], 12.0],
			"cheer": ["res://assets/party/joseph_guard.png", 128, [2, 2, 2, 2, 3], 6.0],
		},
	},
	"martin": {
		# Martín (5'4"): his sheets are Diffus renders from his reference, built by tools/build_martin.py.
		"tex": "res://assets/party/martin_anims.png", "w": 96, "h": 100, "scale": 2.83,  # 66 px hair to soles x 2.83 = 187 px -> 5'4"
		# (the party is ~2.93 screen px an inch: Sanjeev 77 px to the brim x 2.75 at 6'0", Joseph 74 at 5'10")
		# 0-7 walk, 8-11 front idle, 12-15 crouch down (15 = full squat, unused), 16-23 crouch-walk
		"idle": [[8, 9, 10, 11, 10, 9], 4.0, true],
		"walk": [[0, 1, 2, 3, 4, 5, 6, 7], 1000.0 / 150.0, true],
		# Down into his sneak: hunched, both hands out in front like the others (crouch-walk frame 16).
		"crouch": [[12, 13, 16], 12.0, false],
		"crouch_idle": [[16], 1.0, true],
		"crouch_walk": [[16, 17, 18, 19, 20, 21, 22, 23], 1000.0 / 170.0, true],
		"strips": {
			# Knocked out: knees buckle, down on his hands, face down. Wake: pushes up, one knee, stands.
			"down": ["res://assets/party/martin_down.png", 176, [0, 1, 2, 3], 1000.0 / 170.0],
			"wake": ["res://assets/party/martin_wake.png", 176, [0, 1, 2, 3], 1000.0 / 420.0],
			# Melee: SABER SLASH. 0 hand on the hilt, 1 draws, 2 steps in with it overhead, 3 winds back,
			# 4 the slash, 5 follow-through (held).
			"attack": ["res://assets/party/martin_attack.png", 176, [0, 1, 2, 3, 4, 5, 5, 5], 1000.0 / 110.0],
			# Bare-fist PUNCH (the Titan fight): guard, wind-up, the punch (held), back to his guard.
			"punch": ["res://assets/party/martin_punch.png", 128, [0, 1, 2, 2, 2, 3], 1000.0 / 110.0],
			# FIREBALL: 0 ready, 1 palms cupped at the hip, 2 thrust (the ball leaves), 3 holding the push
			"fireball": ["res://assets/party/martin_cast.png", 176, [0, 1, 2, 3], 1000.0 / 120.0],
			"cast": ["res://assets/party/martin_cast.png", 176, [0, 1, 2, 3, 3], 1000.0 / 140.0],
			# Hit in a fight: head snaps back, hunches over, catches himself.
			"hurt": ["res://assets/party/martin_hurt.png", 128, [1, 2, 2, 3], 1000.0 / 110.0],
			# GUARD: saber up across his face (held until his next turn). Won: saber up high, then on his shoulder.
			"guard": ["res://assets/party/martin_guard.png", 128, [0, 1], 12.0],
			"cheer": ["res://assets/party/martin_guard.png", 128, [2, 2, 2, 2, 3], 6.0],
			# Coming to in the crater (end of Chapter 1, tools/build_martin_dazed.py): 0 hand on his head
			# facing us, 1 looking right, 2 looking left, 3 side on staring (the scene steps the frames)
			"dazed": ["res://assets/party/martin_dazed.png", 96, [0, 1, 2, 3], 1.0],
			# the crater (tools/build_martin_crater.py): on his back, sitting up, one knee, standing turned to them
			"crater": ["res://assets/party/martin_crater.png", 160, [0, 1, 2, 3], 1.0],
		},
	},
}
const CROUCH_SPEED := 0.45
## In fights the party stands side-on, facing the enemies, instead of the front-facing idle:
## one held frame from a side-on animation, [animation, frame].
const SIDE_IDLE := {"ben": ["walk", 0], "joseph": ["walk", 3], "sanjeev": ["cast", 0], "martin": ["cast", 0]}

@export var id := "joseph"
@export var speed := 220.0
var controllable := false
## True while a cutscene drives this character's animations (so idle isn't forced on it).
var scripted := false
var min_x := 0.0
var max_x := 100000.0
## +1 facing right, -1 facing left.
var facing := 1

var sprite: AnimatedSprite2D
## True while the crouch animation plays backwards to stand up.
var _rising := false
## Low places (the tunnel): stays crouched the whole time, whatever the crouch key says.
var force_crouch := false
## True once use_side_idle() has swapped the idle for a side-on pose (it then mirrors with facing).
var side_idle := false
## Sanjeev's lit torch from the nurse's office (set_torch): its flame, and the ring of light in dark rooms.
var _flame: Sprite2D
var _torch_light: PointLight2D
var _torch_anchors: Dictionary = {}
var _flame_t := 0.0
## PASSIVE LIGHT (set_light_aura): no torch, his own frames, and the torch's ring of light round his body.
var _aura := false


func _ready() -> void:
	sprite = AnimatedSprite2D.new()
	sprite.sprite_frames = make_frames(id)
	sprite.scale = Vector2.ONE * pixel_scale(id)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# Feet on the node's position.
	if ART.has(id):
		sprite.animation_changed.connect(_fit_offset)
	else:
		sprite.offset = Vector2(0, -FRAME_H / 2.0)
	add_child(sprite)
	sprite.play(&"idle")
	if ART.has(id):
		_fit_offset()
	face(facing)


## Keeps the feet on the node's position for animations whose strip is a different height.
func _fit_offset() -> void:
	var entry: Variant = ART[id].get(String(sprite.animation))
	var h: float = ART[id]["h"]
	if entry is Array and entry.size() > 3:
		h = entry[3]["h"]
	sprite.offset = Vector2(0, -h / 2.0 + 2.0)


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
	for key: String in art:
		if not art[key] is Array:
			continue
		var anim := StringName(key)
		var entry: Array = art[key]
		var src := tex
		var w: int = art["w"]
		var h: int = art["h"]
		if entry.size() > 3:
			src = load(entry[3]["tex"])
			w = entry[3]["w"]
			h = entry[3]["h"]
		frames.add_animation(anim)
		frames.set_animation_speed(anim, entry[1])
		frames.set_animation_loop(anim, entry[2] if entry.size() > 2 else true)
		for i in entry[0]:
			var at := AtlasTexture.new()
			at.atlas = src
			at.region = Rect2(i * w, 0, w, h)
			frames.add_frame(anim, at)
	# Extra one-shot animations in their own strips: name -> [texture, frame width, frames, fps].
	# Same height and feet line as the main strip; frames are centred like the main ones.
	var strips: Dictionary = art.get("strips", {})
	for anim in strips:
		var st: Array = strips[anim]
		var stex: Texture2D = load(st[0])
		frames.add_animation(anim)
		frames.set_animation_speed(anim, st[3])
		frames.set_animation_loop(anim, st.size() > 4 and st[4])  # 5th entry true = loops
		for i in st[2]:
			var at := AtlasTexture.new()
			at.atlas = stex
			at.region = Rect2(i * st[1], 0, st[1], art["h"])
			frames.add_frame(anim, at)
	return frames


## Sanjeev carries the lit torch (tools/build_sanjeev_torch.py): his walk, idle and crouch frames come
## from sanjeev_torch_anims.png, a flame flickers on the torch head, and in dark rooms (light true) a
## ring of firelight goes with him, lighting up what's around him.
## The flame is baked into the frames (tools/bake_torch_flame.py), so it can never lag behind the torch.
const TORCH_SHEET := {"sanjeev": "res://assets/party/sanjeev_torch_lit_anims.png"}
const TORCH_ANIMS := [&"idle", &"walk", &"crouch", &"crouch_idle", &"crouch_walk"]

func set_torch(on: bool, light: bool) -> void:
	if not TORCH_SHEET.has(id) or not ART.has(id):
		return
	_aura = false
	var art: Dictionary = ART[id]
	var tex: Texture2D = load(TORCH_SHEET[id] if on else art["tex"])
	for anim: StringName in TORCH_ANIMS:
		if not art.has(String(anim)) or side_idle:
			continue
		var frames := sprite.sprite_frames
		var list: Array = art[String(anim)][0]
		for k in list.size():
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(int(list[k]) * int(art["w"]), 0, art["w"], art["h"])
			frames.set_frame(anim, k, at)
	if not on:
		if _flame:
			_flame.queue_free()
			_flame = null
			_torch_light = null
		return
	if _flame == null:
		_make_flame()
	_torch_light.enabled = light
	_place_flame()


## The flame sprite (an anchor: the fire is baked into the frames) and the PointLight2D that goes with it.
func _make_flame() -> void:
	_torch_anchors = JSON.parse_string(FileAccess.get_file_as_string("res://assets/party/%s_torch_anchors.json" % id))
	_flame = Sprite2D.new()
	_flame.texture = load("res://assets/party/torch_flame.png")
	_flame.hframes = 6
	_flame.offset = Vector2(0, -9)            # base of the flame on the anchor
	_flame.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.add_child(_flame)
	_torch_light = PointLight2D.new()
	var g := GradientTexture2D.new()
	g.width = 256
	g.height = 256
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(1.0, 0.5)
	var grad := Gradient.new()
	grad.set_color(0, Color(1, 1, 1, 1))
	grad.set_color(1, Color(1, 1, 1, 0))
	grad.add_point(0.45, Color(1, 1, 1, 0.55))
	g.gradient = grad
	_torch_light.texture = g
	_torch_light.texture_scale = 1.35          # with Sanjeev's 2.75 scale: about 950 px across
	_torch_light.color = Color(1.0, 0.72, 0.42)
	_torch_light.blend_mode = Light2D.BLEND_MODE_ADD
	sprite.add_child(_torch_light)
	if not sprite.frame_changed.is_connected(_place_flame):   # set_torch(false) then (true) again
		sprite.frame_changed.connect(_place_flame)
		sprite.animation_changed.connect(_place_flame)
	# the flame's own flicker, on its own clock (a follower's _process doesn't call ours)
	var tw := _flame.create_tween().set_loops()
	tw.tween_method(_flicker, 0.0, 1.0, 0.6)


## PASSIVE LIGHT (bought from Dr. Godwin): Sanjeev's normal walk, idle and crouch (no torch), and in dark
## rooms (light true) the torch's ring of light goes with him, centred on him. level.gd's darkness opens
## round the (invisible) flame anchor just as it does for the torch.
func set_light_aura(light: bool) -> void:
	if not ART.has(id):
		return
	if not _aura or _flame == null:
		set_torch(false, false)   # back to his own frames, the torch gone
		_make_flame()
		_aura = true
	_torch_light.enabled = light
	_place_flame()


func _flicker(t: float) -> void:
	if _flame == null:
		return
	_flame.frame = int(t * 6.0) % 6
	_flame_t += 0.016
	_torch_light.energy = 0.3 + 0.04 * sin(_flame_t * 13.0) + 0.03 * sin(_flame_t * 31.0)   # a faint warm tint, not a glare (Martin)


## Puts the flame (and the light) on the torch head of the frame showing now.
func _place_flame() -> void:
	if _flame == null:
		return
	if _aura:
		# the glow sits on his chest whatever he's doing (crouching too)
		_flame.visible = true
		_flame.self_modulate.a = 0.0
		_flame.position = Vector2(0, -float(ART[id]["h"]) * 0.12) + sprite.offset
		_torch_light.position = _flame.position
		return
	var entry: Variant = ART[id].get(String(sprite.animation))
	var shown: bool = sprite.animation in TORCH_ANIMS and entry is Array and entry.size() <= 3
	_flame.visible = shown   # level.gd lights the dark round a visible flame (the torch's ring)
	_flame.self_modulate.a = 0.0   # but the fire itself is drawn in the frames now (no lag)
	if not shown:
		return
	var list: Array = entry[0]
	var a: Array = _torch_anchors.get(str(int(list[clampi(sprite.frame, 0, list.size() - 1)])), [48, 40])
	var x: float = float(a[0]) - float(ART[id]["w"]) / 2.0
	if sprite.flip_h:
		x = -x
	_flame.position = Vector2(x, float(a[1]) - float(ART[id]["h"]) / 2.0) + sprite.offset
	_torch_light.position = _flame.position + Vector2(0, -6)


func face(dir: int) -> void:
	if dir == 0:
		return
	facing = dir
	_update_flip()


## Only side-on animations follow the facing. The idle is one front-facing animation that is
## never mirrored, so lettering on the costume (Sanjeev's Duke D) always reads the right way.
func _update_flip() -> void:
	if sprite:
		sprite.flip_h = facing < 0 and (side_idle or sprite.animation != &"idle")


## Battle stance: replaces the front-facing idle with a side-on frame (see SIDE_IDLE).
func use_side_idle() -> void:
	var pick: Array = SIDE_IDLE.get(id, [])
	var frames := sprite.sprite_frames
	if pick.is_empty() or not frames.has_animation(StringName(pick[0])):
		return
	var tex := frames.get_frame_texture(StringName(pick[0]), pick[1])
	frames.clear(&"idle")
	frames.add_frame(&"idle", tex)
	side_idle = true
	if sprite.animation == &"idle":
		sprite.play(&"idle")
	_update_flip()


func face_towards(x: float) -> void:
	face(1 if x > position.x else -1)


func _process(_delta: float) -> void:
	_update_flip()
	_settle_if_still(_delta)


var _still_x := 0.0
var _still_time := 0.0


## A story scene that takes the party over (scripted / held) mid-step used to leave them walking
## on the spot. Anyone in a walk animation who hasn't moved for a moment drops to their idle.
## Scripted walks (tweens) move every frame, so they're left alone. So is a walk frame held on
## purpose (paused): Ben's and Joseph's side-on stance is one of their walk frames.
func _settle_if_still(delta: float) -> void:
	if not sprite or not (sprite.animation in [&"walk", &"crouch_walk"]) or not sprite.is_playing():
		_still_time = 0.0
		_still_x = position.x
		return
	if absf(position.x - _still_x) > 0.01:
		_still_time = 0.0
	else:
		_still_time += delta
	_still_x = position.x
	if _still_time >= 0.12:
		_still_time = 0.0
		var crouched := sprite.animation == &"crouch_walk" and sprite.sprite_frames.has_animation(&"crouch_idle")
		sprite.play(&"crouch_idle" if crouched else &"idle")


func _physics_process(delta: float) -> void:
	if not controllable:
		if force_crouch and not scripted and sprite.sprite_frames.has_animation(&"crouch_idle"):
			# too low to stand (the tunnel): stays down through talk, rumbles and fades too
			if sprite.animation != &"crouch_idle":
				sprite.play(&"crouch_idle")
		elif not scripted and not sprite.animation in [&"idle", &"down", &"wake", &"rifle", &"puke_in", &"puke"]:
			sprite.play(&"idle")
		return
	var dir := Input.get_axis(&"move_left", &"move_right")
	var moving := absf(dir) > 0.2
	var frames := sprite.sprite_frames
	var can_crouch := frames.has_animation(&"crouch")
	var crouch := can_crouch and (force_crouch or Input.is_action_pressed(&"crouch"))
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
	if sprite.sprite_frames.has_animation(&"wake"):
		# The character's own wake-up strip, held on its first frame (lying on his back).
		sprite.rotation = 0.0
		sprite.position = Vector2.ZERO
		sprite.play(&"wake")
		sprite.stop()
		sprite.frame = 0
		return
	sprite.stop()
	sprite.rotation = -PI / 2.0 * facing
	sprite.position = Vector2(0, -8 * pixel_scale(id))


## Knocked out in a fight: the character's own "down" animation (Ben takes a knee, Sanjeev falls
## flat, Joseph sits and reads), held on its last frame. Falls back to lying on his back.
func knock_down() -> void:
	sprite.rotation = 0.0
	sprite.position = Vector2.ZERO
	if sprite.sprite_frames.has_animation(&"down"):
		sprite.play(&"down")
	else:
		lie_down()


## Down on one knee (the "wake" strip's third frame: getting up off the floor), held there. Joseph,
## punched to his knees by Dera. Falls back to knock_down without that strip.
func kneel() -> void:
	sprite.rotation = 0.0
	sprite.position = Vector2.ZERO
	if not sprite.sprite_frames.has_animation(&"wake"):
		knock_down()
		return
	sprite.play(&"wake")
	sprite.pause()
	sprite.frame = mini(2, sprite.sprite_frames.get_frame_count(&"wake") - 1)


## Sits up and stands, pivoting on the feet. After knock_down, plays the down animation backwards.
func get_up(time := 0.7) -> void:
	if sprite.animation == &"wake":
		# Comes to, props up, gets to a knee and stands.
		sprite.play(&"wake")
		await sprite.animation_finished
		sprite.play(&"idle")
		return
	if sprite.animation == &"down":
		if ART.get(id, {}).get("down_flat", false) and sprite.sprite_frames.has_animation(&"wake"):
			# His knocked-out pose is flat on his back, the same as the wake-up strip's first
			# frame, so he gets up with that (comes to, props up, gets to a knee and stands).
			sprite.play(&"wake")
		else:
			# Revived from his own knocked-out pose (Ben's kneel, Joseph sitting with the Torah):
			# the down animation played backwards, so he never drops to lying flat first.
			sprite.play_backwards(&"down")
		await sprite.animation_finished
		sprite.play(&"idle")
		return
	var tw := create_tween().set_parallel()
	tw.tween_property(sprite, "rotation", 0.0, time).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(sprite, "position", Vector2.ZERO, time)
	await tw.finished
	sprite.play(&"idle")
