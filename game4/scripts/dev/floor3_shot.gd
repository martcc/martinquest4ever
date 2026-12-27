extends SceneTree
## Dev only: the 3rd floor as Martin laid it out. Up the ladder from Sanjeev's room out of the hole in the
## hall floor, along the hall (Martin's door, the rubbled doors, the lounge, the elevator), through the
## right edge onto the girls' side, into the empty room and the paper on the desk.
##   godot --path game4 -s res://scripts/dev/floor3_shot.gd -- --shots=DIR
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
	push_error("no thing '%s' in %s" % [id, lvl.area_id])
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
	rpg.set_flag("white_room/ladder_down")
	rpg.set_flag("white_room/enter_scene")
	lvl._enter_area("white_room", 1072.0)
	await create_timer(1.5).timeout
	lvl._use(_thing("ladder"))
	await create_timer(1.6)
	for i in 4:
		await create_timer(0.35).timeout
		await _snap("f3_01_climb_%d" % i)
	await create_timer(2.0).timeout
	print("area ", lvl.area["name"], " x ", lvl.player.position.x)
	await _snap("f3_02_up")
	for x in [300.0, 520.0, 1820.0, 3020.0, 4152.0, 4848.0]:
		await _stand(x)
		print("x ", x, " -> ", lvl.player.position.x)
		await _snap("f3_03_hall_%d" % int(x))
	await _stand(5120.0)   # the right edge (girls_edge) takes you onto the girls' side
	await lvl._use(_thing("girls_edge"))
	await create_timer(1.5).timeout
	print("area ", lvl.area_id, " x ", lvl.player.position.x)
	await _snap("f3_035_girls_in")
	await _stand(600.0)
	await _snap("f3_036_girls_door")
	await _stand(820.0)
	print("girls walk_max -> ", lvl.player.position.x)
	await _stand(600.0)
	await lvl._use(_thing("girls_door"))
	await create_timer(1.5).timeout
	print("area ", lvl.area["name"])
	await _snap("f3_04_room_in")
	await _stand(1000.0)
	await _snap("f3_05_room_desk")
	lvl._use(_thing("paper"))
	await create_timer(3.0).timeout
	await _snap("f3_06_paper")
	await create_timer(4.0).timeout
	await _stand(170.0)
	await lvl._use(_thing("door"))
	await create_timer(1.5).timeout
	print("back in ", lvl.area_id, " x ", lvl.player.position.x)
	await lvl._use(_thing("hall_edge"))
	await create_timer(1.5).timeout
	print("back in ", lvl.area_id, " x ", lvl.player.position.x)
	await _snap("f3_065_back")
	lvl._enter_area("dorm3_hall", 520.0)
	await create_timer(1.0).timeout
	await lvl._use(_thing("martin_door"))
	await create_timer(1.5).timeout
	print("area ", lvl.area["name"])
	await _snap("f3_07_martin")
	lvl._enter_area("dorm3_hall", 4568.0)
	await create_timer(1.0).timeout
	await lvl._use(_thing("ladder"))
	await create_timer(1.5).timeout
	print("area ", lvl.area["name"])
	quit()
