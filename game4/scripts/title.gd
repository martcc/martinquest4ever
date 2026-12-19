extends Node2D
## Title screen from the original game: Martin and the logo slide in, then
## "press any button to play" blinks. Idle for a while and it drops back to the screensaver.

@export var slide_distance := 472.0
@export var slide_time := 1.4
@export var blink_interval := 0.5
@export var idle_timeout := 30.0

enum State { SLIDING, READY, LEAVING }
var _state := State.SLIDING
var _slide: Tween
var _blink_time := 0.0
var _idle_time := 0.0

@onready var martin: Sprite2D = $Martin
@onready var logo: Sprite2D = $Logo
@onready var press: Sprite2D = $Press


func _ready() -> void:
	press.visible = false
	martin.position.x = 512.0 + slide_distance
	logo.position.x = 512.0 - slide_distance
	_slide = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_slide.tween_property(martin, "position:x", 512.0, slide_time)
	_slide.tween_property(logo, "position:x", 512.0, slide_time)
	_slide.chain().tween_callback(_on_slide_done)


func _on_slide_done() -> void:
	if _state != State.SLIDING:
		return
	martin.position.x = 512.0
	logo.position.x = 512.0
	_state = State.READY
	press.visible = true
	_blink_time = 0.0
	_idle_time = 0.0


func _process(delta: float) -> void:
	if _state != State.READY:
		return
	_blink_time += delta
	press.visible = fmod(_blink_time, blink_interval * 2.0) < blink_interval
	_idle_time += delta
	if _idle_time >= idle_timeout:
		_state = State.LEAVING
		Game.change_scene("res://scenes/screensaver.tscn", 1.0, 1.0)


func _unhandled_input(event: InputEvent) -> void:
	if not Game.is_any_button(event):
		return
	get_viewport().set_input_as_handled()
	match _state:
		State.SLIDING:
			_slide.kill()
			_on_slide_done()
		State.READY:
			_state = State.LEAVING
			press.visible = true
			Game.play_select()
			await get_tree().create_timer(0.6).timeout
			if Game.intro_done():
				# Only after the skinwalker "crash": the intro doesn't play again. The quotes
				# play here instead of right after that ending, so the fake restart still works.
				Game.change_scene(Game.QUOTES, 1.2, -1.0)
			else:
				Game.change_scene(Game.PROLOGUE, 1.2, -1.0)
