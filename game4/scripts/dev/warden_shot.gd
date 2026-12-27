extends SceneTree
## Dev only: the gym after the lab (lounge3/kirti_ride): talk to Mabel, the party's talk with her and
## Kevius, Memory Unlock, time stops and the Warden cuts them down (sac_story _warden). Saves a frame every 0.1 s and
## taps through each line after a moment.
##   godot --path game4 -s res://scripts/dev/warden_shot.gd -- --shots=DIR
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
	root.get_viewport().get_texture().get_image().save_png("%s/w_%04d.png" % [out, n])
	n += 1


func _go() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			out = a.get_slice("=", 1)
	var game := root.get_node("Game")
	game.autopilot = true
	game.load_save_file("res://data/test_saves/gssm_free_roam.cfg")
	var rpg := root.get_node("RPG")
	for f in ["gym/fight", "gym/freed", "lounge3/kirti_ride"]:
		rpg.set_flag(f)
	rpg.set_place("gym", 150.0)   # in by the exit doors, left of the trigger
	game.change_scene(game.chapter_scene(), 0.1, -1.0)
	await create_timer(2.5).timeout
	lvl = current_scene
	lvl.player.position.x = 520.0   # at Mabel: talking to her starts it (Martin's talk, then the Warden)
	await create_timer(0.3).timeout
	lvl._run_story("warden", {})
	var talking := 0.0
	for i in 3000:
		await create_timer(0.1).timeout
		await _snap()
		if lvl._talk_box._box.visible:
			talking += 0.1
			if talking >= 1.4:
				talking = 0.0
				_tap()
		else:
			talking = 0.0
		if rpg.has_flag("gym/warden") and not lvl.busy:
			break
	print("warden done ", rpg.has_flag("gym/warden"))
	for i in 4:
		await create_timer(0.3).timeout
		await _snap()
	quit()
