extends SceneTree
## Dev only: talks to Kevius over and over (random picks) and prints frame time and node/object
## counts, to catch leaks or spikes.   godot --path game4 -s res://scripts/dev/kevius_profile.gd -- [--rounds=N]
var lvl
var talking := false

func _initialize() -> void:
	_go.call_deferred()


func _press(action: StringName) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = true
	Input.parse_input_event(e)
	await process_frame
	var r := InputEventAction.new()
	r.action = action
	r.pressed = false
	Input.parse_input_event(r)


func _go() -> void:
	var rounds := 20
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--rounds="):
			rounds = int(a.get_slice("=", 1))
	var game := root.get_node("Game")
	game.autopilot = true
	var RPG = root.get_node("RPG")
	game.load_save_file("res://data/test_saves/gssm_free_roam.cfg")
	game.change_scene(game.chapter_scene(), 0.1, -1.0)
	await create_timer(2.5).timeout
	lvl = current_scene
	RPG.set_flag("gym/mabel_met")
	lvl._enter_area("gym", 560.0)
	await create_timer(1.5).timeout
	if lvl._story == null:
		lvl._story = lvl.SAC_STORY.new()
		lvl._story.level = lvl
		lvl.add_child(lvl._story)
	_stat("start")
	_presser()
	_ticker()
	var t0 := Time.get_ticks_msec()
	for r in rounds:
		# forget the talk so the whole tree is open again (but don't start the fight)
		for f in root.get_node("RPG").flags.keys():
			if String(f).begins_with("talk/kevius"):
				root.get_node("RPG").flags.erase(f)
		talking = true
		var ev: String = await lvl._story._bin_talk("kevius", "kevius_bin", 1)
		talking = false
		_stat("round %d ev=%s" % [r, ev])
	quit()


var _worst := 0.0
func _presser() -> void:
	while true:
		await create_timer(0.12).timeout
		if talking:
			if randf() < 0.4:
				await _press(&"ui_down")
			else:
				await _press(&"interact")


func _stat(tag: String) -> void:
	print("%s | fps %d proc %.2fms phys %.2fms | objects %d nodes %d orphans %d | mem %.1fMB | resources %d" % [tag,
		Performance.get_monitor(Performance.TIME_FPS),
		Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
		Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
		Performance.get_monitor(Performance.OBJECT_COUNT),
		Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
		Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT),
		Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
		Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)])


func _ticker() -> void:
	while true:
		await create_timer(0.5).timeout
		_stat("  tick")
