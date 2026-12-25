extends SceneTree
## Dev only: the boys' dorm. The RA Keycard opens the glass door in the main office, through it into
## the elevator room, up the rubble to the 2nd floor hall. Saves screenshots along the way.
##   godot --path game4 -s res://scripts/dev/boys_dorm_shot.gd -- --shots=DIR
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
	rpg.add_item("RA Keycard", 1)
	lvl._enter_area("west_hall", 3220.0)
	await create_timer(1.5).timeout
	await _stand(3220.0)
	await _snap("dorm_01_window")
	await lvl._use(_thing("boys_window"))
	await create_timer(0.5).timeout
	print("boys_open ", rpg.has_flag("west_hall/boys_open"))
	await _snap("dorm_02_unlocked")
	await lvl._use(_thing("boys_door"))
	await create_timer(1.5).timeout
	print("area ", lvl.area["name"])
	await _snap("dorm_03_lobby_in")
	for x in [208.0, 1000.0]:
		await _stand(x)
		await _snap("dorm_04_lobby_%d" % int(x))
	await lvl._use(_thing("rubble"))
	await create_timer(1.5).timeout
	print("area ", lvl.area["name"])
	await _snap("dorm_05_hall2_in")
	for x in [944.0, 1488.0, 2400.0, 2964.0, 3500.0]:
		await _stand(x)
		await _snap("dorm_06_hall2_%d" % int(x))
	await _stand(944.0)
	await lvl._use(_thing("pickle_door"))
	await create_timer(1.5).timeout
	await _stand(600.0)
	await _snap("dorm_07_pickle_room")
	await lvl._use(_thing("door"))
	await create_timer(1.5).timeout
	await lvl._use(_thing("white_door"))
	await create_timer(1.5).timeout
	await _stand(600.0)
	await _snap("dorm_08_white_room")
	quit()
