extends SceneTree
## Dev only: out of the boys' dorm with Kirtinator riding along, the security door still shut
## (sac_story.gd _kirti_hack): his offer, the walk to the door, the wire, the hack, 0001, then the
## PIN pad typed by hand with 0001. KH_TRIED=1 starts with the keypad already tried (no 0000 bit).
##   godot --path game4 -s res://scripts/dev/kirti_hack_shot.gd -- --shots=DIR
var out := "/tmp"
var lvl: Node
var n := 0


func _initialize() -> void:
	_go.call_deferred()


func _key(action: StringName) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = true
	Input.parse_input_event(e)
	await create_timer(0.05).timeout
	var r := InputEventAction.new()
	r.action = action
	Input.parse_input_event(r)


func _snap(tag := "") -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("%s/f_%04d%s.png" % [out, n, tag])
	n += 1


func _run(quiet: float, cap := 600, done := Callable()) -> void:
	var talking := 0.0
	var still := 0.0
	for i in cap:
		await create_timer(0.2).timeout
		await _snap()
		if done.is_valid() and done.call():
			return
		if lvl._talk_box._box.visible:
			still = 0.0
			talking += 0.2
			if talking >= 1.0:
				talking = 0.0
				_key(&"interact")
		else:
			talking = 0.0
			still += 0.2
			if still >= quiet:
				return


func _go() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			out = a.get_slice("=", 1)
	var game := root.get_node("Game")
	game.autopilot = true
	game.load_save_file("res://data/test_saves/gssm_rotunda_torch.cfg")
	var rpg := root.get_node("RPG")
	game.player_character = "joseph"
	for f in ["west_hall/boys_open", "west_hall/dark_talk", "west_hall/vishnu_seen", "west_hall/vishnu_done",
			"west_hall/pile_talk", "lounge3/lab_fixed", "dorm/floor3_clear", "lounge3/kirtinator", "lounge3/kirti_ride"]:
		rpg.set_flag(f)
	if OS.get_environment("KH_TRIED") == "1":
		rpg.set_flag("west_hall/security_tried")
	game.change_scene(game.chapter_scene(), 0.1, -1.0)
	await create_timer(2.5).timeout
	lvl = current_scene
	lvl._enter_area("west_hall", 3476.0)
	await create_timer(1.5).timeout
	print("car ", lvl.rc_car != null)
	await _snap("_start")
	Input.action_press(&"move_right")
	await create_timer(0.15).timeout
	Input.action_release(&"move_right")
	await _run(60.0, 600, func() -> bool: return rpg.has_flag("west_hall/security_open") and not lvl.player.scripted)
	print("open ", rpg.has_flag("west_hall/security_open"), " hack ", rpg.has_flag("west_hall/kirti_hack"))
	for i in 5:
		Input.action_press(&"move_left")
		await create_timer(0.3).timeout
		await _snap("_after")
	Input.action_release(&"move_left")
	# the PIN pad by hand, 0001 (a fresh door)
	rpg.clear_flag("west_hall/security_open")
	lvl.refresh_decals()
	lvl._build_marks()
	lvl.player.position.x = 4490.0
	await create_timer(0.5).timeout
	for t in lvl.area["things"]:
		if t["id"] == "security_keypad":
			lvl._use(t)
	await create_timer(0.8).timeout
	for d in "0001":
		var e := InputEventKey.new()
		e.keycode = KEY_0 + int(d)
		e.pressed = true
		root.push_input(e)
		await create_timer(0.1).timeout
		var r := e.duplicate()
		r.pressed = false
		root.push_input(r)
		await create_timer(0.2).timeout
		await _snap("_pad")
	await _run(2.0)
	print("open again ", rpg.has_flag("west_hall/security_open"))
	quit()
