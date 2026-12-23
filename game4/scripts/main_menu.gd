extends Node2D
## The main menu, in the classic blue style (Blue): the option sits in a blue window with the hand
## pointing at it. One option only: NEW GAME when no game has been started,
## CONTINUE when there is one. NEW GAME opens the floppy disk character select; CONTINUE goes
## straight back into the chapter as the character picked before.

@export var blink_interval := 0.6

var _time := 0.0
var _leaving := false

@onready var option: Label = $Option
var _hand: Blue.Painter


func _ready() -> void:
	option.text = "CONTINUE" if Game.has_game() else "NEW GAME"
	var ui := CanvasLayer.new()
	add_child(ui)
	var w := 300.0
	var win := Blue.window(ui, Rect2(512 - w / 2, 458, w, 62))
	option.reparent(win, false)
	option.position = Vector2(0, 0)
	option.size = Vector2(w, 62)
	Blue.style_label(option, 30, Blue.GOLD)
	var tw := Blue.width(option.text, 30)
	_hand = Blue.painter(win, func(ci: CanvasItem) -> void:
		Blue.hand(ci, (w - tw) / 2.0 - 10 + roundf(sin(_time * 6.0) * 3.0), 32), Rect2(Vector2.ZERO, Vector2(w, 62)))


func _process(delta: float) -> void:
	if _leaving:
		return
	_time += delta
	_hand.queue_redraw()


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
