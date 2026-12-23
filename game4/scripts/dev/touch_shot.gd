extends SceneTree
## Dev only: checks the phone controls. Opens a scene, fakes finger presses on the d-pad and the
## buttons, prints which actions the game sees, and saves screenshots.
##   godot --path game4 -s res://scripts/dev/touch_shot.gd -- --touch --shots=DIR [--scene=res://...]

var out_dir := "/tmp"


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var scene := "res://scenes/gssm.tscn"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			out_dir = a.get_slice("=", 1)
		elif a.begins_with("--scene="):
			scene = a.get_slice("=", 1)
	var game = root.get_node("Game")
	game.autopilot = true  # never write the real save
	change_scene_to_file(scene)
	await create_timer(3.0).timeout
	_save("touch_idle")
	# Finger 0 on the d-pad, pushing right and a little down (diagonal), finger 1 on U.
	_touch(0, Vector2(188, 468), true)
	_touch(1, Vector2(942, 462), true)
	await process_frame
	await process_frame
	print("TOUCH right=", Input.is_action_pressed(&"move_right"), " crouch=", Input.is_action_pressed(&"crouch"),
			" left=", Input.is_action_pressed(&"move_left"), " attack=", Input.is_action_pressed(&"attack"),
			" U key=", Input.is_physical_key_pressed(KEY_U))
	await create_timer(0.6).timeout
	_save("touch_held")
	_touch(0, Vector2(188, 468), false)
	_touch(1, Vector2(942, 462), false)
	await process_frame
	await process_frame
	print("RELEASED right=", Input.is_action_pressed(&"move_right"), " attack=", Input.is_action_pressed(&"attack"))
	quit()


func _touch(i: int, p: Vector2, on: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = p
	e.pressed = on
	Input.parse_input_event(e)


func _save(name: String) -> void:
	var img := root.get_texture().get_image()
	img.save_png(out_dir.path_join(name + ".png"))
	print("saved ", name)
