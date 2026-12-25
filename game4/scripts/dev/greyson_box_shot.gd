extends SceneTree
## Dev only: Greyson's locked box opened with the Staff Key: the RA Keycard pop-up and the lines.
##   godot --path game4 -s res://scripts/dev/greyson_box_shot.gd -- --shots=DIR
var out := "/tmp"


func _initialize() -> void:
	_go.call_deferred()


func _snap(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, name])


func _tap() -> void:
	var e := InputEventAction.new()
	e.action = &"interact"
	e.pressed = true
	Input.parse_input_event(e)
	await create_timer(0.05).timeout
	var r := InputEventAction.new()
	r.action = &"interact"
	Input.parse_input_event(r)


func _go() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			out = a.get_slice("=", 1)
	var game := root.get_node("Game")
	game.autopilot = true            # never touch the real save
	game.load_save_file("res://data/test_saves/gssm_west_hall.cfg")
	game.change_scene(game.chapter_scene(), 0.1, -1.0)
	await create_timer(2.5).timeout
	var lvl := current_scene
	var rpg := root.get_node("RPG")
	rpg.add_item("Staff Key", 1)
	lvl._enter_area("side_office", 504.0)
	await create_timer(1.5).timeout
	var t: Dictionary = {}
	for th in lvl.area["things"]:
		if th["id"] == "lockbox":
			t = th
	lvl._run_story("greyson_lockbox", t)
	for i in 4:
		await create_timer(1.6).timeout
		await _snap("greyson_box_%02d" % i)
		await _tap()
	await create_timer(0.6).timeout
	await _tap()
	await create_timer(0.8).timeout
	await _snap("greyson_box_loot")
	print("Staff Key ", rpg.items.get("Staff Key", 0), "  RA Keycard ", rpg.items.get("RA Keycard", 0))
	lvl._run_story("greyson_lockbox", t)
	await create_timer(1.6).timeout
	await _snap("greyson_box_again")
	quit()
