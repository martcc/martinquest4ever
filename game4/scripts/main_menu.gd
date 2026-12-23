extends Node2D
## Placeholder main menu. One option only: NEW GAME when no game has been started,
## CONTINUE when there is one. NEW GAME opens the floppy disk character select; CONTINUE goes
## straight back into the chapter as the character picked before.

@export var blink_interval := 0.6

var _time := 0.0
var _leaving := false

@onready var option: Label = $Option


func _ready() -> void:
	option.text = "CONTINUE" if Game.has_game() else "NEW GAME"


func _process(delta: float) -> void:
	if _leaving:
		return
	_time += delta
	option.modulate.a = 1.0 if fmod(_time, blink_interval * 2.0) < blink_interval else 0.35


func _unhandled_input(event: InputEvent) -> void:
	if _leaving or not (event.is_action_pressed(&"confirm") or event.is_action_pressed(&"ui_accept")):
		return
	get_viewport().set_input_as_handled()
	_leaving = true
	option.modulate.a = 1.0
	Game.play_select()
	if Game.has_game():
		Game.change_scene(Game.chapter_scene(), 0.6, -1.0)
		return
	RPG.reset()  # NEW GAME: empty bag, back to waking up in the courtyard
	Game.change_scene(Game.CHARACTER_SELECT, 0.6, 0.4)
