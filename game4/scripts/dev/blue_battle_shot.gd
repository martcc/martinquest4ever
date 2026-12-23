extends SceneTree
## Dev only: screenshots of the blue battle menus over the gym fight.
##   godot --path game4 -s res://scripts/dev/blue_battle_shot.gd -- --shots=DIR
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
	rpg.add_item("Banana", 2)
	rpg.add_item("Silver", 4)
	var lv := GDScript.new()
	lv.source_code = "extends Node\nvar id := \"joseph\"\nvar player: Node\n"
	lv.reload()
	var level: Node = lv.new()
	level.player = lv.new()
	var sub := GDScript.new()
	sub.source_code = 'extends "res://scripts/battle/battle.gd"\nfunc _ready() -> void:\n\tlayer = 6\n\tdata = RPG.stats["battles"]["gym"]\n\t_build()\n\t_setup()\n'
	sub.reload()
	var bt = sub.new()
	bt.level = level
	root.add_child(bt)
	await create_timer(0.3).timeout
	var i := 0
	for c in bt.party:
		c["hp"] = [5, 3, 6][i]
		c["stamina"] = [2, 2, 4][i]
		i += 1
	var jo: Dictionary = bt.party[2]
	bt._add_effect(jo, "strength", "explosion", 3, {"mult_bonus": 0.1, "label": "STRENGTH BLESSING"})
	bt.party[1]["guard"] = true
	bt._current = bt.enemies[0]
	bt._turn_label.text = "ROUND 1  -  #4 COACH O'CONNOR"
	bt._say("COACH O'CONNOR WINDS UP A DODGEBALL!")
	bt._refresh()
	await _shot(out, "enemy_turn")
	bt._current = jo
	bt._turn_label.text = "ROUND 1  -  #3 JOSEPH'S TURN"
	bt._turn_portrait.set_who("joseph")
	bt._turn_name.text = jo["name"]
	bt._show_turn_box(true)
	bt._refresh()
	bt._turn_menu_pick(jo)
	await _shot(out, "turn_root")
	bt._picked.emit(0)        # ACTIONS
	await process_frame
	bt._picked.emit(0)        # PHYSICAL
	await process_frame
	bt._index = 1
	bt._draw_menu()
	await _shot(out, "turn_moves")
	bt._picked.emit(1)        # GLIZZY BASH -> aim
	await process_frame
	await _shot(out, "turn_target")
	quit()


func _shot(out: String, name: String) -> void:
	await create_timer(0.4).timeout
	root.get_viewport().get_texture().get_image().save_png("%s/battle_%s.png" % [out, name])
