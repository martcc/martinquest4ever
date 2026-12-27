extends SceneTree
## Dev only: opens the game over screen for the whole party, saves screenshots as the countdown
## runs, then (with --continue) presses U and prints where the checkpoint put the party.
##   godot --path game4 -s res://scripts/dev/gameover_shot.gd -- --shots=/tmp/x [--continue]
func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var out := "/tmp"
	var cont := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			out = a.get_slice("=", 1)
		if a == "--continue":
			cont = true
	var game: Node = root.get_node("Game")
	var rpg: Node = root.get_node("RPG")
	game.autopilot = true
	rpg.set_place("gym", 900.0)          # entering a room writes the checkpoint
	rpg.set_flag("gym/fight")            # this happened after it, so it must be undone
	load("res://scripts/ui/game_over.gd").party = ["joseph", "sanjeev", "ben"]
	change_scene_to_file("res://scenes/game_over.tscn")
	var times := [0.5, 1.5, 3.0, 4.5, 12.0, 22.0] if not cont else [2.0]
	var t0 := 0.0
	for t: float in times:
		await create_timer(t - t0).timeout
		t0 = t
		root.get_viewport().get_texture().get_image().save_png("%s/go_%04.1f.png" % [out, t])
	print("checkpoint restored, gym/fight is ", rpg.has_flag("gym/fight"), " area ", rpg.area, " x ", rpg.area_x)
	if cont:
		var ev := InputEventAction.new()
		ev.action = &"confirm"
		ev.pressed = true
		Input.parse_input_event(ev)
		await create_timer(2.5).timeout
		print("scene now: ", current_scene.scene_file_path if current_scene else "none")
		root.get_viewport().get_texture().get_image().save_png("%s/go_after.png" % out)
	else:
		await create_timer(5.0).timeout
		print("scene now: ", current_scene.scene_file_path if current_scene else "none")
	quit()
