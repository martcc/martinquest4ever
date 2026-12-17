extends Node2D
## Attract screen: the MQ disc logo bounces around like an old DVD player and changes colour on
## every bounce, while a quiet line of text fades slowly in and out. Any button opens the title.

@export var logo_speed := Vector2(100, 100)
## Seconds for the text to fade in and back out once.
@export var text_cycle := 7.0
@export var text_max_alpha := 0.55

const LOGOS := [
	preload("res://assets/intro/logo_1.png"), preload("res://assets/intro/logo_2.png"),
	preload("res://assets/intro/logo_3.png"), preload("res://assets/intro/logo_4.png"),
	preload("res://assets/intro/logo_5.png"), preload("res://assets/intro/logo_6.png"),
	preload("res://assets/intro/logo_7.png"),
]

var _velocity := Vector2.ZERO
var _logo_index := 6
var _time := 0.0
var _leaving := false

@onready var logo: Sprite2D = $Logo
@onready var text: Control = $Text


func _ready() -> void:
	_velocity = logo_speed
	logo.texture = LOGOS[_logo_index]
	text.modulate.a = 0.0


func _process(delta: float) -> void:
	_time += delta
	# Slow, sleepy fade: 0 -> max -> 0 over text_cycle seconds.
	text.modulate.a = text_max_alpha * (0.5 - 0.5 * cos(TAU * _time / text_cycle))

	logo.position += _velocity * delta
	var half := logo.texture.get_size() * logo.scale * 0.5
	var view := get_viewport_rect().size
	var bounced := false
	if logo.position.x - half.x <= 0.0 and _velocity.x < 0.0:
		_velocity.x = absf(_velocity.x); bounced = true
	elif logo.position.x + half.x >= view.x and _velocity.x > 0.0:
		_velocity.x = -absf(_velocity.x); bounced = true
	if logo.position.y - half.y <= 0.0 and _velocity.y < 0.0:
		_velocity.y = absf(_velocity.y); bounced = true
	elif logo.position.y + half.y >= view.y and _velocity.y > 0.0:
		_velocity.y = -absf(_velocity.y); bounced = true
	if bounced:
		_logo_index = (_logo_index + 1) % LOGOS.size()
		logo.texture = LOGOS[_logo_index]


func _unhandled_input(event: InputEvent) -> void:
	if _leaving or not Game.is_any_button(event):
		return
	_leaving = true
	get_viewport().set_input_as_handled()
	Game.play_select()
	Game.change_scene("res://scenes/title.tscn", 0.25, 0.25)
