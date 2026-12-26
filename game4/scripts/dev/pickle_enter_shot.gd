extends SceneTree
## Dev only: Dera's room, the first time in (sac_story.gd _pickle_enter). Walks in from the 2nd floor
## hall, taps through every line and saves a frame every 0.25 s until the fight is on.
##   godot --path game4 -s res://scripts/dev/pickle_enter_shot.gd -- --shots=DIR [--as=joseph|ben|sanjeev]
var out := "/tmp"
var lvl: Node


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
	var who := "sanjeev"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			out = a.get_slice("=", 1)
		if a.begins_with("--as="):
			who = a.get_slice("=", 1)
	var game := root.get_node("Game")
	game.autopilot = true            # never touch the real save
	game.load_save_file("res://data/test_saves/gssm_rotunda_torch.cfg")
	var rpg := root.get_node("RPG")
	game.player_character = who
	game.change_scene(game.chapter_scene(), 0.1, -1.0)
	await create_timer(2.5).timeout
	lvl = current_scene
	rpg.set_flag("dorm2_hall/enter_scene")
	lvl._enter_area("dorm2_hall", 944.0)
	await create_timer(1.0).timeout
	var door: Dictionary = {}
	for t in lvl.area["things"]:
		if t["id"] == "pickle_door":
			door = t
	lvl._use(door)
	var n := 0
	var talking := 0.0
	while n < 900:
		await create_timer(0.25).timeout
		await RenderingServer.frame_post_draw
		root.get_viewport().get_texture().get_image().save_png("%s/f_%04d.png" % [out, n])
		n += 1
		if lvl._talk_box._box.visible:
			talking += 0.25
			if talking >= 1.5:
				talking = 0.0
				_tap()
		else:
			talking = 0.0
		var in_battle := false
		for c in lvl.get_children():
			if "battle_id" in c:
				in_battle = true
		if in_battle:
			for k in 12:
				await create_timer(0.25).timeout
				await RenderingServer.frame_post_draw
				root.get_viewport().get_texture().get_image().save_png("%s/f_%04d.png" % [out, n])
				n += 1
			break
	print("frames ", n, " dera_here ", rpg.has_flag("pickle_room/dera_here"))
	quit()
