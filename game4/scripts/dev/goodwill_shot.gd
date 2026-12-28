extends SceneTree
## Dev only: the Goodwill from the start (level.start_goodwill's fresh level: the picture, the title,
## Martin's line), then inside, walking under the pile into Dr. Lightbulb's scene. Saves a frame every
## 0.2 s and taps through the lines.
##   godot --path game4 -s res://scripts/dev/goodwill_shot.gd -- --shots=DIR
var out := "/tmp"
var n := 0
var every := 2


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
	if n % every == 0:
		root.get_viewport().get_texture().get_image().save_png("%s/g_%04d.png" % [out, n / every])
	n += 1


## Runs `secs` of game, snapping and tapping through any line that's been up a second.
func _play(lvl: Node, secs: float) -> void:
	var talking := 0.0
	for i in int(secs * 10):
		await create_timer(0.1).timeout
		await _snap()
		if is_instance_valid(lvl) and lvl._talk_box._box.visible and lvl._talk_box.is_open:
			talking += 0.1
			if talking >= 1.1:
				talking = 0.0
				_tap()
		else:
			talking = 0.0


func _go() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			out = a.get_slice("=", 1)
	var game := root.get_node("Game")
	game.autopilot = true
	game.load_save_file("res://data/test_saves/goodwill.cfg")
	game.change_scene(game.chapter_scene(), 0.0, -1.0)
	await create_timer(0.5).timeout
	var lvl: Node = current_scene
	await _play(lvl, 22.0)
	print("arrived: ", lvl.area_id, " flag ", root.get_node("RPG").has_flag("goodwill/arrived"))
	# in through the front door, and walk right until the scene plays
	lvl.go_to("goodwill_inside", "front_door")
	await _play(lvl, 2.0)
	var p: Node = lvl.player
	p.position.x = 900.0
	for f in lvl.followers:
		f.snap()
	Input.action_press(&"move_right")
	for i in 40:
		await create_timer(0.1).timeout
		await _snap()
		if lvl.busy:
			break
	Input.action_release(&"move_right")
	await _play(lvl, 200.0)
	print("met: ", root.get_node("RPG").has_flag("goodwill/lightbulb_met"), " busy ", lvl.busy)
	quit()
