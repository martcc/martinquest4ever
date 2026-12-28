extends SceneTree
## Dev only: just the end of Chapter 1 (sac_story _courtyard_crater): from the gym into the courtyard,
## the dust, the crater, Martin and the crow, the title, the cut back and the regroup talk, then the main
## menu. Saves a frame every 0.1 s, taps through lines.
##   godot --path game4 -s res://scripts/dev/crater_shot.gd -- --shots=DIR [--after-title]
var out := "/tmp"
var lvl: Node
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
	root.get_viewport().get_texture().get_image().save_png("%s/c_%04d.png" % [out, n])
	n += 1


func _go() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			out = a.get_slice("=", 1)
	var game := root.get_node("Game")
	game.autopilot = true
	game.load_save_file("res://data/test_saves/gssm_free_roam.cfg")
	var rpg := root.get_node("RPG")
	for f in ["gym/fight", "gym/freed", "lounge3/kirti_ride", "gym/warden"]:
		rpg.set_flag(f)
	rpg.set_place("gym", 1700.0)
	game.change_scene(game.chapter_scene(), 0.1, -1.0)
	await create_timer(2.5).timeout
	lvl = current_scene
	lvl._begin()
	var st = lvl.SAC_STORY.new()
	st.level = lvl
	lvl.add_child(st)
	lvl._story = st
	st._courtyard_crater()
	var talking := 0.0
	var only_after := OS.get_cmdline_user_args().has("--after-title")
	# --after-title: no frames are drawn or saved until the cut to black after "Guys?" (much faster without a GPU)
	RenderingServer.render_loop_enabled = not only_after
	for i in 6000:
		await create_timer(0.1).timeout
		if only_after and not st.has_meta("chapter_title"):
			pass
		else:
			RenderingServer.render_loop_enabled = true
			await _snap()
		if not is_instance_valid(lvl) or current_scene != lvl:
			break
		if lvl._talk_box._box.visible:
			talking += 0.1
			if talking >= 1.0:
				talking = 0.0
				_tap()
		else:
			talking = 0.0
		if current_scene != lvl:
			break
	print("crater done, now in: ", current_scene.scene_file_path if current_scene else "(changing)")
	quit()
