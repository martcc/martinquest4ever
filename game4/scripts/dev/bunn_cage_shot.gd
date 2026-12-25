extends SceneTree
## Dev only: bedtime at Mrs. Bunn's, the first time: Sanjeev gets sent to the cage, runs to it and
## crawls in, the bars close over him. Frames every 0.25 s (interact pressed to get the lines through).
##   godot --path game4 -s res://scripts/dev/bunn_cage_shot.gd -- --shots=DIR
var out := "/tmp"
var _filming := false


func _initialize() -> void:
	_go.call_deferred()


func _film() -> void:
	_filming = true
	var i := 0
	while _filming:
		await RenderingServer.frame_post_draw
		root.get_viewport().get_texture().get_image().save_png("%s/cage_%03d.png" % [out, i])
		i += 1
		await create_timer(0.25).timeout


func _tapper() -> void:
	while _filming:
		await create_timer(1.2).timeout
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
	lvl._enter_area("bunn_room", 372.0)
	await create_timer(1.5).timeout
	root.get_node("RPG").clear_flag("bunn_room/caged")
	var t: Dictionary = {}
	for th: Dictionary in lvl.area["things"]:
		if th.has("inn_sleep"):
			t = th
	_film()
	_tapper()
	await lvl._run_story(String(t["inn_story"]), t)
	await create_timer(1.0).timeout
	_filming = false
	print("bars up: ", lvl.inn_props.size())
	await create_timer(0.5).timeout
	quit()
