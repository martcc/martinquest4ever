extends SceneTree
## Dev only: the TAB menu's two cursor places (the list, the tabs) and the stat details.
##   godot --path game4 -s res://scripts/dev/menu_nav_shot.gd -- --shots=/tmp/x
func _initialize() -> void:
	_go.call_deferred()


func _shot(out: String, n: String) -> void:
	await create_timer(0.25).timeout
	root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, n])


func _go() -> void:
	var out := "/tmp"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			out = a.get_slice("=", 1)
	root.get_node("Game").autopilot = true   # saves go to save_autopilot.cfg, never the real save
	var rpg: Node = root.get_node("RPG")
	rpg.clear()
	rpg.add_item("Banana", 2)
	rpg.add_item("Hennessy", 1)
	var menu = load("res://scripts/ui/game_menu.gd").new()
	root.add_child(menu)
	await create_timer(0.3).timeout
	await _shot(out, "1_party_list")
	menu._side(1)
	await _shot(out, "2_tabs_party")
	menu._move(1)
	await _shot(out, "3_tabs_items")
	print("tab ", menu._tab, " zone ", menu._zone)
	menu._side(-1)
	menu._move(1)
	await _shot(out, "4_items_list")
	print("tab ", menu._tab, " zone ", menu._zone, " index ", menu._index)
	menu._side(1)
	menu._move(-1)
	menu._ok()
	print("tab ", menu._tab, " zone ", menu._zone)
	menu._ok()       # open the first member
	menu._ok()       # into STATS
	menu._move(2)    # ATTACK (hp, def, atk...)
	await create_timer(0.2).timeout
	await _shot(out, "5_stat_info_atk")
	menu._move(1)
	await _shot(out, "6_stat_info_def")
	menu._move(1)
	await _shot(out, "7_stat_info_int")
	# the level up panel
	menu._back(); menu._back()
	rpg.level_up_all()
	print("points ", rpg.points_of("joseph"))
	menu._ok(); menu._ok()
	menu._move(2)
	menu._spend(1)
	await create_timer(0.2).timeout
	await _shot(out, "8_levelup")
	quit()
