extends SceneTree
## Dev only: the blue room after the mother goblin, filmed: Sanjeev calls up GHOST COC, with
## everyone walking to their marks first so the party and the ghost are all in frame.
##   godot --path game4 -s res://scripts/dev/ghost_coc_shot.gd -- --shots=DIR [--x=1850]
var out := "/tmp"
var start_x := 1850.0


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


func _go() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			out = a.get_slice("=", 1)
		if a.begins_with("--x="):
			start_x = float(a.get_slice("=", 1))
	var game := root.get_node("Game")
	game.autopilot = true            # never touch the real save
	game.load_save_file("res://data/test_saves/gssm_west_hall.cfg")
	var rpg := root.get_node("RPG")
	rpg.set_flag("goblins/away_sanjeev")
	rpg.set_flag("dirt_tunnel/thief")
	rpg.set_flag("blue_room/ambush")
	rpg.set_flag("goblins/rescued")
	game.change_scene(game.chapter_scene(), 0.1, -1.0)
	await create_timer(2.5).timeout
	var lvl := current_scene
	lvl._enter_area("blue_room", start_x)
	await create_timer(1.0).timeout
	if lvl._story == null:
		lvl._story = lvl.SAC_STORY.new()
		lvl._story.level = lvl
		lvl.add_child(lvl._story)
	lvl._begin()
	lvl._story._hold(true)
	lvl._story._after_mother()
	var i := 0
	var t := 0.0
	while i < 150:
		await create_timer(0.2).timeout
		t += 0.2
		await RenderingServer.frame_post_draw
		root.get_viewport().get_texture().get_image().save_jpg("%s/f_%03d.jpg" % [out, i], 0.8)
		i += 1
		if fmod(t, 1.2) < 0.21:
			_tap()
	quit()
