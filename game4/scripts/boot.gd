extends Node
## First scene on launch. Sends the player to the intro the very first time,
## and straight to the main menu once the intro has been played to an ending.


func _ready() -> void:
	Game.set_black(true)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--start=") and OS.is_debug_build():
			return  # the test menu is jumping somewhere itself
	Game.change_scene.call_deferred(Game.boot_scene(), 0.0, 0.8)
