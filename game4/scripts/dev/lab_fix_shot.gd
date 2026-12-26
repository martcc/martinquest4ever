extends SceneTree
## Dev only: the lab after the Mecha Kirti fight (sac_story.gd _lab_fix): the computer, the shutters, the vat,
## Kirtinator, Ghost COC, the tutorial fight with just Joseph, RIDE MODE, then the RC car following, the
## ladder line, and the elevator down to the 1st floor and back. A frame every 0.3 s.
##   godot --path game4 -s res://scripts/dev/lab_fix_shot.gd -- --shots=DIR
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


func _thing(id: String) -> Dictionary:
	for t in lvl.area["things"]:
		if t["id"] == id:
			return t
	return {}


## Snap every 0.3 s and tap through each line after a moment (and the battle's lesson boxes), until
## nothing's said for `quiet` s, or `done` says so.
func _run(quiet: float, cap := 900, done := Callable()) -> void:
	var talking := 0.0
	var still := 0.0
	var dt := float(OS.get_environment("LF_DT")) if OS.get_environment("LF_DT") != "" else 0.3
	for i in cap * int(round(0.3 / dt)):
		await create_timer(dt).timeout
		await _snap()
		if done.is_valid() and done.call():
			return
		var b: Node = null
		for c in lvl.get_children():
			if c is CanvasLayer and c.get_script() == lvl.BATTLE:
				b = c
		if lvl._talk_box._box.visible or b != null:
			still = 0.0
			talking += dt
			if talking >= 1.2:
				talking = 0.0
				_key(&"interact")
				_key(&"ui_accept")
		else:
			talking = 0.0
			still += dt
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
	for f in ["dorm3_hall/enter_scene", "lounge3/enter_scene", "lounge3/paper", "lounge3/lab", "lounge3/bots"]:
		rpg.set_flag(f)
	rpg.add_item("Power Cell", 2)
	game.change_scene(game.chapter_scene(), 0.1, -1.0)
	await create_timer(2.5).timeout
	lvl = current_scene
	lvl._enter_area("lounge3", 1750.0)
	await create_timer(1.5).timeout
	await _snap("_start")
	if OS.get_environment("LF_FROM") != "elevator":
		lvl._run_story("lab_fix", {})
		await _run(10.0)
	else:
		for f in ["lounge3/lab_fixed", "dorm/floor3_clear", "lounge3/kirtinator", "lounge3/kirti_ride"]:
			rpg.set_flag(f)
		lvl.make_rc_car()
	print("fixed ", rpg.has_flag("lounge3/lab_fixed"), " kirti ", rpg.kirti_on(), " ride ", rpg.has_flag("lounge3/kirti_ride"), " car ", lvl.rc_car != null)
	# walk left with the car following
	Input.action_press(&"move_left")
	for i in 8:
		await create_timer(0.3).timeout
		await _snap("_car")
	Input.action_release(&"move_left")
	await create_timer(0.6).timeout
	await _snap("_car")
	# the cells
	lvl.player.position.x = 240.0
	await create_timer(0.4).timeout
	lvl._use(_thing("console_cell"))
	await _run(1.5)
	print("cells ", rpg.items.get("Power Cell", 0))
	# out to the hall, the ladder, then the elevator
	lvl._enter_area("dorm3_hall", 4568.0)
	await create_timer(1.5).timeout
	lvl._use(_thing("ladder"))
	await _run(1.5)
	print("ladder asked ", rpg.has_flag("dorm3_hall/ladder_asked"), " area ", lvl.area_id if "area_id" in lvl else "?")
	lvl.player.position.x = 4700.0
	await create_timer(0.6).timeout
	lvl._use(_thing("elevator_ride"))
	await create_timer(0.8).timeout
	await _snap("_menu")
	_key(&"ui_accept")
	_key(&"interact")
	await _run(15.0, 900, func() -> bool: return lvl.area_id == "boys_lobby" and not lvl.player.scripted)
	for i in 6:
		await create_timer(0.3).timeout
		await _snap("_out")
	print("after ride ", lvl.area_id if "area_id" in lvl else "?")
	quit()
