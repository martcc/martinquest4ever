extends SceneTree
## Dev only: the TAB menu in the NIGHT SHIFT look, every screen, over a world screenshot.
##   godot --path game4 -s res://scripts/dev/night_menu_shot.gd -- --shots=DIR [--bg=world.png]

var out_dir := "/tmp"


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	out_dir = "/tmp"
	var bg := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			out_dir = a.get_slice("=", 1)
		elif a.begins_with("--bg="):
			bg = a.get_slice("=", 1)
	if bg != "":
		var l := CanvasLayer.new()
		var tr := TextureRect.new()
		tr.texture = ImageTexture.create_from_image(Image.load_from_file(bg))
		tr.size = Vector2(1024, 600)
		l.add_child(tr)
		root.add_child(l)
	var rpg: Node = root.get_node("RPG")
	rpg.clear()
	rpg.area = "gym"
	rpg.give_xp(10)
	rpg.silver = 4
	for it in [["Banana", 2], ["Small Health Potion", 3], ["Power Cell", 1], ["Arrow", 3], ["Shiny Silver Whistle", 1], ["Office Key", 1], ["Greyson's Note", 1]]:
		rpg.add_item(it[0], it[1])
	var menu = load("res://scripts/ui/game_menu.gd").new()
	root.add_child(menu)
	await _shot(menu, "1_party")
	menu._page = "joseph"
	menu._upgrade_on = false
	menu._stat_index = 2
	await _shot(menu, "2_member")
	menu._upgrade_on = true
	menu._pending = {"atk": 1}
	menu._stat_index = 2
	await _shot(menu, "3_levelup")
	menu._page = "ben"
	menu._pending = {}
	menu._stat_index = 0
	await _shot(menu, "4_ben")
	menu._page = ""
	menu._tab = 1
	menu._index = 1
	await _shot(menu, "5_items")
	quit()


func _shot(menu: Node, name: String) -> void:
	menu._redraw()
	await create_timer(0.35).timeout
	root.get_viewport().get_texture().get_image().save_png("%s/menu_%s.png" % [out_dir, name])
