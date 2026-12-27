extends SceneTree
## Dev only: opens the TAB menu on Ben's page with level-up points and saves screenshots.
##   godot --path game4 -s res://scripts/dev/menu_shot.gd -- --shots=/tmp/x
func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var out := "/tmp"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			out = a.get_slice("=", 1)
	root.get_node("Game").autopilot = true   # saves go to save_autopilot.cfg, never the real save
	var rpg: Node = root.get_node("RPG")
	rpg.clear()
	rpg.give_xp(10)
	var menu = load("res://scripts/ui/game_menu.gd").new()
	root.add_child(menu)
	await create_timer(0.3).timeout
	menu._page = "ben"
	menu._stat_index = 5
	menu._redraw()
	for i in 2:
		await create_timer(0.4).timeout
		root.get_viewport().get_texture().get_image().save_png("%s/menu_ben_%d.png" % [out, i])
	print("ben mana locked: ", rpg.locked("ben", "mana"), " spend mana ok: ", rpg.spend("ben", {"mana": 1}), " pool ", rpg.pool_of("ben", "mana"))
	quit()
