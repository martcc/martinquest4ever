extends SceneTree
## Dev only: screenshots of the blue TAB menu (party list, a member page with points, items).
##   godot --path game4 -s res://scripts/dev/blue_menu_shot.gd -- --shots=DIR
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
	rpg.give_xp(14)
	for it in [["Banana", 2], ["Arrow", 3], ["Silver", 4], ["Small Health Potion", 1], ["Power Cell", 1],
			["Office Key", 1], ["Coach O'Connor's Key Ring", 1], ["Greyson's Note", 1]]:
		rpg.add_item(it[0], it[1])
	var bg := ColorRect.new()
	bg.color = Color(0.25, 0.2, 0.18)
	bg.size = Vector2(1024, 600)
	root.add_child(bg)
	var menu = load("res://scripts/ui/game_menu.gd").new()
	root.add_child(menu)
	var shots := [["party", func() -> void: pass],
		["member", func() -> void:
			menu._page = "joseph"
			menu._stat_index = 2
			menu._pending = {"atk": 1}
			menu._redraw()],
		["member_sanjeev", func() -> void:
			menu._page = "sanjeev"
			menu._pending = {}
			menu._stat_index = 0
			menu._redraw()],
		["member_ben", func() -> void:
			menu._page = "ben"
			menu._redraw()],
		["items", func() -> void:
			menu._page = ""
			menu._tab = 1
			menu._index = 3
			menu._redraw()]]
	for s in shots:
		s[1].call()
		await create_timer(0.4).timeout
		root.get_viewport().get_texture().get_image().save_png("%s/menu_%s.png" % [out, s[0]])
	menu.queue_free()
	bg.queue_free()
	var mm: Node = load("res://scenes/main_menu.tscn").instantiate()
	root.add_child(mm)
	await create_timer(0.5).timeout
	root.get_viewport().get_texture().get_image().save_png("%s/main_menu.png" % out)
	quit()
