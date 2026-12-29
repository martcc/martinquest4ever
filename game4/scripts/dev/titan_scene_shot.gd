extends SceneTree
## Dev only: the hot girl and Titan in the Goodwill (goodwill_story.gd _titan). Starts inside with
## Dr. Lightbulb already gone, walks right into the trigger, taps through the lines and saves a frame
## every 0.2 s until the Titan fight starts.
##   godot --path game4 -s res://scripts/dev/titan_scene_shot.gd -- --shots=DIR
var out := "/tmp"
var n := 0


func _initialize() -> void:
	_go.call_deferred()


func _tap() -> void:
	var e := InputEventAction.new()
	e.action = &"interact"
	e.pressed = true
	Input.parse_input_event(e)
	await create_timer(0.05).timeout
	var r := InputEventAction.new()
	r.action = &"interact"
	Input.parse_input_event(r)


func _snap() -> void:
	await RenderingServer.frame_post_draw
	if n % 2 == 0:
		root.get_viewport().get_texture().get_image().save_png("%s/t_%04d.png" % [out, n / 2])
	n += 1


func _go() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			out = a.get_slice("=", 1)
	var game := root.get_node("Game")
	var rpg := root.get_node("RPG")
	game.autopilot = true
	game.load_save_file("res://data/test_saves/goodwill.cfg")
	for f in ["goodwill/arrived", "goodwill/lightbulb_met", "goodwill/evie_caged", "goodwill/lightbulb_gone"]:
		rpg.set_flag(f)
	game.change_scene(game.chapter_scene(), 0.0, -1.0)
	await create_timer(0.8).timeout
	var lvl: Node = current_scene
	lvl.go_to("goodwill_inside", "front_door")
	await create_timer(1.5).timeout
	lvl.player.position.x = 1300.0
	for f in lvl.followers:
		f.snap()
	await create_timer(0.3).timeout
	Input.action_press(&"move_right")
	for i in 200:
		await create_timer(0.1).timeout
		await _snap()
		if lvl.busy and rpg.has_flag("goodwill/titan_met"):
			break
		if lvl._talk_box._box.visible and lvl._talk_box.is_open:
			_tap()
	Input.action_release(&"move_right")
	var talking := 0.0
	for i in 400:
		await create_timer(0.1).timeout
		await _snap()
		if lvl.get_node_or_null("Battle") != null or lvl.find_children("*", "", false).any(func(c): return c.get_script() != null and String(c.get_script().resource_path).ends_with("battle.gd")):
			break
		if lvl._talk_box._box.visible and lvl._talk_box.is_open:
			talking += 0.1
			if talking >= 1.0:
				talking = 0.0
				_tap()
		else:
			talking = 0.0
	# into the fight: keep tapping through its lines (autopilot plays the turns)
	for i in 300:
		await create_timer(0.2).timeout
		await _snap()
		if i % 3 == 0:
			_tap()   # through the lines, and picks the first move and target on each turn
	print("titan_met ", rpg.has_flag("goodwill/titan_met"))
	quit()
