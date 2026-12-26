extends SceneTree
## Dev only: the description boxes that were too small (TAB menu move page, battle SPECIAL aimed),
## saved as screenshots.   godot --path game4 -s res://scripts/dev/desc_fit_shot.gd -- --shots=/tmp/x

var out := "/tmp"


func _initialize() -> void:
	_go.call_deferred()


func _snap(name: String) -> void:
	await create_timer(0.5).timeout
	root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, name])


func _go() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			out = a.get_slice("=", 1)
	root.get_node("Game").autopilot = true
	var rpg: Node = root.get_node("RPG")
	rpg.clear()
	rpg.give_xp(40)
	for it: String in rpg.stats["items"]:
		var info: Dictionary = rpg.stats["items"][it]
		if info.has("spell"):
			rpg.learn_spell(it)
		rpg.add_item(it, 3)
	rpg.spells_prepared = rpg.known_spells("sanjeev").map(func(m: Dictionary) -> String: return String(m["name"]))
	# TAB menu: Sanjeev's moves, GRAVITY WELL
	var menu = load("res://scripts/ui/game_menu.gd").new()
	root.add_child(menu)
	await create_timer(0.3).timeout
	menu._page = "sanjeev"
	menu._focus = "moves"
	menu._on_moves = true
	var mv: Array = rpg.moves_of("sanjeev")
	for i in mv.size():
		if String(mv[i]["name"]).begins_with("GRAVITY"):
			menu._move_index = i
	menu._redraw()
	await _snap("menu_gravity")
	menu.queue_free()
	# a battle: Joseph wears the clicker, LECTURE aimed at the first bot
	rpg.equip("Diversity Day Slide Clicker", "joseph")
	var lv := GDScript.new()
	lv.source_code = "extends Node\nvar id := \"joseph\"\nvar player: Node\nfunc say_lines(_l) -> void:\n\tawait get_tree().process_frame\n"
	lv.reload()
	var level: Node = lv.new()
	level.player = lv.new()
	root.add_child(level)
	var sub := GDScript.new()
	sub.source_code = 'extends "res://scripts/battle/battle.gd"\nfunc _ready() -> void:\n\tlayer = 6\n\tdata = RPG.stats["battles"]["lab_bots"]\n\t_build()\n\t_setup()\n'
	sub.reload()
	var bt = sub.new()
	bt.level = level
	root.add_child(bt)
	await create_timer(1.0).timeout
	var c: Dictionary = bt.party[0]
	for p: Dictionary in bt.party:
		if p["id"] == "joseph":
			c = p
	bt._current = c
	bt._menu_trail.clear()
	bt._turn_menu_pick(c)
	await create_timer(0.2).timeout
	bt._index = 3
	bt._draw_menu()
	await _snap("battle_special_menu")
	var opt: Dictionary = bt._options[3]
	bt._picked.emit(2)
	await create_timer(0.2).timeout
	bt._menu_trail.clear()
	bt._menu_trail.append({"title": c["name"], "opts": [{"name": "ACTIONS"}, {"name": "ITEMS"}, {"name": "GUARD"}, opt], "index": 3})
	bt._do_special(c, opt)
	await _snap("battle_lecture_aim")
	quit()
