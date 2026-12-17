class_name Mary
extends Node2D
## Mary Love. Follows Martin from behind and never interacts with anything.
## Her sprite set changes with `corruption` (0 normal ... 8 nearly gone), then `become_skinwalker()`.

signal arrived

@export var follow_gap := 100.0
@export var speed := 230.0

var leader: Fighter
## When false she stands still or walks to a spot given by walk_to().
var following := true
var corruption := 0
var skinwalker := false

var _goto := 0.0
var _going := false
var _facing := 1

@onready var sprite: AnimatedSprite2D = $Sprite


func _ready() -> void:
	set_corruption(0)


func _process(delta: float) -> void:
	var dx := 0.0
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
		if gap > follow_gap * 1.15:
			dx = (leader.position.x + side * follow_gap) - position.x
	var step := 0.0
	if absf(dx) > 0.0:
		var spd := speed * clampf(absf(dx) / 80.0, 0.5, 1.5)
		step = clampf(dx, -spd * delta, spd * delta)
		position.x += step
		_facing = 1 if step > 0.0 else -1
		_play(&"walk")
	else:
		if leader and not skinwalker:
			_facing = 1 if leader.position.x >= position.x else -1
		_play(&"idle")
	sprite.flip_h = _facing < 0


## Walks (or runs) to x and returns when she gets there.
func walk_to(x: float) -> void:
	following = false
	if absf(x - position.x) <= 4.0:
		position.x = x
		return
	_goto = x
	_going = true
	await arrived


## Spot next to Martin on her current side, for talking.
func talk_spot(distance := 95.0) -> float:
	var side := signf(position.x - leader.position.x)
	if side == 0.0:
		side = -1.0
	return leader.position.x + side * distance


func set_corruption(c: int) -> void:
	corruption = clampi(c, 0, 8)
	var mat := sprite.material as ShaderMaterial
	if mat:
		mat.set_shader_parameter(&"amount", corruption / 8.0 * 0.6)
		mat.set_shader_parameter(&"jitter", clampf((corruption - 3) / 5.0, 0.0, 1.0))
	_play(&"walk" if String(sprite.animation).ends_with("walk") else &"idle", true)


func become_skinwalker() -> void:
	skinwalker = true
	var mat := sprite.material as ShaderMaterial
	if mat:
		mat.set_shader_parameter(&"amount", 0.8)
		mat.set_shader_parameter(&"jitter", 1.0)
	_play(&"idle", true)


func _play(kind: StringName, force := false) -> void:
	var prefix := "skinwalker" if skinwalker else "c%d" % corruption
	var anim := StringName("%s_%s" % [prefix, kind])
	if force or sprite.animation != anim:
		sprite.play(anim)
		# Frames get taller as she changes; keep her feet on the ground.
		var tex := sprite.sprite_frames.get_frame_texture(anim, 0)
		sprite.offset.y = -tex.get_height() * 0.5 + 6.0
