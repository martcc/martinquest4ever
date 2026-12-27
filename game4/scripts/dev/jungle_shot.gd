extends SceneTree
## Dev only: Dr. Monkey's jungle. Shots along the room, left to right, then up the stairs from the hallway.
##   godot --path game4 -s res://scripts/dev/jungle_shot.gd -- --shots=DIR [--after]
func _initialize() -> void:
	_go.call_deferred()


func _shot(out: String, name: String) -> void:
	await create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, name])


func _go() -> void:
	var out := "/tmp"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			out = a.get_slice("=", 1)
	var game := root.get_node("Game")
	game.autopilot = true            # never touch the real save
	game.load_save_file("res://data/test_saves/gssm_west_hall.cfg")
	game.change_scene(game.chapter_scene(), 0.1, -1.0)
	await create_timer(2.5).timeout
	if "--after" in OS.get_cmdline_user_args():   # after Dr. Monkey's fight: rubble, her under the rocks
		root.get_node("RPG").set_flag("monkey_jungle/dr_monkey")
	var lvl := current_scene
	var i := 0
	for x in [200.0, 760.0, 1250.0, 1790.0, 2250.0, 2500.0]:
		lvl._enter_area("monkey_jungle", x)
		await create_timer(1.2).timeout
		await _shot(out, "jungle_%d" % i)
		i += 1
	quit()
