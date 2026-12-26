extends Node2D
## Sanjeev's guardian spirit, once he's picked one (sac_story.gd _spirit_pick; RPG flag
## sanjeev/spirit_<id>): it floats along behind him everywhere, a little above the floor. Idle it bobs
## slowly on its idle loop; when he moves it trails after him, leaning into the way it's going, its loop
## sped up and a faint trail of motes in its colour behind it. Lives in level._party, behind the party.

const ART := {   # spirit id -> [art name (assets/enemies/spirit_<art>_*.png), colour]
	"boneyard": ["katherine", Color(0.35, 1.0, 0.45)],
	"magna_carta": ["magna_carta", Color(1.0, 0.92, 0.7)],
	"beamer": ["imaan", Color(1.0, 0.28, 0.22)],
}
const BEHIND := 95.0     # how far behind Sanjeev it hangs (the side he's not facing)
const HIGH := 70.0       # how far its feet float over the floor
const SCALE := 2.4

var level: Node
var spirit_id := ""
var sprite: AnimatedSprite2D
var _t := 0.0
var _last_x := 0.0
var _speed := 0.0
var _motes: Array = []   # [pos, life]
var _color := Color.WHITE


static func picked() -> String:
	for id: String in ART:
		if RPG.has_flag("sanjeev/spirit_" + id):
			return id
	return ""


func _ready() -> void:
	var art: Array = ART[spirit_id]
	_color = art[1]
	var frames := SpriteFrames.new()
	frames.remove_animation(&"default")
	for a in [["idle", [0, 1], 1000.0 / 600.0, true], ["cast", [0, 1, 2, 2, 3, 3, 3], 1000.0 / 150.0, false]]:
		var tex: Texture2D = load("res://assets/enemies/spirit_%s_%s.png" % [art[0], a[0]])
		frames.add_animation(a[0])
		frames.set_animation_speed(a[0], a[2])
		frames.set_animation_loop(a[0], a[3])
		for f: int in a[1]:
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(f * 144, 0, 144, tex.get_height())
			frames.add_frame(a[0], at)
	sprite = AnimatedSprite2D.new()
	sprite.sprite_frames = frames
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.centered = false
	sprite.offset = Vector2(-72, -108)
	sprite.scale = Vector2(SCALE, SCALE)
	sprite.play(&"idle")
	add_child(sprite)
	var s := _sanjeev()
	if s:
		position = _target(s)
		_last_x = s.position.x


func _sanjeev() -> Node2D:
	if level == null:
		return null
	if is_instance_valid(level.player) and level.player.id == "sanjeev":
		return level.player
	for f in level.followers:
		if is_instance_valid(f) and f.id == "sanjeev":
			return f
	return null


func _target(s: Node2D) -> Vector2:
	var facing: int = s.facing if "facing" in s else 1
	return Vector2(s.position.x - facing * BEHIND, s.position.y - HIGH)


## Jumps it straight to its spot by Sanjeev (a new room).
func snap() -> void:
	var s := _sanjeev()
	if s:
		position = _target(s)
		_last_x = s.position.x


func _process(delta: float) -> void:
	_t += delta
	var s := _sanjeev()
	visible = s != null and s.visible
	if s == null:
		return
	var goal := _target(s)
	var before := position.x
	position.x = lerpf(position.x, goal.x, 1.0 - exp(-delta * 3.2))
	position.y = goal.y + sin(_t * 1.8) * 7.0
	var v := (position.x - before) / maxf(delta, 0.001)
	_speed = lerpf(_speed, v, 1.0 - exp(-delta * 6.0))
	var moving := absf(_speed) > 25.0
	if moving:
		sprite.flip_h = _speed < 0.0   # the art faces right
	elif absf(s.position.x - position.x) > 8.0:
		sprite.flip_h = s.position.x < position.x
	# leans into the way it's going, and its loop quickens
	sprite.rotation = lerp_angle(sprite.rotation, clampf(_speed / 900.0, -0.18, 0.18), 1.0 - exp(-delta * 6.0))
	sprite.speed_scale = 2.2 if moving else 1.0
	if moving and randf() < delta * 30.0:
		_motes.append([position + Vector2(randf_range(-20, 20), randf_range(-160, -20)), 0.8])
	for m in _motes:
		m[1] -= delta
		m[0].y -= 20.0 * delta
	_motes = _motes.filter(func(m: Array) -> bool: return m[1] > 0.0)
	queue_redraw()


func _draw() -> void:
	for m in _motes:
		var p: Vector2 = m[0] - position
		draw_circle(p, 5.0, Color(_color, m[1] * 0.25))
		draw_circle(p, 2.0, Color(_color, m[1] * 0.8))
