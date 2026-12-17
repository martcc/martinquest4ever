class_name Martin
extends Fighter
## The player. Same moves and numbers as the old game's stage 1, minus magic:
## walk, crouch, punch (U / A button), crouch punch, dash (L / X button).

signal attack_started(kind: StringName)
signal stamina_changed(ratio: float)

@export var speed := 200.0
@export var dash_speed := 400.0
@export var dash_time := 0.5
@export var dash_cooldown := 4.0

## Attack data, from the old game's hitbox scripts.
const ATTACKS := {
	&"punch": {"anim": &"punch", "damage": 15, "knockback": 4.0, "stun": 0.25, "start": 0.15, "end": 0.40, "length": 0.5, "reach": 100.0},
	&"crouch_punch": {"anim": &"crouch_punch", "damage": 10, "knockback": 3.0, "stun": 0.125, "start": 0.05, "end": 0.20, "length": 0.25, "reach": 90.0},
}

## Who this player's punches can hit.
var targets: Array[Fighter] = []
## Cutscenes turn this off.
var controllable := false

enum State { FREE, ATTACK, DASH, REEL, DOWN }
var state := State.FREE
var _attack := {}
var _attack_kind: StringName
var _attack_time := 0.0
var _already_hit: Array[Fighter] = []
var _dash_left := 0.0
var _dash_cd := 0.0
var _crouching := false

@onready var whoosh: AudioStreamPlayer2D = $Whoosh
@onready var hit_sound: AudioStreamPlayer2D = $HitSound


func _physics_process(delta: float) -> void:
	if dead or frozen:
		return
	if _dash_cd > 0.0:
		_dash_cd = maxf(0.0, _dash_cd - delta)
		stamina_changed.emit(1.0 - _dash_cd / dash_cooldown)

	if update_reel(delta):
		state = State.REEL
		play_anim(&"stun")
		return
	if state == State.REEL:
		state = State.FREE

	match state:
		State.ATTACK:
			_update_attack(delta)
		State.DASH:
			_dash_left -= delta
			move_x(dash_speed * facing * delta)
			if _dash_left <= 0.0:
				state = State.FREE
		State.FREE:
			_update_free(delta)


func _update_free(delta: float) -> void:
	if not controllable:
		_crouching = false
		play_anim(&"idle")
		return
	var dir := Input.get_axis(&"move_left", &"move_right")
	var crouch := Input.is_action_pressed(&"crouch")

	if Input.is_action_just_pressed(&"attack"):
		start_attack(&"crouch_punch" if crouch else &"punch")
		return
	if Input.is_action_just_pressed(&"dash") and _dash_cd <= 0.0 and not crouch:
		state = State.DASH
		_dash_left = dash_time
		_dash_cd = dash_cooldown
		stamina_changed.emit(0.0)
		play_anim(&"dash")
		return

	if crouch:
		if not _crouching:
			_crouching = true
			play_anim(&"crouch")
		elif not sprite.is_playing():
			play_anim(&"crouch_idle")
		if absf(dir) > 0.1:
			set_facing(int(signf(dir)))
		return
	_crouching = false
	if absf(dir) > 0.1:
		set_facing(int(signf(dir)))
		move_x(speed * dir * delta)
		play_anim(&"walk")
	else:
		play_anim(&"idle")


func start_attack(kind: StringName) -> void:
	state = State.ATTACK
	_attack_kind = kind
	_attack = ATTACKS[kind]
	_attack_time = 0.0
	_already_hit.clear()
	sprite.play(_attack["anim"])
	whoosh.play()
	attack_started.emit(kind)


func _update_attack(delta: float) -> void:
	_attack_time += delta
	if _attack_time >= _attack["start"] and _attack_time <= _attack["end"]:
		for t in targets:
			if t.dead or t in _already_hit:
				continue
			var ahead := (t.position.x - position.x) * facing
			if ahead >= -10.0 and ahead <= _attack["reach"]:
				_already_hit.append(t)
				hit_sound.play()
				t.take_hit(_attack["damage"], _attack["knockback"], _attack["stun"], facing)
	if _attack_time >= _attack["length"]:
		state = State.FREE
		if _attack_kind == &"crouch_punch" and Input.is_action_pressed(&"crouch") and controllable:
			_crouching = true
			play_anim(&"crouch_idle")


func can_be_knocked() -> bool:
	return state != State.DASH


func on_reel_start() -> void:
	state = State.REEL


## Cutscene helpers --------------------------------------------------------------

## Lying on the ground (start of the prologue).
func lie_down(fall_dir: int) -> void:
	controllable = false
	play_anim(&"stun")
	sprite.pause()
	rotation = deg_to_rad(88.0) * fall_dir


func get_up(time := 0.8) -> void:
	var tw := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "rotation", 0.0, time)
	await tw.finished
	play_anim(&"idle")
