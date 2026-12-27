extends SceneTree
## Dev only: the 3rd floor lounge story. In through the double doors (lounge_enter), then the printer
## (_lounge_printer): everyone to their marks, Sanjeev takes the spell and reads it. A frame every 0.3 s.
## Env LS_FROM=button starts at the red button instead (once that scene is in).
##   godot --path game4 -s res://scripts/dev/lounge_story_shot.gd -- --shots=DIR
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


func _snap(tag := "") -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("%s/f_%04d%s.png" % [out, n, tag])
	n += 1


func _thing(id: String) -> Dictionary:
	for t in lvl.area["things"]:
		if t["id"] == id:
			return t
	return {}


## Snap every 0.3 s and tap through each line after a moment, until nothing's said for `quiet` s.
func _run(quiet: float, cap := 600) -> void:
	var talking := 0.0
	var still := 0.0
	for i in cap:
		await create_timer(0.3).timeout
		await _snap()
		if lvl._talk_box._box.visible:
			still = 0.0
			talking += 0.3
			if talking >= 1.2:
				talking = 0.0
				_tap()
		else:
			talking = 0.0
			still += 0.3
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
	game.change_scene(game.chapter_scene(), 0.1, -1.0)
	await create_timer(2.5).timeout
	lvl = current_scene
	rpg.set_flag("dorm3_hall/enter_scene")
	lvl._enter_area("dorm3_hall", 4152.0)
	await create_timer(1.0).timeout
	lvl._use(_thing("lounge"))
	await _run(2.0)
	print("enter ", rpg.has_flag("lounge3/enter_scene"), " x ", lvl.player.position.x)
	lvl.player.position.x = 1652.0
	for f in lvl.followers:
		f.snap()
	await create_timer(1.0).timeout
	await _snap("_at_printer")
	lvl._use(_thing("paper"))
	await _run(18.0)
	print("paper ", rpg.has_flag("lounge3/paper"))
	quit()
