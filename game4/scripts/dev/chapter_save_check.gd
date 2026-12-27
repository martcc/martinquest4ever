extends SceneTree
## Headless check for the chapter save export/import:
##   godot --headless --path game4 -s res://scripts/dev/chapter_save_check.gd

func _initialize() -> void:
	await process_frame
	var game: Node = root.get_node("Game")
	var rpg: Node = root.get_node("RPG")
	game.player_character = "ben"
	game.prologue_outcome = "protect_yes"
	rpg.silver = 123
	rpg.items = {"Banana": 4}
	var path: String = game.export_chapter_save(1)
	print("written: ", path, " exists=", FileAccess.file_exists(path))
	print("found: ", game.find_chapter_save(1))
	print("chapters_done: ", game.chapters_done)
	print("import into chapter-1 build (should be false): ", game.import_chapter_save(1))
	print("--- file ---")
	print(FileAccess.get_file_as_string(path))
	# pretend the save was played on another PC: wipe and re-import directly
	game.wipe_save()
	rpg.silver = 0
	print("after wipe silver=", rpg.silver, " char=", game.player_character)
	game.load_save_file(path)
	print("after load silver=", rpg.silver, " char=", game.player_character, " items=", rpg.items, " done=", game.chapters_done)
	quit()
