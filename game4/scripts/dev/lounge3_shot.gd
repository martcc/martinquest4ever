extends SceneTree
## Dev only: the 3rd floor lounge. Through the hall's double doors, along the lounge to the printer and
## back out; then a still of the Mecha Kirti test fight over the lounge background.
##   godot --path game4 -s res://scripts/dev/lounge3_shot.gd -- --shots=DIR
var out := "/tmp"
var lvl: Node


func _initialize() -> void:
	_go.call_deferred()


func _snap(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, name])


func _thing(id: String) -> Dictionary:
	for t in lvl.area["things"]:
		if t["id"] == id:
			return t
	return {}


func _stand(x: float) -> void:
	lvl.player.position.x = x
	for f in lvl.followers:
		f.snap()
	await create_timer(1.0).timeout


func _go() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			out = a.get_slice("=", 1)
	var game := root.get_node("Game")
	game.autopilot = true            # never touch the real save
	game.load_save_file("res://data/test_saves/gssm_rotunda_torch.cfg")
	game.change_scene(game.chapter_scene(), 0.1, -1.0)
	await create_timer(2.5).timeout
	lvl = current_scene
	var rpg := root.get_node("RPG")
	rpg.set_flag("dorm3_hall/enter_scene")
	rpg.set_flag("lounge3/enter_scene")
	lvl._enter_area("dorm3_hall", 4152.0)
	await create_timer(1.5).timeout
	await _snap("l3_00_doors")
	await lvl._use(_thing("lounge"))
	await create_timer(1.5).timeout
	print("area ", lvl.area_id, " x ", lvl.player.position.x)
	await _snap("l3_01_in")
	for x in [700.0, 1200.0, 1668.0, 1900.0]:
		await _stand(x)
		print("x ", x, " -> ", lvl.player.position.x)
		await _snap("l3_02_%d" % int(x))
	await _stand(1652.0)
	lvl._use(_thing("paper"))
	await create_timer(1.5).timeout
	await _snap("l3_03_printer")
	await create_timer(4.0).timeout
	root.get_node("RPG").set_flag("lounge3/paper")   # what taking it sets (loot: area/id), past the lines
	lvl.refresh_decals()
	await create_timer(0.5).timeout
	await _snap("l3_035_paper_taken")
	await _stand(960.0)
	await lvl._use(_thing("door"))
	await create_timer(1.5).timeout
	print("back in ", lvl.area_id, " x ", lvl.player.position.x)
	await _snap("l3_04_back")
	var lv := GDScript.new()
	lv.source_code = "extends Node\nvar id := \"joseph\"\nvar player: Node\n"
	lv.reload()
	var level: Node = lv.new()
	level.player = lv.new()
	var sub := GDScript.new()
	sub.source_code = 'extends "res://scripts/battle/battle.gd"\nfunc _ready() -> void:\n\tlayer = 6\n\tdata = RPG.stats["battles"]["mecha_kirti_test"]\n\t_build()\n\t_setup()\n'
	sub.reload()
	var bt = sub.new()
	bt.level = level
	root.add_child(bt)
	await create_timer(1.5).timeout
	await _snap("l3_05_fight")
	quit()
