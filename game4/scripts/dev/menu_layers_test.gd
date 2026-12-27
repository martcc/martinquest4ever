extends SceneTree
## Dev only: drives the TAB menu with real key actions (the same ones the keyboard and the phone
## stick send) through the member page's STATS / MOVES layers, normal and in Coach's walkthrough.
##   godot --path game4 -s res://scripts/dev/menu_layers_test.gd -- --shots=DIR

var out_dir := "/tmp"
var rpg: Node
var fails := 0


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			out_dir = a.get_slice("=", 1)
	root.get_node("Game").autopilot = true   # saves go to save_autopilot.cfg, never the real save
	rpg = root.get_node("RPG")
	rpg.clear()
	rpg.area = "gym"
	rpg.level_up_all()
	var menu = load("res://scripts/ui/game_menu.gd").new()
	root.add_child(menu)
	await _wait(3)
	await _press(&"interact")                        # open Joseph
	_check(menu._page == "joseph" and menu._focus == "", "E opens the page on the panel picker")
	await _shot("1_hover_stats")
	await _press(&"move_up")                         # W does nothing yet
	_check(menu._pending.is_empty() and menu._focus == "", "W on the picker spends nothing")
	await _press(&"move_right")
	_check(menu._on_moves, "D hovers MOVES")
	await _shot("2_hover_moves")
	await _press(&"interact")
	_check(menu._focus == "moves", "E goes into MOVES")
	await _press(&"crouch")
	await _press(&"crouch")
	_check(menu._move_index == 2, "S walks the moves list")
	await _shot("3_in_moves")
	await _press(&"ui_cancel")
	_check(menu._focus == "" and menu._page == "joseph", "Esc comes back out to the picker")
	await _press(&"move_left")
	_check(not menu._on_moves, "A hovers STATS")
	await _press(&"interact")
	_check(menu._focus == "stats", "E goes into STATS")
	await _press(&"move_right")
	await _press(&"move_right")
	_check(menu._stat_index == 2, "D walks the stats")
	await _press(&"move_up")
	await _press(&"move_up")
	await _press(&"crouch")
	_check(int(menu._pending.get(rpg.STATS[2], 0)) == 1, "W adds, S removes")
	await _shot("4_spending")
	await _press(&"back")
	_check(menu._focus == "" and menu._pending.is_empty(), "Q backs out and drops the points")
	await _press(&"interact")
	await _press(&"move_up")
	var before: int = rpg.points_of("joseph")
	await _press(&"interact")
	_check(rpg.points_of("joseph") == before - 1, "E levels up")
	await _shot("5_after_spend")
	await _press(&"back")
	await _press(&"back")
	_check(menu._page == "", "Q, Q back to the party list")
	menu.queue_free()
	await _wait(2)

	# Coach's walkthrough
	var tm = load("res://scripts/ui/game_menu.gd").new()
	tm.tutorial = true
	root.add_child(tm)
	await _wait(2)
	tm.allow = ["move", "open"]
	await _press(&"crouch")
	await _press(&"interact")
	_check(tm._page == "sanjeev", "walkthrough: open Sanjeev")
	tm.allow = []
	tm.lock_upgrade()
	tm.highlight("moves")
	await _shot("6_tut_moves")
	tm.highlight("upgrade")
	tm.allow = ["upgrade"]
	await _press(&"move_up")
	_check(tm._focus == "" and tm._pending.is_empty(), "walkthrough: W does nothing before E")
	await _shot("7_tut_upgrade")
	await _press(&"interact")
	_check(tm._focus == "stats" and tm._upgrade_on, "walkthrough: E opens the points")
	tm.allow = []
	tm.highlight("")
	tm.allow = ["spend"]
	await _press(&"move_up")
	await _press(&"move_right")
	await _press(&"move_up")
	await _press(&"back")
	_check(tm._focus == "stats", "walkthrough: Q can't back out")
	await _shot("8_tut_spend")
	await _press(&"interact")
	_check(rpg.points_of("sanjeev") == 1, "walkthrough: E spends")
	print("DONE fails=", fails)
	quit()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		fails += 1


func _press(a: StringName) -> void:
	await process_frame   # press at a frame start, like a real key
	Input.action_press(a)
	await _wait(2)
	Input.action_release(a)
	await _wait(2)


func _wait(n: int) -> void:
	for i in n:
		await process_frame


func _shot(name: String) -> void:
	await create_timer(0.3).timeout
	root.get_viewport().get_texture().get_image().save_png("%s/layers_%s.png" % [out_dir, name])
