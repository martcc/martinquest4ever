extends SceneTree
## Dev only: the ROLL PERCEPTION? box in Sanjeev's room (bed silver), then the roll. Shots go to /tmp/perc.
func _initialize() -> void:
	_go.call_deferred()
func _shot(name: String) -> void:
	DirAccess.make_dir_recursive_absolute("/tmp/perc")
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("/tmp/perc/%s.png" % name)
func _go() -> void:
	var game := root.get_node("Game")
	game.autopilot = true
	game.load_save_file("res://data/test_saves/gssm_rotunda_torch.cfg")
	var rpg := root.get_node("RPG")
	game.player_character = "joseph"
	game.change_scene(game.chapter_scene(), 0.1, -1.0)
	await create_timer(2.5).timeout
	var lvl = current_scene
	rpg.set_flag("white_room/enter_scene")
	lvl._enter_area("white_room", 880.0)
	await create_timer(1.5).timeout
	var t: Dictionary = {}
	for th: Dictionary in lvl.area["things"]:
		if th["id"] == "bed_silver": t = th
	lvl._tier_roll(t)
	await create_timer(0.8).timeout
	await _shot("ask")
	var ev := InputEventAction.new(); ev.action = &"confirm"; ev.pressed = true
	Input.parse_input_event(ev)
	await create_timer(0.3).timeout
	await _shot("roll_a")
	await create_timer(4.0).timeout
	await _shot("roll_b")
	await create_timer(3.0).timeout
	await _shot("roll_c")
	quit()
