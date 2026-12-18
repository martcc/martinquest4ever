extends Node2D
## PLACEHOLDER for chapter 1: everyone wakes up in the courtyard of a nuked GSSM, dressed as
## adventurers. Only Martin is here for now. The real art and story come from Martin's D&D campaign.

@export var level_width := 2400.0

@onready var martin: Martin = $Martin
@onready var camera: Camera2D = $Camera
@onready var caption: Label = $UI/Caption


func _ready() -> void:
	Game.set_chapter("courtyard")
	martin.min_x = 60.0
	martin.max_x = level_width - 60.0
	camera.position = Vector2(martin.position.x, 300.0)
	camera.reset_smoothing()
	martin.lie_down(-1)
	caption.modulate.a = 0.0
	Game.fade_to(0.0, 2.0)
	await get_tree().create_timer(0.8).timeout
	create_tween().tween_property(caption, "modulate:a", 1.0, 1.0)
	await get_tree().create_timer(2.2).timeout
	await martin.get_up()
	martin.controllable = true


func _process(delta: float) -> void:
	camera.position.x = lerpf(camera.position.x, martin.position.x, 1.0 - exp(-6.0 * delta))
