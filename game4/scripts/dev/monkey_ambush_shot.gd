extends SceneTree
## Dev only: Dr. Monkey's banana-pile ambush. Takes three bananas (rumble, bigger rumble, she jumps out,
## bangs her chest, rushes in) and shoots it, then her fight in the middle spot.
##   godot --path game4 -s res://scripts/dev/monkey_ambush_shot.gd -- --shots=DIR
func _initialize() -> void:
	_go.call_deferred()


func _shot(out: String, name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, name])


func _press() -> void:
	var e := InputEventAction.new()
	e.action = &"interact"
	e.pressed = true
	Input.parse_input_event(e)
	await create_timer(0.05).timeout
	var r := InputEventAction.new()
	r.action = &"interact"
	r.pressed = false
	Input.parse_input_event(r)


func _go() -> void:
	var out := "/tmp"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			out = a.get_slice("=", 1)
	var game := root.get_node("Game")
	game.autopilot = true            # never touch the real save
	game.load_save_file("res://data/test_saves/gssm_west_hall.cfg")
	game.change_scene(game.chapter_scene(), 0.1, -1.0)
	await create_timer(2.5).timeout
	var lvl := current_scene
	lvl._enter_area("monkey_jungle", 1650.0)
	await create_timer(1.2).timeout
	var t: Dictionary = {}
	for th: Dictionary in lvl.area["things"]:
		if th["id"] == "bananas":
			t = th
	await _shot(out, "ambush_0_before")
	for k in 3:
		lvl._use(t)
		await create_timer(0.35).timeout
		await _shot(out, "ambush_%d_rumble" % (k + 1))
		# skip the lines
		while lvl.busy and k < 2:
			await _press()
			await create_timer(0.3).timeout
	# the third: lines, then the jump
	for i in 40:
		await _press()
		await create_timer(0.1).timeout
		if i % 3 == 0:
			await _shot(out, "ambush_jump_%02d" % i)
	await create_timer(1.0).timeout
	await _shot(out, "ambush_battle")
	quit()
