extends SceneTree
## Dev only: Joseph + Kirtinator as one fighter (one card, one POWER bar), saved as screenshots:
## the battle band, Joseph's MAGIC (ROCKET PUNCH's new icon, POWER costs), a Power Cell into him, and the
## TAB menu (party list, Joseph's page).
##   godot --path game4 -s res://scripts/dev/kirti_merge_shot.gd -- --shots=/tmp/x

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
	rpg.set_flag(rpg.KIRTI_FLAG)
	rpg.add_item("Power Cell", 2)
	rpg.add_item("Banana", 2)
	rpg.set_kirti_power(5)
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
	var jo: Dictionary = bt._member("joseph")
	bt._current = jo
	bt._show_band = true
	bt._say("ROUND 1")
	await _snap("km_1_band")
	# root menu
	bt._menu_trail.clear()
	bt._turn_menu_pick(jo)
	await create_timer(0.2).timeout
	await _snap("km_2_root")
	# ACTIONS > MAGIC, on ROCKET PUNCH; then on VISOR LASER (5 POWER left: 4 is fine)
	bt._picked.emit(0)
	await create_timer(0.2).timeout
	bt._picked.emit(1)
	await create_timer(0.2).timeout
	for i in bt._options.size():
		if String(bt._options[i]["name"]) == "ROCKET PUNCH":
			bt._index = i
	bt._draw_menu()
	await _snap("km_3_magic_rocket")
	bt._picked.emit(-1)
	await create_timer(0.2).timeout
	bt._picked.emit(0)
	await create_timer(0.2).timeout
	await _snap("km_4_physical")
	bt._picked.emit(-1)
	await create_timer(0.2).timeout
	bt._picked.emit(-1)
	await create_timer(0.2).timeout
	# the lesson frame on the POWER bar
	bt._choosing = ""
	bt._hud_frames = ["power"]
	await _snap("km_5_power_frame")
	bt._hud_frames = []
	# a Power Cell into him: 5 -> 11
	bt._do_party_action(jo, {"kind": "item", "item": "Power Cell", "name": "POWER CELL"}, jo)
	await create_timer(0.6).timeout
	await _snap("km_6_cell")
	print("power after cell ", rpg.kirti_power())
	bt.queue_free()
	await create_timer(0.3).timeout
	# TAB menu
	var menu = load("res://scripts/ui/game_menu.gd").new()
	root.add_child(menu)
	await create_timer(0.3).timeout
	menu._redraw()
	await _snap("km_7_menu_party")
	menu._page = "joseph"
	menu._focus = "moves"
	menu._on_moves = true
	var mv: Array = rpg.moves_of("joseph")
	for i in mv.size():
		if String(mv[i]["name"]) == "ROCKET PUNCH":
			menu._move_index = i
	menu._redraw()
	await _snap("km_8_menu_joseph")
	quit()
