extends SceneTree
## Dev only: checks the new controls and dialogue layout, saves screenshots.
##   godot --path game4 -s res://scripts/dev/controls_check.gd -- --touch --shots=DIR

var out_dir := "/tmp"


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			out_dir = a.get_slice("=", 1)
	var game = root.get_node("Game")
	game.autopilot = true  # never write the real save
	# Input map: E does everything after the prologue, U only punches, Q is back, no dash.
	print("CHECK E->confirm ", _key_in(KEY_E, &"confirm"), "  E->interact ", _key_in(KEY_E, &"interact"), "  U->confirm ", _key_in(KEY_U, &"confirm"), "  U->interact ", _key_in(KEY_U, &"interact"), "  U->attack ", _key_in(KEY_U, &"attack"),
			"  Q->back ", _key_in(KEY_Q, &"back"), "  I->back ", _key_in(KEY_I, &"back"),
			"  dash action ", InputMap.has_action(&"dash"), "  special action ", InputMap.has_action(&"special"))

	# Talk box, top and bottom.
	var tb = load("res://scripts/ui/talk_box.gd").new()
	root.add_child(tb)
	await process_frame
	tb.say("COACH O'CONNOR", Color.WHITE, "If a character has a level up available, you’ll see it here. This is a list of your moves with short descriptions if you ever want to check them outside of battle.", 1.0, "coach")
	await create_timer(4.5).timeout
	await _save("talk_top")
	tb.set_bottom(true)
	await create_timer(0.3).timeout
	await _save("talk_bottom")
	tb.close()
	tb.queue_free()

	# The prologue's box.
	var db = load("res://scenes/ui/dialogue_box.tscn").instantiate()
	root.add_child(db)
	await process_frame
	db.play([{"text": "DOCTOR! It seems that Professor Lightbulb hired the local troubled youth to guard the entrance to the school!", "face": "scared", "c": 0}])
	await create_timer(4.0).timeout
	await _save("prologue_box")
	db.queue_free()

	# The phone stick in the chapter 1 level: a light push and a full push.
	change_scene_to_file("res://scenes/gssm.tscn")
	await create_timer(3.0).timeout
	var touch = root.get_node("Touch")
	print("CHECK touch enabled ", touch.enabled)
	_touch(0, Vector2(200, 470), true)   # grabs the stick here (it re-centres under the thumb)
	await process_frame
	_drag(0, Vector2(240, 470))          # light push right
	await create_timer(0.3).timeout
	print("CHECK light push: right strength %.2f" % Input.get_action_strength(&"move_right"))
	await _save("stick_light")
	_drag(0, Vector2(320, 470))          # full push
	await create_timer(0.3).timeout
	print("CHECK full push: right strength %.2f" % Input.get_action_strength(&"move_right"))
	await _save("stick_full")
	_touch(0, Vector2(320, 470), false)
	await create_timer(0.3).timeout
	print("CHECK released: right pressed ", Input.is_action_pressed(&"move_right"))
	await _save("stick_released")
	quit()


func _key_in(code: Key, action: StringName) -> bool:
	for e in InputMap.action_get_events(action):
		if e is InputEventKey and (e.physical_keycode == code or e.keycode == code):
			return true
	return false


func _touch(i: int, p: Vector2, on: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = p
	e.pressed = on
	Input.parse_input_event(e)


func _drag(i: int, p: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = i
	e.position = p
	Input.parse_input_event(e)


func _save(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out_dir.path_join(name + ".png"))
	print("saved ", name)
