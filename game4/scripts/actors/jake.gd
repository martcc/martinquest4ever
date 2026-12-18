class_name GangstaJake
extends Fighter
## Gangsta Jake. Stands guard and ignores you until you hit him, then fights with the old
## game's AI: every second he picks "keep far", "keep close" or "go in and kick", weighted by
## how close Martin is.

signal provoked

## 47 so Martin (188 HP) goes down in exactly 4 kicks.
@export var kick_damage := 47
@export var kick_knockback := 5.0
@export var kick_stun := 0.2
@export var kick_reach := 105.0

const BORDER_FAR := 180.0
const BORDER_NEAR := 120.0
const KICK_DISTANCE := 63.0
const KICK_WINDUP := 0.5
const KICK_ACTIVE := 0.375
const KICK_LENGTH := 1.375

var target: Fighter
## False while guarding the school entrance. The first hit makes him hostile.
var hostile := false

enum Goal { NONE, BORDER_FAR, BORDER_NEAR, ATTACK }
var _goal := Goal.NONE
var _decision_time := 0.25
var _kicking := false
var _kick_time := 0.0
var _kick_landed := false

@onready var kick_sound: AudioStreamPlayer2D = $KickSound

## His recorded lines: one when he throws his first kick, one when he drops to half health.
## Death cuts whatever he is saying off at once.
const VOICE_FIRST_PUNCH := preload("res://assets/jake/voice/first_punch.wav")
const VOICE_HALF_HEALTH := preload("res://assets/jake/voice/half_health.wav")
var _voice: AudioStreamPlayer
var _said_first := false
var _said_half := false


func _ready() -> void:
	super._ready()
	_voice = AudioStreamPlayer.new()
	_voice.bus = &"Master"
	add_child(_voice)
	died.connect(func(_f): _voice.stop())


func _say(stream: AudioStream) -> void:
	_voice.stop()
	_voice.stream = stream
	_voice.play()


func _physics_process(delta: float) -> void:
	if dead or frozen or target == null:
		return
	if update_reel(delta):
		play_anim(&"stun")
		return
	if not hostile:
		set_facing(int(signf(target.position.x - position.x)))
		play_anim(&"idle")
		return
	if _kicking:
		_update_kick(delta)
		return

	_decision_time -= delta
	if _decision_time <= 0.0:
		_decision_time = 1.0
		_decide()

	var between := target.position.x - position.x
	var dist := absf(between)
	var toward := signf(between)
	set_facing(int(toward) if toward != 0.0 else facing)
	var vx := 0.0
	match _goal:
		Goal.BORDER_FAR:
			if absf(dist - BORDER_FAR) > 1.0:
				vx = (-50.0 if dist < BORDER_FAR else 50.0) * toward
		Goal.BORDER_NEAR:
			if absf(dist - BORDER_NEAR) > 1.0:
				vx = (-25.0 if dist < BORDER_NEAR else 50.0) * toward
		Goal.ATTACK:
			if absf(dist - KICK_DISTANCE) <= 4.0:
				_start_kick()
				return
			vx = (-25.0 if dist < KICK_DISTANCE else 200.0) * toward
	move_x(vx * delta)
	play_anim(&"walk" if vx != 0.0 else &"idle")


func _decide() -> void:
	var d := absf(target.position.x - position.x)
	var far := 19; var near := 19; var attack := 59
	if d <= 63.0:
		far = 4; near = 9; attack = 84
	elif d <= 120.0:
		far = 9; near = 14; attack = 74
	elif d <= 180.0:
		far = 19; near = 14; attack = 64
	var roll := randi() % 100
	if roll <= far:
		_goal = Goal.BORDER_FAR
	elif roll <= far + near:
		_goal = Goal.BORDER_NEAR
	elif roll <= far + near + attack:
		_goal = Goal.ATTACK


func _start_kick() -> void:
	_kicking = true
	_kick_time = 0.0
	_kick_landed = false
	sprite.play(&"kick")
	if not _said_first:
		_said_first = true
		_say(VOICE_FIRST_PUNCH)


func _update_kick(delta: float) -> void:
	_kick_time += delta
	if not _kick_landed and _kick_time >= KICK_WINDUP and _kick_time <= KICK_WINDUP + KICK_ACTIVE:
		var ahead := (target.position.x - position.x) * facing
		if ahead >= -10.0 and ahead <= kick_reach and not target.dead:
			_kick_landed = true
			kick_sound.play()
			target.take_hit(kick_damage, kick_knockback, kick_stun, facing)
	if _kick_time >= KICK_LENGTH:
		_kicking = false
		_goal = Goal.BORDER_NEAR


func take_hit(damage: int, knockback: float, stun: float, direction: int) -> void:
	if not hostile and not dead:
		hostile = true
		_decision_time = 0.25
		provoked.emit()
	super.take_hit(damage, knockback, stun, direction)
	if dead:
		_voice.stop()
	elif not _said_half and health * 2 <= max_health:
		_said_half = true
		_say(VOICE_HALF_HEALTH)


func can_be_knocked() -> bool:
	return not _kicking
