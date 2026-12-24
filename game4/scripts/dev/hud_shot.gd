extends SceneTree
## Dev only: starts the gym fight and screenshots the battle HUD in each of its states.
##   godot --path game4 -s res://scripts/dev/hud_shot.gd -- --shots=DIR

var out := "/tmp"
var bt


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			out = a.get_slice("=", 1)
	root.get_node("Game").autopilot = true
	var rpg: Node = root.get_node("RPG")
	rpg.clear()
	rpg.add_item("Banana", 2)
	rpg.add_item("Small Health Potion", 3)
	rpg.add_item("Power Cell", 1)
	var lv := GDScript.new()
	lv.source_code = "extends Node\nvar id := \"joseph\"\nvar player: Node\nfunc say_lines(_l) -> void:\n\tawait get_tree().process_frame\n"
	lv.reload()
	var level: Node = lv.new()
	level.player = lv.new()
	root.add_child(level)
	var sub := GDScript.new()
	sub.source_code = 'extends "res://scripts/battle/battle.gd"\nfunc _ready() -> void:\n\tlayer = 6\n\tdata = RPG.stats["battles"]["gym"]\n\t_build()\n\t_setup()\n'
	sub.reload()
	bt = sub.new()
	bt.level = level
	root.add_child(bt)
	await create_timer(0.4).timeout
	var i := 0
	for c in bt.party:
		c["hp"] = int(c["max"] * [0.85, 0.6, 1.0][i])
		c["stamina"] = maxi(0, int(c["sta_max"]) - [0, 2, 2][i])
		i += 1
	var jo: Dictionary = bt._member("joseph")
	var coach: Dictionary = bt.enemies[0]
	bt.round_no = 1
	# 1. idle
	bt._current = jo
	bt._say("ROUND 1")
	await _shot("1_idle")
	# 2. root menu
	var root_opts := [{"name": "ACTIONS", "desc": "Fight."}, {"name": "ITEMS", "desc": "Use something."}, {"name": "GUARD", "kind": "guard", "desc": "Brace."}]
	bt._say("JOSEPH: WHAT WILL YOU DO?")
	bt._choose_option("JOSEPH", root_opts, false)
	await _shot("2_root")
	bt._picked.emit(0)
	await process_frame
	# 3. ACTIONS > PHYSICAL
	var kinds := [{"name": "PHYSICAL", "desc": "Hits."}, {"name": "MAGIC", "desc": "Spells."}]
	bt._menu_trail.append({"title": "ACTIONS", "opts": kinds, "index": 0})
	bt._moves_menu(jo, "physical")
	await process_frame
	bt._index = 1
	bt._draw_menu()
	await _shot("3_moves")
	# 4. pick GLIZZY BASH: aim at Coach (guarding)
	coach["guard"] = true
	bt._picked.emit(1)
	await process_frame
	bt._index = bt._targets.find(coach)
	bt._place_arrow()
	await _shot("4_aim")
	# 4b. an overkill hit: the drain must stop at the bar's left end
	var low: Dictionary = bt.enemies[bt.enemies.size() - 1]
	var low_hp: int = low["hp"]
	low["hp"] = 2
	bt._index = bt._targets.find(low)
	bt._place_arrow()
	await _shot("4b_overkill")
	low["hp"] = low_hp
	bt._picked.emit(-1)
	await process_frame
	bt._picked.emit(-1)
	await process_frame
	# 5. enemy turn
	bt._choosing = ""
	bt._current = coach
	bt._say("COACH O'CONNOR uses DODGEBALL!")
	bt._enemy_aim = {"atk": coach["attacks"][0], "t": bt._member("ben"), "dmg": 3}
	await _shot("5_enemy")
	# 6. items menu
	bt._enemy_aim = {}
	bt._current = jo
	bt._menu_trail.clear()
	bt._menu_trail.append({"title": "JOSEPH", "opts": root_opts, "index": 1})
	bt._items_menu(jo)
	await _shot("6_items")
	# 7. the turn-order lesson frame
	bt._picked.emit(-1)
	await process_frame
	bt._choosing = ""
	bt._say("")
	bt._hud_frames = ["badges"]
	await _shot("7_lesson")
	bt._hud_frames = []
	# 7b. Ben's ACTIONS: no spells, so MAGIC is grayed out
	var ben: Dictionary = bt._member("ben")
	bt._current = ben
	bt._menu_trail.clear()
	bt._turn_menu_pick(ben)
	await process_frame
	bt._picked.emit(0)
	await process_frame
	bt._index = 1
	bt._draw_menu()
	await _shot("7b_ben_magic")
	bt._picked.emit(1)
	await process_frame
	await _shot("7c_ben_magic_picked")
	bt._picked.emit(-1)
	await process_frame
	bt._picked.emit(-1)
	await process_frame
	bt._choosing = ""
	# 7d. Coach's stat lesson: the three charts with the MAGIC tab previewed under his line
	bt._current = jo
	var tb: CanvasLayer = load("res://scripts/ui/talk_box.gd").new()
	tb.layer = 20
	root.add_child(tb)
	await process_frame
	tb.say("COACH O'CONNOR", Color(0.9, 0.75, 0.3), "At 0 INT there's no boost, and every point you upgrade adds 10% more damage.", 1.0, "coach")
	bt._show_charts(true)
	bt._set_highlight("blue:int+magic")
	await create_timer(2.5).timeout
	await _shot("7d_charts_lesson")
	bt._show_charts(false)
	bt._set_highlight("")
	tb.queue_free()
	# 8. victory
	# (autopilot stays on: the victory screen would close itself, so it waits on create_timer instead)
	bt._victory_screen([["Silver", 2, ""], ["Banana", 1, ""], ["Arrow", 1, "(recovered)"]])
	await create_timer(1.1).timeout
	await _shot("8_victory")
	quit()


func _shot(name: String) -> void:
	await create_timer(0.3).timeout
	await process_frame
	root.get_viewport().get_texture().get_image().save_png("%s/hud_%s.png" % [out, name])
