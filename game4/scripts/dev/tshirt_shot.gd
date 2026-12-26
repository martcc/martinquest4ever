extends SceneTree
## Dev only: Martin's room with his T-shirt on the wall, then the close-up when you look at it.
##   godot --path game4 -s res://scripts/dev/tshirt_shot.gd -- --shots=DIR
var out := "/tmp"
var lvl: Node


func _initialize() -> void:
	_go.call_deferred()


func _snap(tag: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, tag])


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
	rpg.learn_passive("Passive Light")
	lvl._enter_area("martin_room", 300.0)
	await create_timer(1.5).timeout
	await _snap("room")
	var t: Dictionary = {}
	for x in lvl.area["things"]:
		if x["id"] == "tshirt":
			t = x
	lvl._use(t)
	await create_timer(1.0).timeout
	await _snap("closeup")
	var e := InputEventAction.new()
	e.action = &"interact"
	e.pressed = true
	Input.parse_input_event(e)
	await create_timer(0.6).timeout
	await _snap("closed")
	quit()
