class_name Fighter
extends Node2D
## Shared body for anyone who can punch and be punched (Martin, Gangsta Jake, later enemies).
## The node's origin is at the character's feet. One sprite is flipped for left/right, replacing
## the old game's duplicated *_L sprites, timers and scripts.

signal health_changed(health: int, max_health: int)
signal died(fighter: Fighter)
## The body hits the ground at the end of fall_dead().
signal impact

@export var max_health := 100
## Which way the source art faces: 1 = right, -1 = left.
@export var art_facing := 1
## How far (in texture pixels) the body sits right of the frame's centre in the source art.
@export var body_offset := 0.0
## 0-100. A hit only knocks this fighter back if a random roll beats this.
@export var knockback_resistance := 0
@export var min_x := 0.0
@export var max_x := 100000.0

var health := 0
var facing := 1
var dead := false
## Set by cutscenes: stops all thinking and movement.
var frozen := false

var _knock_velocity := 0.0
var _knock_time := 0.0
var _stun_time := 0.0
var _flash_tween: Tween

@onready var sprite: AnimatedSprite2D = $Sprite


func _ready() -> void:
	health = max_health
	set_facing(facing)


func set_facing(dir: int) -> void:
	facing = 1 if dir >= 0 else -1
	sprite.flip_h = facing != art_facing
	var off := body_offset if not sprite.flip_h else -body_offset
	sprite.position.x = -off * sprite.scale.x


func play_anim(anim: StringName) -> void:
	if sprite.animation != anim or not sprite.is_playing():
		sprite.play(anim)


func is_stunned() -> bool:
	return _knock_time > 0.0 or _stun_time > 0.0


## Runs knockback and stun. Returns true while the fighter is still reeling.
func update_reel(delta: float) -> bool:
	if _knock_time > 0.0:
		_knock_time -= delta
		move_x(_knock_velocity * delta)
		if _knock_time <= 0.0:
			_knock_velocity = 0.0
		return true
	if _stun_time > 0.0:
		_stun_time -= delta
		return true
	return false


func move_x(dx: float) -> void:
	position.x = clampf(position.x + dx, min_x, max_x)


## Deal damage. direction = which way the hit pushes (+1 right, -1 left).
func take_hit(damage: int, knockback: float, stun: float, direction: int) -> void:
	if dead:
		return
	health = maxi(0, health - damage)
	health_changed.emit(health, max_health)
	flash()
	if health <= 0:
		dead = true
		_knock_time = 0.0
		_stun_time = 0.0
		died.emit(self)
		return
	if randi() % 100 >= knockback_resistance and can_be_knocked():
		# Old game: 100 px/s per knockback point for 0.1 s, then the stun.
		_knock_velocity = 100.0 * knockback * direction
		_knock_time = 0.1
		_stun_time = stun
		on_reel_start()


## Override: return false during moves that can't be interrupted.
func can_be_knocked() -> bool:
	return true


## Override: called when a hit starts knockback + stun.
func on_reel_start() -> void:
	pass


func flash() -> void:
	if _flash_tween:
		_flash_tween.kill()
	modulate = Color(1.0, 0.45, 0.45)
	_flash_tween = create_tween()
	_flash_tween.tween_interval(0.125)
	_flash_tween.tween_property(self, "modulate", Color.WHITE, 0.05)


## The "realistic" death: a dead-weight fall backwards, a small bounce, then stillness.
## fall_dir: +1 falls to the right, -1 to the left. Emits `impact` when the body lands.
func fall_dead(fall_dir: int) -> void:
	frozen = true
	play_anim(&"stun")
	sprite.pause()
	var target := deg_to_rad(88.0) * fall_dir
	var tw := create_tween()
	tw.tween_property(self, "rotation", target * 0.08, 0.12).set_trans(Tween.TRANS_SINE)  # knees give
	tw.tween_property(self, "rotation", target, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw.finished
	impact.emit()
	var bounce := create_tween()
	bounce.tween_property(self, "rotation", target - deg_to_rad(5.0) * fall_dir, 0.08).set_ease(Tween.EASE_OUT)
	bounce.tween_property(self, "rotation", target, 0.14).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	await bounce.finished



## Where the head ends up after fall_dead (for the blood pool).
func head_position() -> Vector2:
	return global_position + Vector2(sprite.scale.y * 380.0 * signf(rotation), -6.0)
